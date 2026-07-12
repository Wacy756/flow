import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

// ─── Reposit API skeleton ─────────────────────────────────────────────────────
// Partnership required before going live.
// Apply at: https://reposit.co.uk/landlords/partners  (or email partnerships@reposit.co.uk)
// Once approved, set REPOSIT_API_KEY in Supabase secrets,
// then set platform_settings.reposit_enabled = true.
//
// How it works: Abode creates a policy, Reposit emails the tenant a checkout link.
// Tenant pays ~1 week's rent (non-refundable fee). Landlord gets equivalent cover.
// No cash deposit held anywhere.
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

  const repositApiKey = Deno.env.get('REPOSIT_API_KEY');

  // ── Gate: return a clear error until credentials are configured ──────────
  if (!repositApiKey) {
    return new Response(JSON.stringify({
      error: 'Reposit integration not yet configured',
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
      monthly_rent, deposit_amount, start_date, end_date, reposit_status,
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

  if (tenancy.reposit_status === 'active') {
    return new Response(JSON.stringify({
      already_active: true,
      reposit_policy_ref: tenancy.reposit_policy_ref,
    }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
  }

  const repositBase = Deno.env.get('REPOSIT_ENV') === 'live'
    ? 'https://api.reposit.co.uk/v1'
    : 'https://api-sandbox.reposit.co.uk/v1';

  const tenant   = tenancy.tenant           as { full_name: string; email: string } | null;
  const landlord = tenancy.landlordProfile  as { full_name: string; email: string } | null;

  // ── TODO: update payload shape to match Reposit API spec once confirmed ───
  const res = await fetch(`${repositBase}/policies`, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${repositApiKey}`,
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
    body: JSON.stringify({
      policy: {
        tenancy_start_date: tenancy.start_date,
        tenancy_end_date:   tenancy.end_date,
        monthly_rent:       tenancy.monthly_rent,
        property: {
          address_line_1: tenancy.address_line_1,
          address_line_2: tenancy.address_line_2,
          postcode:       tenancy.postcode,
          town:           tenancy.town,
        },
        tenant: {
          name:  tenant?.full_name ?? '',
          email: tenant?.email ?? '',
        },
        landlord: {
          name:  landlord?.full_name ?? '',
          email: landlord?.email ?? '',
        },
      },
    }),
  });

  if (!res.ok) {
    const err = await res.text();
    return new Response(JSON.stringify({ error: `Reposit API error: ${err}` }), {
      status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const data = await res.json();

  // ── TODO: map response fields once Reposit API spec confirmed ─────────────
  const policyId  = data.policy?.id  ?? data.id;
  const policyRef = data.policy?.reference ?? data.reference;

  await supabase.from('tenancies').update({
    reposit_policy_id:  policyId,
    reposit_policy_ref: policyRef,
    reposit_status:     'invited', // Reposit sends tenant an email to complete checkout
    deposit_protection_method: 'reposit',
  }).eq('id', tenancy_id);

  await supabase.from('notifications').insert({
    user_id: user.id,
    type: 'reposit_invited',
    title: 'Reposit invitation sent',
    body: `${tenant?.full_name ?? 'Tenant'} has been invited to set up their Reposit policy. Reference: ${policyRef}`,
  });

  return new Response(JSON.stringify({
    success: true,
    policy_id:  policyId,
    policy_ref: policyRef,
    status:     'invited',
  }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
});
