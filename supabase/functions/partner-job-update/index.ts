import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

// Partner webhook — lets an external system (Salesforce Flow callout,
// Zapier webhook action, etc.) update a job's status and pricing on behalf
// of a partner contractor, firing the same notification rows an in-app
// update would.
//
//   PATCH/POST /functions/v1/partner-job-update/{job_id}
//   PATCH/POST /functions/v1/partner-job-update        (job_id in body)
//
// Auth: per-partner API key (provisioned via admin_generate_partner_key)
// in `X-Api-Key: abode_pk_…` or `Authorization: Bearer abode_pk_…`.
//
// Body (all optional except job_id when not in the path):
//   {
//     "job_id":        "uuid",
//     "status":        "quoted" | "in_progress" | "completed",
//     "estimate_low":  120.0,
//     "estimate_high": 240.0,
//     "final_charge":  185.50
//   }

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-api-key, content-type',
  'Access-Control-Allow-Methods': 'PATCH, POST, OPTIONS',
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

async function sha256Hex(input: string): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(input));
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function positiveNumberOrNull(v: unknown, field: string): number | null {
  if (v === undefined || v === null) return null;
  const n = Number(v);
  if (!Number.isFinite(n) || n <= 0) throw new Error(`${field} must be a positive number`);
  return Math.round(n * 100) / 100;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (req.method !== 'PATCH' && req.method !== 'POST') {
    return json({ error: 'Method not allowed' }, 405);
  }

  // ── Authenticate the partner by API key ────────────────────────────────────
  const rawKey =
    req.headers.get('x-api-key') ??
    req.headers.get('authorization')?.replace(/^Bearer\s+/i, '') ??
    '';
  if (!rawKey.startsWith('abode_pk_')) {
    return json({ error: 'Missing or malformed API key' }, 401);
  }

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );

  const keyHash = await sha256Hex(rawKey);
  const { data: partner } = await supabase
    .from('contractor_details')
    .select('contractor_id, is_partner')
    .eq('partner_api_key_hash', keyHash)
    .eq('is_partner', true)
    .maybeSingle();

  if (!partner) return json({ error: 'Invalid API key' }, 401);
  const partnerId = partner.contractor_id as string;

  try {
    let body: Record<string, unknown> = {};
    try {
      body = await req.json() as Record<string, unknown>;
    } catch {
      // Allow empty body when job_id is in the path and nothing to update
    }

    // Job id: last path segment if it's a UUID, else body.job_id
    const lastSegment = new URL(req.url).pathname.split('/').filter(Boolean).pop() ?? '';
    const jobId = UUID_RE.test(lastSegment) ? lastSegment : String(body.job_id ?? '');
    if (!UUID_RE.test(jobId)) return json({ error: 'job_id (uuid) required' }, 400);

    const estimateLow  = positiveNumberOrNull(body.estimate_low, 'estimate_low');
    const estimateHigh = positiveNumberOrNull(body.estimate_high, 'estimate_high');
    const finalCharge  = positiveNumberOrNull(body.final_charge, 'final_charge');
    if (estimateLow !== null && estimateHigh !== null && estimateHigh < estimateLow) {
      return json({ error: 'estimate_high must be >= estimate_low' }, 400);
    }

    const status = body.status === undefined ? null : String(body.status);
    if (status !== null && !['quoted', 'in_progress', 'completed'].includes(status)) {
      return json({ error: `Unsupported status '${status}'. Allowed: quoted, in_progress, completed` }, 400);
    }
    if (status === null && estimateLow === null && estimateHigh === null && finalCharge === null) {
      return json({ error: 'Nothing to update' }, 400);
    }

    // ── Load job and check the partner may touch it ──────────────────────────
    const { data: job } = await supabase
      .from('incidents')
      .select(`
        id, title, status, contractor_id, tenant_id, is_tenant_completed,
        is_contractor_completed, quote_amount, pricing_model,
        tenancy:tenancies!tenancy_id(landlord_id)
      `)
      .eq('id', jobId)
      .maybeSingle();

    if (!job) return json({ error: 'Job not found' }, 404);

    const assignedToPartner = job.contractor_id === partnerId;
    let claiming = false;
    if (!assignedToPartner) {
      // Unassigned job the partner received a lead for may be claimed by quoting
      if (job.contractor_id === null && status === 'quoted') {
        const { data: lead } = await supabase
          .from('partner_leads')
          .select('id')
          .eq('incident_id', jobId)
          .eq('contractor_id', partnerId)
          .maybeSingle();
        if (!lead) return json({ error: 'Job was not routed to this partner' }, 403);
        claiming = true;
      } else {
        return json({ error: 'Job is not assigned to this partner' }, 403);
      }
    }

    // ── Validate the status transition ───────────────────────────────────────
    const allowedFrom: Record<string, string[]> = {
      quoted:      ['approved', 'visit_requested', 'visit_confirmed', 'quoted'],
      in_progress: ['quoted', 'visit_confirmed', 'in_progress'],
      completed:   ['in_progress', 'completed'],
    };
    if (status !== null && !allowedFrom[status].includes(job.status as string)) {
      return json({
        error: `Cannot move job from '${job.status}' to '${status}'`,
      }, 409);
    }

    // ── Build the update ─────────────────────────────────────────────────────
    const update: Record<string, unknown> = {};
    if (estimateLow !== null || estimateHigh !== null) {
      update.pricing_model = 'time_based';
      if (estimateLow !== null) {
        update.estimate_low = estimateLow;
        // The estimate's low end is the basis the job proceeds on until a
        // final charge supersedes it (calculate_payout bills off
        // COALESCE(final_charge, quote_amount)).
        update.quote_amount = estimateLow;
      }
      if (estimateHigh !== null) update.estimate_high = estimateHigh;
    }
    if (finalCharge !== null) update.final_charge = finalCharge;
    if (claiming) update.contractor_id = partnerId;

    const completesJob = status === 'completed';
    if (status === 'quoted') update.status = 'quoted';
    if (status === 'in_progress') update.status = 'in_progress';
    if (completesJob) {
      update.is_contractor_completed = true;
      if (job.is_tenant_completed === true) update.status = 'completed';
    }

    let updateQuery = supabase
      .from('incidents')
      .update(update)
      .eq('id', jobId);
    // Guard the claim against a concurrent contractor taking the job
    if (claiming) updateQuery = updateQuery.is('contractor_id', null);

    const { data: updated, error: updateErr } = await updateQuery
      .select('id, status, pricing_model, quote_amount, estimate_low, estimate_high, final_charge, platform_fee, contractor_payout, is_contractor_completed, is_tenant_completed')
      .maybeSingle();

    if (updateErr || !updated) {
      if (claiming && !updateErr) {
        return json({ error: 'Job was claimed by another contractor' }, 409);
      }
      console.error('partner-job-update update error:', updateErr);
      return json({ error: 'Update failed' }, 500);
    }

    // ── Fire the same notifications the in-app flows produce ─────────────────
    const tenancy = job.tenancy as { landlord_id: string | null } | null;
    const landlordId = tenancy?.landlord_id ?? null;
    const tenantId = job.tenant_id as string | null;
    const title = (job.title as string | null) ?? 'Job';
    const notifications: Record<string, unknown>[] = [];

    if (completesJob && tenantId) {
      const bothDone = job.is_tenant_completed === true;
      notifications.push({
        user_id: tenantId,
        type: bothDone ? 'job_confirmed' : 'work_complete',
        title: bothDone
            ? `${title.length > 30 ? title.substring(0, 30) + '…' : title} — complete!`
            : 'Work done — please confirm',
        body: bothDone
            ? 'Both parties have confirmed this job is complete.'
            : `Your contractor has marked "${title}" as done. Please confirm when you're satisfied.`,
        data: { incident_id: jobId },
      });
    }
    if (status === 'quoted' && landlordId) {
      const range = estimateHigh !== null && estimateLow !== null
        ? `£${estimateLow.toFixed(0)}–£${estimateHigh.toFixed(0)}`
        : estimateLow !== null ? `£${estimateLow.toFixed(0)}` : 'an estimate';
      notifications.push({
        user_id: landlordId,
        type: 'quote_submitted',
        title: 'New estimate received',
        body: `An estimate of ${range} has been submitted for "${title}".`,
        data: { incident_id: jobId },
      });
    }
    if (finalCharge !== null && landlordId) {
      notifications.push({
        user_id: landlordId,
        type: 'final_charge_submitted',
        title: 'Final charge submitted',
        body: `The final charge for "${title}" is £${finalCharge.toFixed(2)}.`,
        data: { incident_id: jobId },
      });
    }
    if (notifications.length > 0) {
      const { error: notifErr } = await supabase.from('notifications').insert(notifications);
      if (notifErr) console.error('partner-job-update notification error:', notifErr);
    }

    return json({ ok: true, job: updated });
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    const isValidation = message.includes('must be a positive number');
    console.error('partner-job-update error:', err);
    return json({ error: isValidation ? message : 'Internal error' }, isValidation ? 400 : 500);
  }
});
