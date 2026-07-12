import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

function json(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  const authHeader = req.headers.get('Authorization');
  if (!authHeader) return json({ error: 'Missing Authorization header' }, 401);

  const callerClient = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_ANON_KEY')!,
    { global: { headers: { Authorization: authHeader } } },
  );
  const { data: { user }, error: authError } = await callerClient.auth.getUser();
  if (authError || !user) return json({ error: 'Unauthorized' }, 401);

  const { tenancy_id } = await req.json() as { tenancy_id?: string };
  if (!tenancy_id) return json({ error: 'tenancy_id required' }, 400);

  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

  const { data: tenancy, error: tenancyError } = await supabase
    .from('tenancies')
    .select('id, landlord_id, gc_customer_id, tenant:profiles!tenant_id(id, full_name, email), gc_mandate_id, gc_mandate_status')
    .eq('id', tenancy_id)
    .maybeSingle();

  if (tenancyError) {
    console.error(`tenancy lookup failed for ${tenancy_id}: ${tenancyError.code} ${tenancyError.message} ${tenancyError.details ?? ''}`);
    return json({ error: `Tenancy lookup failed: ${tenancyError.message}` }, 500);
  }
  if (!tenancy) {
    console.error(`tenancy ${tenancy_id} not found (caller ${user.id})`);
    return json({ error: 'Tenancy not found' }, 404);
  }
  if (tenancy.landlord_id !== user.id) {
    const { data: profile } = await supabase.from('profiles').select('is_admin').eq('id', user.id).maybeSingle();
    if (!profile?.is_admin) {
      console.error(`caller ${user.id} is not landlord ${tenancy.landlord_id} of tenancy ${tenancy_id} and not admin`);
      return json({ error: 'Forbidden: you are not the landlord of this tenancy' }, 403);
    }
  }

  if (tenancy.gc_mandate_status === 'active') return json({ already_active: true });

  // Per-landlord GoCardless OAuth: use the landlord's own account token so
  // rent settles directly into their account (Abode never holds client money).
  const { data: connection, error: connError } = await supabase
    .from('gc_connections')
    .select('access_token')
    .eq('landlord_id', tenancy.landlord_id)
    .maybeSingle();
  if (connError) {
    console.error(`gc_connections lookup failed for ${tenancy.landlord_id}: ${connError.code} ${connError.message}`);
    return json({ error: `Connection lookup failed: ${connError.message}` }, 500);
  }
  if (!connection?.access_token) {
    console.error(`no gc_connection for landlord ${tenancy.landlord_id}`);
    return json({
      error: 'Connect your GoCardless account first to enable Direct Debit rent collection',
      needs_gc_connection: true,
    }, 409);
  }
  const gcToken = connection.access_token;
  const gcEnv = Deno.env.get('GOCARDLESS_ENV');
  const gcBase = gcEnv === 'live'
    ? 'https://api.gocardless.com'
    : 'https://api-sandbox.gocardless.com';

  const tenant = tenancy.tenant as unknown as { id: string; full_name: string; email: string } | null;
  if (!tenant?.email) {
    return json({ error: 'The tenant must accept their invitation before Direct Debit can be set up' }, 400);
  }

  const gcErrorResponse = async (step: string, res: Response) => {
    const err = await res.text();
    console.error(`GC ${step} failed (env=${gcEnv ?? 'UNSET→sandbox'}, base=${gcBase}, status=${res.status}): ${err}`);
    return json({ error: `GoCardless ${step} error (${res.status}): ${err}` }, 500);
  };

  // Create or reuse GoCardless customer
  let gcCustomerId: string = tenancy.gc_customer_id as string ?? '';
  if (!gcCustomerId) {
    const custRes = await fetch(`${gcBase}/customers`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${gcToken}`, 'Content-Type': 'application/json', 'GoCardless-Version': '2015-07-06' },
      body: JSON.stringify({
        customers: {
          email: tenant.email,
          given_name: tenant.full_name?.split(' ')[0] ?? '',
          family_name: tenant.full_name?.split(' ').slice(1).join(' ') ?? '',
          metadata: { tenancy_id, supabase_user_id: tenant.id },
        },
      }),
    });
    if (!custRes.ok) return await gcErrorResponse('customer', custRes);
    const custData = await custRes.json();
    gcCustomerId = custData.customers.id;
    await supabase.from('tenancies').update({ gc_customer_id: gcCustomerId }).eq('id', tenancy.id);
  }

  // Create billing request
  const brRes = await fetch(`${gcBase}/billing_requests`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${gcToken}`, 'Content-Type': 'application/json', 'GoCardless-Version': '2015-07-06' },
    body: JSON.stringify({
      billing_requests: {
        mandate_request: {
          currency: 'GBP',
          scheme: 'bacs',
          metadata: { tenancy_id },
        },
        links: { customer: gcCustomerId },
      },
    }),
  });
  if (!brRes.ok) return await gcErrorResponse('billing request', brRes);
  const brData = await brRes.json();
  const billingRequestId = brData.billing_requests.id;

  // Create billing request flow (hosted authorisation page)
  const appUrl = Deno.env.get('APP_URL') ?? 'https://app.useabode.co.uk';
  const flowRes = await fetch(`${gcBase}/billing_request_flows`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${gcToken}`, 'Content-Type': 'application/json', 'GoCardless-Version': '2015-07-06' },
    body: JSON.stringify({
      billing_request_flows: {
        redirect_uri: `${appUrl}/dd-complete?tenancy=${tenancy.id}`,
        exit_uri:     `${appUrl}/dd-cancel?tenancy=${tenancy.id}`,
        links: { billing_request: billingRequestId },
      },
    }),
  });
  if (!flowRes.ok) return await gcErrorResponse('flow', flowRes);
  const flowData = await flowRes.json();
  const authorisationUrl = flowData.billing_request_flows.authorisation_url;

  // Store the billing request id so the webhook can link the mandate to this
  // tenancy deterministically (not by "first row with a null mandate").
  await supabase.from('tenancies').update({
    gc_billing_request_id: billingRequestId,
    gc_mandate_status: 'pending_customer_approval',
    gc_mandate_created_at: new Date().toISOString(),
  }).eq('id', tenancy.id);

  return json({ authorisation_url: authorisationUrl, billing_request_id: billingRequestId });
});
