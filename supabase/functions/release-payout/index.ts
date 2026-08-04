// ─────────────────────────────────────────────────────────────────────────────
// APPROVE A CONTRACTOR PAYMENT.
//
// THIS FUNCTION MOVES NO MONEY. There is no automated payment rail for
// contractor payouts in Abode — no Stripe Connect, no bank transfers, no
// wallet. All this does is record that the landlord has approved the amount
// and tell the contractor so.
//
// Settlement happens off-platform, directly between landlord and contractor
// (bank transfer, cash, invoice). The landlord then records it via the
// mark_payout_settled() RPC, which is what sets payment_status='payout_sent'
// and gives the contractor a method and a date.
//
// Because of that, nothing here may say "released", "sent" or "paid" to a
// contractor. The honest word is APPROVED.
//
// Stripe Connect is the intended future path. When it lands, this function
// becomes the place that actually initiates the transfer — and only then may
// payment_status be set from here.
// ─────────────────────────────────────────────────────────────────────────────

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
  // landlord of the job or a platform admin before approving any payment.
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
      return new Response(JSON.stringify({ message: 'Payment already approved' }), {
        status: 200,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    if (job.payout_status === 'withheld') {
      return new Response(JSON.stringify({ error: 'Payment is withheld due to dispute' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    // Approve the amount for payment.
    //
    // payment_status is deliberately NOT touched here. It means "the landlord
    // has confirmed they actually paid the contractor" and only
    // mark_payout_settled() may set it. Setting it here is what used to tell
    // contractors they had been paid when no money had moved.
    const { error: updateErr } = await supabase
      .from('incidents')
      .update({ payout_status: 'released' })
      .eq('id', job_id);

    if (updateErr) throw updateErr;

    // Log the approval. settled_at stays null until the landlord records how
    // they actually paid.
    await supabase.from('payout_releases').insert({
      job_id,
      amount: job.contractor_payout,
      released_by: user.id,
      notes: 'Approved for payment after landlord approval of the work',
    });

    // Notify the contractor — approval, not payment.
    if (job.contractor_id) {
      await supabase.from('notifications').insert({
        user_id: job.contractor_id,
        type: 'payout_approved',
        title: 'Payment approved',
        body: job.contractor_payout
          ? `The landlord has approved £${Number(job.contractor_payout).toFixed(0)} for payment. `
            + 'They pay you directly — Abode does not hold or transfer the money. '
            + "You'll see it marked as paid here once they confirm they've sent it."
          : 'The landlord has approved your payment. They pay you directly — '
            + 'Abode does not hold or transfer the money.',
        data: { incident_id: job_id },
      });
    }

    return new Response(
      JSON.stringify({ success: true, amount: job.contractor_payout }),
      { headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  } catch (err) {
    console.error('release-payout error:', err);
    return new Response(JSON.stringify({ error: 'Failed to approve payment' }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
