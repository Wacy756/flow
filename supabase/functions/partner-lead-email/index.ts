import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

// Sends a structured job-lead email to every partner contractor whose
// service area covers the property, so their Email-to-Case (or equivalent)
// intake can auto-create a record. Called by the app right after a landlord
// approves an incident; safe to call repeatedly — partner_leads rows make
// each partner+incident pair send-once.

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

async function sendEmail(to: string, subject: string, html: string): Promise<void> {
  const res = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${Deno.env.get('RESEND_API_KEY')}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      from: 'Abode Jobs <noreply@useabode.co.uk>',
      to,
      subject,
      html,
    }),
  });
  if (!res.ok) {
    const body = await res.text();
    throw new Error(`Resend error ${res.status}: ${body}`);
  }
}

function esc(s: string): string {
  return s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  const authHeader = req.headers.get('Authorization');
  if (!authHeader) return json({ error: 'Missing Authorization header' }, 401);

  const callerClient = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_ANON_KEY')!,
    { global: { headers: { Authorization: authHeader } } },
  );
  const { data: { user }, error: authError } = await callerClient.auth.getUser();
  if (authError || !user) return json({ error: 'Unauthorized' }, 401);

  try {
    const { incident_id } = await req.json() as { incident_id?: string };
    if (!incident_id) return json({ error: 'incident_id required' }, 400);

    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );

    const { data: incident, error: fetchErr } = await supabase
      .from('incidents')
      .select(`
        id, title, description, category, status, is_emergency, media_urls,
        visit_slots, created_at,
        tenancy:tenancies!tenancy_id(
          landlord_id,
          property:properties!property_id(address_line_1, address_line_2, town, postcode)
        )
      `)
      .eq('id', incident_id)
      .maybeSingle();

    if (fetchErr || !incident) return json({ error: 'Incident not found' }, 404);

    // Caller must be the landlord on the tenancy, an agent, or an admin
    const tenancy = incident.tenancy as {
      landlord_id: string | null;
      property: { address_line_1: string; address_line_2: string | null; town: string | null; postcode: string } | null;
    } | null;

    const { data: callerProfile } = await supabase
      .from('profiles')
      .select('role, is_admin')
      .eq('id', user.id)
      .maybeSingle();

    const isLandlord = tenancy?.landlord_id === user.id;
    const isAgent    = callerProfile?.role === 'agent';
    const isAdmin    = callerProfile?.is_admin === true;
    if (!isLandlord && !isAgent && !isAdmin) {
      return json({ error: 'Not permitted for this incident' }, 403);
    }

    const property = tenancy?.property;
    const postcode = (property?.postcode ?? '').toUpperCase().trim();

    // Find partner contractors covering this postcode
    const { data: partners } = await supabase
      .from('contractor_details')
      .select('contractor_id, lead_email, service_areas')
      .eq('is_partner', true)
      .eq('verification_status', 'approved')
      .not('lead_email', 'is', null);

    const matching = (partners ?? []).filter((p) => {
      const areas = Array.isArray(p.service_areas) ? p.service_areas : [];
      return areas.some((a: Record<string, unknown>) => {
        const prefix = String(a?.postcode_prefix ?? '').toUpperCase().trim();
        return prefix.length > 0 && postcode.startsWith(prefix);
      });
    });

    if (matching.length === 0) return json({ sent: 0, matched: 0 });

    // Skip partners already emailed about this incident
    const { data: alreadySent } = await supabase
      .from('partner_leads')
      .select('contractor_id')
      .eq('incident_id', incident_id);
    const sentIds = new Set((alreadySent ?? []).map((r) => r.contractor_id));
    const toSend = matching.filter((p) => !sentIds.has(p.contractor_id));

    const address = [
      property?.address_line_1,
      property?.address_line_2,
      property?.town,
      property?.postcode,
    ].filter(Boolean).join(', ');

    const media = Array.isArray(incident.media_urls) ? incident.media_urls as string[] : [];
    const slots = Array.isArray(incident.visit_slots) ? incident.visit_slots as { label?: string }[] : [];
    const slotLabels = slots.map((s) => s?.label).filter(Boolean).join('; ');

    const subject =
      `New job lead — ${postcode || 'UK'} — ${incident.title} [Job ${incident.id}]`;

    // Plain, label:value layout so Email-to-Case field-mapping rules can
    // parse it without HTML scraping.
    const row = (label: string, value: string) => `
      <tr>
        <td style="padding:6px 12px 6px 0;color:#666;font-size:13px;white-space:nowrap;vertical-align:top">${label}</td>
        <td style="padding:6px 0;color:#111;font-size:13px">${value}</td>
      </tr>`;

    const html = `
      <div style="font-family:sans-serif;max-width:560px;margin:0 auto;padding:32px 24px">
        <h2 style="color:#111;font-size:20px;font-weight:700;margin-bottom:4px">
          New maintenance job lead from Abode
        </h2>
        <p style="color:#555;font-size:14px;line-height:1.6;margin-bottom:20px">
          A landlord has approved a maintenance request in your coverage area.
          Reply with an estimate in the Abode dashboard, or push updates via
          your integration.
        </p>
        <table style="border-collapse:collapse;width:100%;margin-bottom:20px">
          ${row('Job ID', `<strong>${incident.id}</strong>`)}
          ${row('Title', esc(incident.title ?? ''))}
          ${row('Category', esc(incident.category ?? 'General'))}
          ${row('Emergency', incident.is_emergency ? 'YES — 24h response expected' : 'No')}
          ${row('Property address', esc(address))}
          ${row('Reported', new Date(incident.created_at).toISOString())}
          ${slotLabels ? row('Requested visit window', esc(slotLabels)) : ''}
          ${row('Description', esc(incident.description ?? ''))}
          ${media.length > 0
            ? row('Photos', media.map((u, i) =>
                `<a href="${u}" style="color:#2563eb">Photo ${i + 1}</a>`).join(' &nbsp; '))
            : ''}
        </table>
        <a href="https://app.useabode.co.uk"
           style="display:inline-block;background:#1a1a1a;color:#fff;font-size:14px;
                  font-weight:700;padding:12px 24px;border-radius:10px;text-decoration:none">
          View job in Abode
        </a>
        <p style="color:#999;font-size:12px;margin-top:24px">
          Job ID: ${incident.id}<br>
          Sent by Abode on behalf of the property's landlord.
        </p>
      </div>`;

    let sent = 0;
    for (const partner of toSend) {
      try {
        await sendEmail(partner.lead_email as string, subject, html);
        await supabase.from('partner_leads').insert({
          incident_id,
          contractor_id: partner.contractor_id,
          sent_to: partner.lead_email,
        });
        sent++;
      } catch (err) {
        console.error(`partner-lead-email: failed for ${partner.contractor_id}:`, err);
      }
    }

    return json({ sent, matched: matching.length });
  } catch (err) {
    console.error('partner-lead-email error:', err);
    return json({ error: String(err) }, 500);
  }
});
