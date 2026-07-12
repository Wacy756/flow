import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

// Called daily by pg_cron. No JWT — authenticated via x-cron-secret header.
Deno.serve(async (req) => {
  const cronSecret = Deno.env.get('CRON_SECRET') ?? '';
  if (!cronSecret || req.headers.get('x-cron-secret') !== cronSecret) {
    return new Response('Unauthorized', { status: 401 });
  }

  const supabase = createClient(
    Deno.env.get('SUPABASE_URL')!,
    Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  );

  const gcBase  = Deno.env.get('GOCARDLESS_ENV') === 'live'
    ? 'https://api.gocardless.com'
    : 'https://api-sandbox.gocardless.com';

  // Find all rent payments that are due and have an active mandate.
  // due_date <= today, not yet submitted to GoCardless, mandate active.
  const today = new Date().toISOString().substring(0, 10); // YYYY-MM-DD
  const { data: payments, error } = await supabase
    .from('rent_payments')
    .select('id, tenancy_id, amount_due, gc_payment_id')
    .lte('due_date', today)
    .in('status', ['pending', 'due'])
    .is('gc_payment_id', null);

  if (error) {
    console.error('Failed to fetch due payments:', error);
    return new Response(JSON.stringify({ error: error.message }), { status: 500 });
  }

  if (!payments || payments.length === 0) {
    return new Response(JSON.stringify({ collected: 0, message: 'No payments due today' }));
  }

  // Fetch tenancy mandate info for each unique tenancy in one query.
  const tenancyIds = [...new Set(payments.map((p) => p.tenancy_id))];
  const { data: tenancies } = await supabase
    .from('tenancies')
    .select('id, gc_mandate_id, gc_mandate_status, landlord_id')
    .in('id', tenancyIds)
    .eq('gc_mandate_status', 'active');

  const mandateMap = new Map(
    (tenancies ?? []).map((t) => [t.id, { mandateId: t.gc_mandate_id, landlordId: t.landlord_id }]),
  );

  // Per-landlord GoCardless OAuth tokens — one lookup for all landlords involved
  const landlordIds = [...new Set((tenancies ?? []).map((t) => t.landlord_id).filter(Boolean))];
  const { data: connections } = await supabase
    .from('gc_connections')
    .select('landlord_id, access_token')
    .in('landlord_id', landlordIds);
  const tokenMap = new Map((connections ?? []).map((c) => [c.landlord_id, c.access_token]));

  let collected = 0;
  let skipped   = 0;
  const errors: string[] = [];

  for (const payment of payments) {
    const tenancy = mandateMap.get(payment.tenancy_id);
    if (!tenancy?.mandateId) {
      skipped++;
      continue; // No active mandate — landlord hasn't set up DD for this tenancy
    }

    const gcToken = tokenMap.get(tenancy.landlordId);
    if (!gcToken) {
      skipped++;
      continue; // Landlord has no GoCardless connection
    }

    const amountPence = Math.round(payment.amount_due * 100);

    try {
      const res = await fetch(`${gcBase}/payments`, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${gcToken}`,
          'Content-Type': 'application/json',
          'GoCardless-Version': '2015-07-06',
          'Idempotency-Key': `rent-${payment.id}`, // safe to re-run
        },
        body: JSON.stringify({
          payments: {
            amount: amountPence,
            currency: 'GBP',
            description: 'Rent payment',
            metadata: { rent_payment_id: payment.id, tenancy_id: payment.tenancy_id },
            links: { mandate: tenancy.mandateId },
          },
        }),
      });

      if (!res.ok) {
        const body = await res.text();
        errors.push(`payment ${payment.id}: ${res.status} ${body}`);
        continue;
      }

      const data = await res.json();
      const gcPaymentId = data.payments.id;

      await supabase.from('rent_payments').update({
        gc_payment_id:     gcPaymentId,
        gc_payment_status: 'submitted',
        status:            'collecting',
      }).eq('id', payment.id);

      collected++;
    } catch (err) {
      errors.push(`payment ${payment.id}: ${String(err)}`);
    }
  }

  console.log(`Auto-collect complete: ${collected} collected, ${skipped} skipped (no mandate), ${errors.length} errors`);
  if (errors.length) console.error('Errors:', errors);

  return new Response(
    JSON.stringify({ collected, skipped, errors }),
    { headers: { 'Content-Type': 'application/json' } },
  );
});
