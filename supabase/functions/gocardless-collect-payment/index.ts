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

  const { rent_payment_id } = await req.json() as { rent_payment_id?: string };
  if (!rent_payment_id) {
    return new Response(JSON.stringify({ error: 'rent_payment_id required' }), {
      status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

  const { data: payment } = await supabase
    .from('rent_payments')
    .select('id, tenancy_id, amount_due, gc_payment_id, gc_payment_status, status')
    .eq('id', rent_payment_id)
    .single();

  if (!payment) {
    return new Response(JSON.stringify({ error: 'Payment not found' }), {
      status: 404, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  // Check existing GC payment isn't already in flight
  if (payment.gc_payment_status && !['failed','cancelled','charged_back'].includes(payment.gc_payment_status)) {
    return new Response(JSON.stringify({ message: 'Payment already initiated', gc_payment_id: payment.gc_payment_id }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const { data: tenancy } = await supabase
    .from('tenancies')
    .select('landlord_id, gc_mandate_id, gc_mandate_status')
    .eq('id', payment.tenancy_id)
    .single();

  if (!tenancy || tenancy.landlord_id !== user.id) {
    const { data: profile } = await supabase.from('profiles').select('is_admin').eq('id', user.id).maybeSingle();
    if (!profile?.is_admin) {
      return new Response(JSON.stringify({ error: 'Forbidden' }), {
        status: 403, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }
  }

  if (tenancy.gc_mandate_status !== 'active') {
    return new Response(JSON.stringify({ error: 'No active Direct Debit mandate on this tenancy' }), {
      status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  // Per-landlord GoCardless OAuth token
  const { data: connection } = await supabase
    .from('gc_connections')
    .select('access_token')
    .eq('landlord_id', tenancy.landlord_id)
    .maybeSingle();
  if (!connection?.access_token) {
    return new Response(JSON.stringify({ error: 'Landlord has no GoCardless connection' }), {
      status: 409, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
  const gcToken = connection.access_token;
  const gcBase  = Deno.env.get('GOCARDLESS_ENV') === 'live'
    ? 'https://api.gocardless.com'
    : 'https://api-sandbox.gocardless.com';

  const amountPence = Math.round(payment.amount_due * 100);

  const res = await fetch(`${gcBase}/payments`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${gcToken}`,
      'Content-Type': 'application/json',
      'GoCardless-Version': '2015-07-06',
      'Idempotency-Key': `rent-${rent_payment_id}`,
    },
    body: JSON.stringify({
      payments: {
        amount: amountPence,
        currency: 'GBP',
        description: `Rent payment`,
        metadata: { rent_payment_id, tenancy_id: payment.tenancy_id },
        links: { mandate: tenancy.gc_mandate_id },
      },
    }),
  });

  if (!res.ok) {
    const err = await res.text();
    return new Response(JSON.stringify({ error: `GoCardless error: ${err}` }), {
      status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  const data = await res.json();
  const gcPaymentId = data.payments.id;

  await supabase.from('rent_payments').update({
    gc_payment_id: gcPaymentId,
    gc_payment_status: 'submitted',
    status: 'collecting',
  }).eq('id', rent_payment_id);

  return new Response(JSON.stringify({ success: true, gc_payment_id: gcPaymentId }), {
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
});
