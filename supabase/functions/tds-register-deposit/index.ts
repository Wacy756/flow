import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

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
      deposit_amount, deposit_scheme, start_date,
      tds_status, tds_deposit_id,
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

  if (tenancy.tds_status === 'protected') {
    return new Response(JSON.stringify({ already_protected: true, tds_deposit_id: tenancy.tds_deposit_id }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  if (!tenancy.deposit_amount) {
    return new Response(JSON.stringify({ error: 'No deposit amount set on tenancy' }), {
      status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const tdsApiKey = Deno.env.get('TDS_API_KEY');
  const tdsBase   = Deno.env.get('TDS_ENV') === 'live'
    ? 'https://secure.tenancydeposit.co.uk/api/v2'
    : 'https://staging.tenancydeposit.co.uk/api/v2';

  if (!tdsApiKey) {
    return new Response(JSON.stringify({ error: 'TDS_API_KEY not configured' }), {
      status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const tenant  = tenancy.tenant  as { full_name: string; email: string } | null;
  const landlord = tenancy.landlordProfile as { full_name: string; email: string } | null;

  const nameParts = (tenant?.full_name ?? '').split(' ');

  const res = await fetch(`${tdsBase}/deposits`, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${tdsApiKey}`,
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
    body: JSON.stringify({
      deposit: {
        tenancy_start_date: tenancy.start_date,
        deposit_amount: tenancy.deposit_amount,
        property: {
          address_line_1: tenancy.address_line_1,
          address_line_2: tenancy.address_line_2,
          postcode: tenancy.postcode,
          town: tenancy.town,
        },
        tenant: {
          first_name: nameParts[0] ?? '',
          last_name: nameParts.slice(1).join(' ') ?? '',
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
    return new Response(JSON.stringify({ error: `TDS API error: ${err}` }), {
      status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const data = await res.json();
  const tdsDepositId      = data.deposit?.id ?? data.id;
  const tdsProtectionRef  = data.deposit?.protection_reference ?? data.protection_reference;
  const tdsCertUrl        = data.deposit?.certificate_url ?? data.certificate_url;
  const protectionDate    = new Date().toISOString().split('T')[0];

  await supabase.from('tenancies').update({
    tds_deposit_id:      tdsDepositId,
    tds_protection_ref:  tdsProtectionRef,
    tds_protection_date: protectionDate,
    tds_cert_url:        tdsCertUrl,
    tds_status:          'protected',
    deposit_scheme:      'TDS',
    deposit_ref:         tdsProtectionRef,
  }).eq('id', tenancy_id);

  // Notify landlord
  await supabase.from('notifications').insert({
    user_id: user.id,
    type: 'deposit_protected',
    title: 'Deposit protected with TDS',
    body: `The deposit of £${tenancy.deposit_amount} is now protected. Reference: ${tdsProtectionRef}`,
  });

  return new Response(JSON.stringify({
    success: true,
    tds_deposit_id: tdsDepositId,
    protection_ref: tdsProtectionRef,
    cert_url: tdsCertUrl,
    protection_date: protectionDate,
  }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
});
