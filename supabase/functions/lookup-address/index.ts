import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

// Proxies getAddress.io postcode lookup so the (paid, private) API key stays
// in Supabase secrets instead of being bundled into the client app, where it
// could be extracted from the APK/IPA/web build and abused.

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

  const { postcode } = await req.json().catch(() => ({})) as { postcode?: string };
  const cleaned = (postcode ?? '').replaceAll(' ', '').toUpperCase();
  // UK postcodes are 5–7 alphanumeric characters without the space; the strict
  // charset also prevents path/query injection into the upstream request URL.
  if (!/^[A-Z0-9]{4,8}$/.test(cleaned)) {
    return json({ error: 'Invalid postcode' }, 400);
  }

  const key = Deno.env.get('GETADDRESS_API_KEY') ?? '';
  if (!key) {
    console.error('GETADDRESS_API_KEY is not set');
    return json({ error: 'Address lookup is not configured' }, 503);
  }

  const res = await fetch(
    `https://api.getAddress.io/find/${cleaned}?api-key=${encodeURIComponent(key)}&expand=true`,
  );

  if (res.status === 404) return json({ addresses: [] });
  if (!res.ok) {
    console.error(`getAddress error ${res.status}: ${await res.text()}`);
    return json({ error: 'Address lookup failed' }, 502);
  }

  const data = await res.json() as Record<string, unknown>;
  return json({
    latitude:  data.latitude ?? null,
    longitude: data.longitude ?? null,
    addresses: data.addresses ?? [],
  });
});
