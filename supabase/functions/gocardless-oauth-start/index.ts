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

// Begins the GoCardless OAuth flow: the landlord is sent to GoCardless to
// connect (or create) their own GC account. Returns { url } to redirect to,
// or { connected: true } if they already have a connection.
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

  const clientId = Deno.env.get('GC_OAUTH_CLIENT_ID');
  if (!clientId) {
    console.error('GC_OAUTH_CLIENT_ID is not set');
    return json({ error: 'GoCardless connection is not configured — contact support' }, 503);
  }

  const service = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

  const { data: existing } = await service
    .from('gc_connections')
    .select('landlord_id')
    .eq('landlord_id', user.id)
    .maybeSingle();
  if (existing) return json({ connected: true });

  const state = crypto.randomUUID() + crypto.randomUUID().replaceAll('-', '');
  const { error: stateErr } = await service
    .from('gc_oauth_states')
    .insert({ state, landlord_id: user.id });
  if (stateErr) {
    console.error('state insert failed:', stateErr.message);
    return json({ error: 'Could not start connection — please try again' }, 500);
  }

  const connectBase = Deno.env.get('GOCARDLESS_ENV') === 'live'
    ? 'https://connect.gocardless.com'
    : 'https://connect-sandbox.gocardless.com';
  const redirectUri = `${Deno.env.get('SUPABASE_URL')}/functions/v1/gocardless-oauth-callback`;

  const url = `${connectBase}/oauth/authorize`
    + `?client_id=${encodeURIComponent(clientId)}`
    + `&redirect_uri=${encodeURIComponent(redirectUri)}`
    + `&response_type=code`
    + `&scope=read_write`
    + `&state=${encodeURIComponent(state)}`
    + (user.email ? `&prefill[email]=${encodeURIComponent(user.email)}` : '');

  return json({ url });
});
