import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  // ── Auth check ───────────────────────────────────────────────────────────────
  // Require a valid JWT. Callers may only verify their own profile — the
  // profile_id in the request body is validated against the JWT uid.
  const authHeader = req.headers.get('Authorization');
  if (!authHeader) {
    return new Response(JSON.stringify({ verified: false, error: 'Missing Authorization header' }), {
      status: 401,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const callerClient = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_ANON_KEY')!,
    { global: { headers: { Authorization: authHeader } } },
  );

  const { data: { user }, error: authError } = await callerClient.auth.getUser();
  if (authError || !user) {
    return new Response(JSON.stringify({ verified: false, error: 'Unauthorized' }), {
      status: 401,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const { company_number, profile_id, profile_type } = await req.json();
  // profile_type: 'contractor' or 'agent'

  if (!company_number) {
    return new Response(JSON.stringify({ verified: false, error: 'company_number is required' }), {
      status: 400,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  // Callers may only update their own profile or contractor_details row.
  // Admins may update any profile_id.
  if (profile_id) {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );
    const { data: callerProfile } = await supabase
      .from('profiles')
      .select('is_admin')
      .eq('id', user.id)
      .maybeSingle();
    const isAdmin = callerProfile?.is_admin === true;

    if (!isAdmin && profile_id !== user.id) {
      return new Response(
        JSON.stringify({ verified: false, error: 'Forbidden: cannot verify another user\'s profile' }),
        { status: 403, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }
  }

  const apiKey = Deno.env.get('COMPANIES_HOUSE_API_KEY') ?? '';
  const auth = btoa(`${apiKey}:`);

  const response = await fetch(
    `https://api.company-information.service.gov.uk/company/${encodeURIComponent(company_number)}`,
    {
      headers: {
        'Authorization': `Basic ${auth}`,
        'Accept': 'application/json',
      },
    }
  );

  if (!response.ok) {
    return new Response(JSON.stringify({
      verified: false,
      error: response.status === 404
        ? 'Company number not found on Companies House'
        : `Companies House API error (${response.status})`,
    }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
  }

  const company = await response.json();
  const isActive = company.company_status === 'active';

  if (profile_id) {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );

    if (profile_type === 'agent') {
      await supabase.from('profiles').update({
        companies_house_verified: isActive,
        companies_house_name: company.company_name,
        companies_house_status: company.company_status,
        companies_house_verified_at: new Date().toISOString(),
      }).eq('id', profile_id);
    } else {
      await supabase.from('contractor_details').update({
        companies_house_verified: isActive,
        companies_house_name: company.company_name,
        companies_house_number: company.company_number,
        companies_house_status: company.company_status,
        companies_house_verified_at: new Date().toISOString(),
      }).eq('contractor_id', profile_id);
    }
  }

  return new Response(JSON.stringify({
    verified: isActive,
    companyName: company.company_name,
    companyStatus: company.company_status,
    incorporatedOn: company.date_of_creation,
    registeredAddress: company.registered_office_address,
  }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
});
