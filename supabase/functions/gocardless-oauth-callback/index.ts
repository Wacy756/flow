import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

// GoCardless redirects the landlord's browser here after they approve the
// connection. No JWT is present (it's a plain browser redirect), so the
// request is authenticated by the one-time `state` token issued by
// gocardless-oauth-start.
Deno.serve(async (req) => {
  const appUrl = Deno.env.get('APP_URL') ?? 'https://app.useabode.co.uk';
  const back = (result: string) =>
    new Response(null, {
      status: 302,
      headers: { Location: `${appUrl}/dashboard?gc=${result}` },
    });

  const params = new URL(req.url).searchParams;
  const code = params.get('code');
  const state = params.get('state');

  if (params.get('error') || !code || !state) {
    console.error(`oauth callback error: ${params.get('error') ?? 'missing code/state'}`);
    return back('error');
  }

  const service = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

  // Validate + consume the state token (single use, 1 hour validity)
  const { data: stateRow } = await service
    .from('gc_oauth_states')
    .select('landlord_id, created_at')
    .eq('state', state)
    .maybeSingle();
  if (stateRow) await service.from('gc_oauth_states').delete().eq('state', state);

  if (!stateRow
      || Date.now() - new Date(stateRow.created_at).getTime() > 60 * 60 * 1000) {
    console.error('oauth callback: invalid or expired state');
    return back('error');
  }

  const connectBase = Deno.env.get('GOCARDLESS_ENV') === 'live'
    ? 'https://connect.gocardless.com'
    : 'https://connect-sandbox.gocardless.com';
  const redirectUri = `${Deno.env.get('SUPABASE_URL')}/functions/v1/gocardless-oauth-callback`;

  const tokenRes = await fetch(`${connectBase}/oauth/access_token`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      client_id: Deno.env.get('GC_OAUTH_CLIENT_ID'),
      client_secret: Deno.env.get('GC_OAUTH_CLIENT_SECRET'),
      grant_type: 'authorization_code',
      code,
      redirect_uri: redirectUri,
    }),
  });

  if (!tokenRes.ok) {
    console.error(`oauth token exchange failed (${tokenRes.status}): ${await tokenRes.text()}`);
    return back('error');
  }

  const tokenData = await tokenRes.json() as {
    access_token: string;
    organisation_id?: string;
    ['links']?: { organisation?: string };
  };

  const { error: upsertErr } = await service.from('gc_connections').upsert({
    landlord_id: stateRow.landlord_id,
    access_token: tokenData.access_token,
    organisation_id: tokenData.organisation_id ?? tokenData.links?.organisation ?? null,
    connected_at: new Date().toISOString(),
  }, { onConflict: 'landlord_id' });

  if (upsertErr) {
    console.error('gc_connections upsert failed:', upsertErr.message);
    return back('error');
  }

  return back('connected');
});
