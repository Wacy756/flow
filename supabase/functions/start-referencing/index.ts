import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  // ── Auth check ───────────────────────────────────────────────────────────────
  const authHeader = req.headers.get('Authorization');
  if (!authHeader) {
    return new Response(JSON.stringify({ error: 'Missing Authorization header' }), {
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
    return new Response(JSON.stringify({ error: 'Unauthorized' }), {
      status: 401,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const body = await req.json() as { tenancy_id?: string };
  const { tenancy_id } = body;

  if (!tenancy_id) {
    return new Response(JSON.stringify({ error: 'tenancy_id is required' }), {
      status: 400,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );

  const { data: tenancy, error: fetchErr } = await supabase
    .from('tenancies')
    .select('*, tenant:profiles!tenant_id(full_name, email)')
    .eq('id', tenancy_id)
    .single();

  if (fetchErr || !tenancy) {
    return new Response(JSON.stringify({ error: 'Tenancy not found' }), {
      status: 404,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  // Verify caller is the landlord of this tenancy, an admin, or an authorised agent
  const { data: callerProfile } = await supabase
    .from('profiles')
    .select('is_admin')
    .eq('id', user.id)
    .maybeSingle();

  const isLandlord = tenancy.landlord_id === user.id;
  const isAdmin = callerProfile?.is_admin === true;

  // Agent check: must be linked to this tenancy's landlord via agency_landlords
  const { data: agentLink } = await supabase
    .from('agency_landlords')
    .select('agency_id')
    .eq('agency_id', user.id)
    .eq('landlord_id', tenancy.landlord_id)
    .eq('status', 'active')
    .maybeSingle();
  const isAgent = agentLink !== null;

  if (!isLandlord && !isAdmin && !isAgent) {
    return new Response(JSON.stringify({ error: 'Forbidden' }), {
      status: 403,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const apiKey = Deno.env.get('REFERENCING_API_KEY');
  const testMode = !apiKey;

  // ── TEST MODE ────────────────────────────────────────────────────────────────
  // When no REFERENCING_API_KEY is configured, simulate the full referencing
  // flow so the UI can be tested end-to-end without a live provider.
  if (testMode) {
    const testAppId = `TEST-${crypto.randomUUID().split('-')[0].toUpperCase()}`;

    // Mark as in_progress so the landlord briefly sees that state
    await supabase.from('tenancies').update({
      homeppl_application_id: testAppId,
      referencing_status: 'in_progress',
    }).eq('id', tenancy_id);

    // Simulate Goodlord completing the check after a short delay
    await new Promise((r) => setTimeout(r, 2000));

    await supabase.from('tenancies').update({
      referencing_status: 'passed',
      referencing_completed_at: new Date().toISOString(),
      homeppl_report_url: null,
    }).eq('id', tenancy_id);

    return new Response(JSON.stringify({
      success: true,
      test_mode: true,
      applicationId: testAppId,
    }), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
  }

  // ── GOODLORD (PRODUCTION) ─────────────────────────────────────────────────
  // Goodlord's Public Referencing API. Once you have sandbox/production
  // credentials from portal.goodlord.co, set REFERENCING_API_KEY and
  // REFERENCING_WEBHOOK_SECRET as Supabase Edge Function secrets.
  //
  // Goodlord API base: https://api.goodlord.co/v1
  // Docs: https://portal.goodlord.co
  const webhookUrl = `${Deno.env.get('SUPABASE_URL')}/functions/v1/referencing-webhook`;
  const fullName: string = tenancy.tenant?.full_name ?? '';
  const nameParts = fullName.trim().split(/\s+/);
  const firstName = nameParts[0] ?? '';
  const lastName = nameParts.slice(1).join(' ');

  const response = await fetch('https://api.goodlord.co/v1/referencing/applications', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      applicant: {
        email: tenancy.tenant?.email,
        first_name: firstName,
        last_name: lastName,
      },
      property: {
        address: `${tenancy.address_line_1}, ${tenancy.postcode}`,
      },
      monthly_rent: tenancy.monthly_rent,
      referencing_type: 'pro',   // Essential | Pro | Priority
      webhook_url: webhookUrl,
      reference: tenancy_id,
    }),
  });

  if (!response.ok) {
    const err = await response.text();
    return new Response(JSON.stringify({ error: err }), {
      status: response.status,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const result = await response.json();

  await supabase.from('tenancies').update({
    homeppl_application_id: result.id ?? result.application_id,
    referencing_status: 'in_progress',
  }).eq('id', tenancy_id);

  return new Response(JSON.stringify({ success: true, applicationId: result.id ?? result.application_id }), {
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
});
