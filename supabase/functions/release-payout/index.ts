import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  // ── Auth check ───────────────────────────────────────────────────────────────
  // Verify the caller is an authenticated user. Then verify they are the
  // landlord of the job or a platform admin before releasing any payout.
  const authHeader = req.headers.get('Authorization');
  if (!authHeader) {
    return new Response(JSON.stringify({ error: 'Missing Authorization header' }), {
      status: 401,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  // Use the caller's JWT to verify identity (anon-key client, respects RLS)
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

  try {
    // Service-role client for the actual DB writes (bypasses RLS after auth check)
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL')!,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
    );

    const body = await req.json() as { job_id?: string };
    const { job_id } = body;
    if (!job_id) {
      return new Response(JSON.stringify({ error: 'job_id required' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    // Fetch job + tenancy to check caller is the landlord or an admin
    const { data: job, error: fetchErr } = await supabase
      .from('incidents')
      .select(`
        id, contractor_id, contractor_payout, landlord_approved,
        payout_status, payment_status,
        tenancy:tenancies!tenancy_id(landlord_id)
      `)
      .eq('id', job_id)
      .maybeSingle();

    if (fetchErr || !job) {
      return new Response(JSON.stringify({ error: 'Job not found' }), {
        status: 404,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    // Authorisation: caller must be the landlord of the tenancy or an admin
    const tenancy = job.tenancy as { landlord_id: string } | null;
    const isLandlord = tenancy?.landlord_id === user.id;

    const { data: callerProfile } = await supabase
      .from('profiles')
      .select('is_admin')
      .eq('id', user.id)
      .maybeSingle();
    const isAdmin = callerProfile?.is_admin === true;

    if (!isLandlord && !isAdmin) {
      return new Response(JSON.stringify({ error: 'Forbidden' }), {
        status: 403,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    if (!job.landlord_approved) {
      return new Response(JSON.stringify({ error: 'Landlord has not approved the work yet' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    if (job.payout_status === 'released') {
      return new Response(JSON.stringify({ message: 'Payout already released' }), {
        status: 200,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    if (job.payout_status === 'withheld') {
      return new Response(JSON.stringify({ error: 'Payout is withheld due to dispute' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    // Release the payout
    const { error: updateErr } = await supabase
      .from('incidents')
      .update({
        payout_status: 'released',
        payment_status: 'payout_sent',
      })
      .eq('id', job_id);

    if (updateErr) throw updateErr;

    // Log the release
    await supabase.from('payout_releases').insert({
      job_id,
      amount: job.contractor_payout,
      released_by: user.id,
      notes: 'Released after landlord approval',
    });

    // Notify the contractor
    if (job.contractor_id) {
      await supabase.from('notifications').insert({
        user_id: job.contractor_id,
        type: 'payout_released',
        title: 'Payment released',
        body: job.contractor_payout
          ? `£${Number(job.contractor_payout).toFixed(0)} has been released to your account.`
          : 'Your payment has been released.',
        data: { incident_id: job_id },
      });
    }

    return new Response(
      JSON.stringify({ success: true, amount: job.contractor_payout }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  } catch (err) {
    console.error('release-payout error:', err);
    return new Response(JSON.stringify({ error: 'Failed to release payout' }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
