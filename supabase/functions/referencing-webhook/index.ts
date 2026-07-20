import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

// Goodlord sends a webhook when a referencing application reaches a terminal state.
// Expected payload shape:
// {
//   event: 'referencing.completed' | 'referencing.failed',
//   application_id: string,
//   reference: string,          // our tenancy_id, echoed back
//   status: 'passed' | 'failed' | 'conditional' | 'referred',
//   report_url: string | null,
//   completed_at: string,       // ISO 8601
// }

const WEBHOOK_SECRET = Deno.env.get('REFERENCING_WEBHOOK_SECRET') ?? '';

function timingSafeEqual(a: string, b: string): boolean {
  const enc = new TextEncoder();
  const ab = enc.encode(a);
  const bb = enc.encode(b);
  if (ab.length !== bb.length) return false;
  let diff = 0;
  for (let i = 0; i < ab.length; i++) diff |= ab[i] ^ bb[i];
  return diff === 0;
}

Deno.serve(async (req: Request) => {
  // Verify the webhook signature. Fail closed: an unset secret must reject
  // every request, otherwise anyone can forge referencing results.
  if (!WEBHOOK_SECRET) {
    console.error('REFERENCING_WEBHOOK_SECRET is not set — rejecting webhook');
    return new Response('Webhook not configured', { status: 500 });
  }
  const signature = req.headers.get('x-goodlord-signature') ?? req.headers.get('x-webhook-signature');
  if (!signature || !timingSafeEqual(signature, WEBHOOK_SECRET)) {
    return new Response('Unauthorized', { status: 401 });
  }

  let payload: Record<string, unknown>;
  try {
    payload = await req.json();
  } catch {
    return new Response('Bad Request', { status: 400 });
  }

  const { application_id, reference, status, report_url, completed_at } = payload as {
    application_id: string;
    reference: string;
    status: string;
    report_url: string | null;
    completed_at: string;
  };

  if (!application_id && !reference) {
    return new Response('Missing fields', { status: 400 });
  }

  // Map Goodlord status → internal status
  const statusMap: Record<string, string> = {
    passed:      'passed',
    failed:      'failed',
    conditional: 'conditional',
    referred:    'in_progress',
  };
  const referencingStatus = statusMap[status] ?? 'in_progress';

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL') ?? '',
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
  );

  // Match by tenancy_id (reference field) if provided, else fall back to application_id
  const query = reference
    ? supabase.from('tenancies').update({
        referencing_status: referencingStatus,
        homeppl_report_url: report_url ?? null,
        referencing_completed_at: completed_at ?? new Date().toISOString(),
        referencing_result: payload,
      }).eq('id', reference)
    : supabase.from('tenancies').update({
        referencing_status: referencingStatus,
        homeppl_report_url: report_url ?? null,
        referencing_completed_at: completed_at ?? new Date().toISOString(),
        referencing_result: payload,
      }).eq('homeppl_application_id', application_id);

  const { error } = await query;

  if (error) {
    console.error('Supabase update error:', error);
    return new Response('Internal error', { status: 500 });
  }

  return new Response('OK', { status: 200 });
});
