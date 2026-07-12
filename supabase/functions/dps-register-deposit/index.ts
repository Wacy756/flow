import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

// ─── DPS Custodial API skeleton ───────────────────────────────────────────────
// Partnership required before going live.
// Apply at: https://www.depositprotection.com/landlords/partners
// Once approved, set DPS_API_KEY + DPS_API_SECRET in Supabase secrets,
// then set platform_settings.dps_enabled = true.
// ─────────────────────────────────────────────────────────────────────────────

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  const authHeader = req.headers.get('Authorization');
  if (!authHeader) {
    return new Response(JSON.stringify({ error: 'Missing Authorization header' }), {
      status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const callerClient = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_ANON_KEY')!,
    { global: { headers: { Authorization: authHeader } } },
  );
  const { data: { user }, error: authError } = await callerClient.auth.getUser();
  if (authError || !user) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), {
      status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const dpsApiKey    = Deno.env.get('DPS_API_KEY');
  const dpsApiSecret = Deno.env.get('DPS_API_SECRET');

  // ── Gate: return a clear error until credentials are configured ──────────
  if (!dpsApiKey || !dpsApiSecret) {
    return new Response(JSON.stringify({
      error: 'DPS integration not yet configured',
      not_configured: true,
    }), {
      status: 503, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const { tenancy_id } = await req.json() as { tenancy_id?: string };
  if (!tenancy_id) {
    return new Response(JSON.stringify({ error: 'tenancy_id required' }), {
      status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

  const { data: tenancy } = await supabase
    .from('tenancies')
    .select(`
      id, landlord_id, address_line_1, address_line_2, postcode, town,
      deposit_amount, start_date, dps_status,
      tenant:profiles!tenant_id(full_name, email),
      landlordProfile:profiles!landlord_id(full_name, email)
    `)
    .eq('id', tenancy_id)
    .single();

  if (!tenancy || tenancy.landlord_id !== user.id) {
    const { data: profile } = await supabase.from('profiles').select('is_admin').eq('id', user.id).maybeSingle();
    if (!profile?.is_admin) {
      return new Response(JSON.stringify({ error: 'Forbidden' }), {
        status: 403, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }
  }

  if (tenancy.dps_status === 'protected') {
    return new Response(JSON.stringify({
      already_protected: true,
      dps_protection_ref: tenancy.dps_protection_ref,
    }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
  }

  // ── TODO: replace with real DPS API base URL once partnership confirmed ──
  const dpsBase = Deno.env.get('DPS_ENV') === 'live'
    ? 'https://api.depositprotection.com/v1'
    : 'https://api-sandbox.depositprotection.com/v1';

  const tenant   = tenancy.tenant   as { full_name: string; email: string } | null;
  const landlord = tenancy.landlordProfile as { full_name: string; email: string } | null;

  // ── TODO: update payload shape to match DPS API spec once confirmed ───────
  const res = await fetch(`${dpsBase}/protections`, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${dpsApiKey}`,
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-API-Secret': dpsApiSecret,
    },
    body: JSON.stringify({
      protection: {
        scheme_type: 'custodial',
        tenancy_start_date: tenancy.start_date,
        deposit_amount: tenancy.deposit_amount,
        property: {
          address_line_1: tenancy.address_line_1,
          address_line_2: tenancy.address_line_2,
          postcode: tenancy.postcode,
          town: tenancy.town,
        },
        tenant: {
          name: tenant?.full_name ?? '',
          email: tenant?.email ?? '',
        },
        landlord: {
          name: landlord?.full_name ?? '',
          email: landlord?.email ?? '',
        },
      },
    }),
  });

  if (!res.ok) {
    const err = await res.text();
    return new Response(JSON.stringify({ error: `DPS API error: ${err}` }), {
      status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const data = await res.json();

  // ── TODO: map response fields once DPS API spec confirmed ─────────────────
  const dpsProtectionId  = data.protection?.id ?? data.id;
  const dpsProtectionRef = data.protection?.reference ?? data.reference;
  const dpsCertUrl       = data.protection?.certificate_url ?? data.certificate_url;
  const protectionDate   = new Date().toISOString().split('T')[0];

  await supabase.from('tenancies').update({
    dps_protection_id:   dpsProtectionId,
    dps_protection_ref:  dpsProtectionRef,
    dps_protection_date: protectionDate,
    dps_cert_url:        dpsCertUrl,
    dps_status:          'protected',
    deposit_scheme:      'DPS',
    deposit_ref:         dpsProtectionRef,
    deposit_protection_method: 'dps',
  }).eq('id', tenancy_id);

  await supabase.from('notifications').insert({
    user_id: user.id,
    type: 'deposit_protected',
    title: 'Deposit protected with DPS',
    body: `The deposit of £${tenancy.deposit_amount} is now protected. Reference: ${dpsProtectionRef}`,
  });

  return new Response(JSON.stringify({
    success: true,
    dps_protection_id:  dpsProtectionId,
    protection_ref:     dpsProtectionRef,
    cert_url:           dpsCertUrl,
    protection_date:    protectionDate,
  }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
});
