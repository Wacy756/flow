import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  // ── Auth check ───────────────────────────────────────────────────────────────
  // Require a valid JWT. Callers may only update their own contractor_details
  // row — the contractor_id in the body is validated against the JWT uid.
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

  const { licence_number, contractor_id } = await req.json();

  if (!licence_number) {
    return new Response(JSON.stringify({ verified: false, error: 'licence_number is required' }), {
      status: 400,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  // Callers may only update their own contractor_details row.
  // Admins may pass any contractor_id.
  if (contractor_id) {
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

    if (!isAdmin && contractor_id !== user.id) {
      return new Response(
        JSON.stringify({ verified: false, error: 'Forbidden: cannot verify another contractor\'s licence' }),
        { status: 403, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }
  }

  let verified = false;
  let engineerName: string | null = null;
  let expiryDate: string | null = null;
  let error: string | null = null;

  try {
    // Gas Safe Register public lookup
    // Note: In production, obtain a commercial API key from Gas Safe Register
    // for bulk/automated lookups. The public search endpoint is used for MVP.
    const response = await fetch(
      `https://www.gassaferegister.co.uk/api/v1/engineers/search?licenceNumber=${encodeURIComponent(licence_number)}`,
      {
        headers: {
          'User-Agent': 'AbodePlatform/1.0',
          'Accept': 'application/json',
        },
      }
    );

    if (response.ok) {
      const data = await response.json();
      if (Array.isArray(data) && data.length > 0) {
        const engineer = data[0];
        verified = engineer.isRegistered === true;
        engineerName = engineer.name ?? null;
        expiryDate = engineer.expiryDate ?? null;
      } else {
        error = 'Licence number not found on Gas Safe Register';
      }
    } else if (response.status === 404) {
      error = 'Licence number not found on Gas Safe Register';
    } else {
      error = 'Gas Safe Register API unavailable — manual review required';
    }
  } catch {
    error = 'Gas Safe Register API unavailable — manual review required';
  }

  // Persist verification result to contractor_details
  if (contractor_id) {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );
    await supabase.from('contractor_details').update({
      gas_safe_verified: verified,
      gas_safe_verified_at: new Date().toISOString(),
      gas_safe_verified_name: engineerName,
    }).eq('contractor_id', contractor_id);
  }

  return new Response(JSON.stringify({ verified, engineerName, expiryDate, error }), {
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
});
