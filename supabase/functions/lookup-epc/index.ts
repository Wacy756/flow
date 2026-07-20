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

  const { address, postcode, property_id } = await req.json() as {
    address?: string;
    postcode?: string;
    property_id?: string;
  };

  if (!postcode) {
    return new Response(JSON.stringify({ error: 'postcode required' }), {
      status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const epcEmail  = Deno.env.get('EPC_API_EMAIL') ?? '';
  const epcKey    = Deno.env.get('EPC_API_KEY') ?? '';
  const authToken = btoa(`${epcEmail}:${epcKey}`);

  const params = new URLSearchParams({ postcode });
  if (address) params.set('address', address);

  const res = await fetch(
    `https://epc.opendatacommunities.org/api/v1/domestic/search?${params}`,
    {
      headers: {
        'Authorization': `Basic ${authToken}`,
        'Accept': 'application/json',
      },
    },
  );

  if (!res.ok) {
    if (res.status === 404 || res.status === 200) {
      return new Response(JSON.stringify({ found: false }), {
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }
    return new Response(JSON.stringify({ error: `EPC API error (${res.status})` }), {
      status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const data = await res.json();
  const rows = data.rows as Array<Record<string, string>> ?? [];

  if (rows.length === 0) {
    return new Response(JSON.stringify({ found: false }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  // Most recent certificate first
  const cert = rows[0];
  const rating      = cert['current-energy-rating'] as string;
  const score       = parseInt(cert['current-energy-efficiency'] as string, 10);
  const certUrl     = `https://find-energy-certificate.service.gov.uk/energy-certificate/${cert['lmk-key']}`;
  const inspDate    = cert['inspection-date'] as string;
  // EPC certs are valid 10 years from inspection date
  const expiry = inspDate
    ? new Date(new Date(inspDate).setFullYear(new Date(inspDate).getFullYear() + 10)).toISOString().split('T')[0]
    : null;

  // Save to property if property_id provided — but only when the caller is
  // the property's landlord, an actively-linked agent, or an admin. The
  // update runs with the service role, so without this check any
  // authenticated user could overwrite EPC data on any property.
  if (property_id) {
    const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

    const { data: property } = await supabase
      .from('properties')
      .select('landlord_id')
      .eq('id', property_id)
      .maybeSingle();

    let authorised = property?.landlord_id === user.id;
    if (!authorised && property?.landlord_id) {
      const { data: agentLink } = await supabase
        .from('agency_landlords')
        .select('agency_id')
        .eq('agency_id', user.id)
        .eq('landlord_id', property.landlord_id)
        .eq('status', 'active')
        .maybeSingle();
      authorised = agentLink !== null;
    }
    if (!authorised) {
      const { data: profile } = await supabase
        .from('profiles').select('is_admin').eq('id', user.id).maybeSingle();
      authorised = profile?.is_admin === true;
    }
    if (!authorised) {
      return new Response(JSON.stringify({ error: 'Forbidden: not your property' }), {
        status: 403, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    await supabase.from('properties').update({
      epc_rating:       rating,
      epc_score:        isNaN(score) ? null : score,
      epc_cert_url:     certUrl,
      epc_expiry_date:  expiry,
      epc_fetched_at:   new Date().toISOString(),
    }).eq('id', property_id);
  }

  return new Response(JSON.stringify({
    found: true,
    rating,
    score: isNaN(score) ? null : score,
    cert_url: certUrl,
    expiry_date: expiry,
    address: cert['address'],
  }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
});
