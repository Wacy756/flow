import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': 'webhook-signature, content-type' };

async function hmacHex(secret: string, body: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    'raw', new TextEncoder().encode(secret), { name: 'HMAC', hash: 'SHA-256' }, false, ['sign'],
  );
  const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(body));
  return Array.from(new Uint8Array(sig)).map((b) => b.toString(16).padStart(2, '0')).join('');
}

function timingSafeEqual(a: string, b: string): boolean {
  const enc = new TextEncoder();
  const ab = enc.encode(a);
  const bb = enc.encode(b);
  if (ab.length !== bb.length) return false;
  let diff = 0;
  for (let i = 0; i < ab.length; i++) diff |= ab[i] ^ bb[i];
  return diff === 0;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  const body = await req.text();

  const sig    = req.headers.get('webhook-signature') ?? '';
  const secret = Deno.env.get('GOCARDLESS_WEBHOOK_SECRET') ?? '';
  if (!secret) {
    console.error('GOCARDLESS_WEBHOOK_SECRET is not set — rejecting webhook');
    return new Response('Webhook not configured', { status: 500 });
  }
  const expected = await hmacHex(secret, body);
  if (!timingSafeEqual(sig, expected)) {
    console.error('webhook signature mismatch');
    return new Response('Invalid signature', { status: 401 });
  }

  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
  const payload  = JSON.parse(body) as { events: Array<{ id: string; resource_type: string; action: string; links: Record<string, string>; metadata?: Record<string, string> }> };

  for (const event of payload.events) {
    const { resource_type, action, links } = event;

    if (resource_type === 'mandates') {
      const mandateId = links.mandate;
      const statusMap: Record<string, string> = {
        active: 'active',
        submitted: 'submitted',
        failed: 'failed',
        cancelled: 'cancelled',
        expired: 'expired',
        consumed: 'consumed',
        reinstated: 'active',
        transferred: 'active',
      };

      // Link a newly created mandate to its tenancy via the billing request id
      // stored by gocardless-create-mandate (deterministic, unlike matching on
      // "any tenancy without a mandate").
      if (action === 'created' && mandateId && links.billing_request) {
        const { data, error } = await supabase.from('tenancies')
          .update({ gc_mandate_id: mandateId, gc_mandate_status: 'submitted' })
          .eq('gc_billing_request_id', links.billing_request)
          .select('id');
        if (error) console.error(`mandate link update failed for br ${links.billing_request}: ${error.message}`);
        else if (!data?.length) console.error(`mandates.created ${mandateId}: no tenancy with gc_billing_request_id ${links.billing_request}`);
      }

      const newStatus = statusMap[action];
      if (newStatus && mandateId) {
        const { error } = await supabase.from('tenancies')
          .update({ gc_mandate_status: newStatus })
          .eq('gc_mandate_id', mandateId);
        if (error) console.error(`mandate status update failed for ${mandateId}: ${error.message}`);
      }
    }

    if (resource_type === 'billing_requests' && action === 'fulfilled') {
      const billingRequestId = links.billing_request;
      const mandateId = links.mandate_request_mandate ?? links.mandate;
      if (billingRequestId) {
        const { data, error } = await supabase.from('tenancies')
          .update({
            ...(mandateId ? { gc_mandate_id: mandateId } : {}),
            gc_mandate_status: 'active',
          })
          .eq('gc_billing_request_id', billingRequestId)
          .select('id');
        if (error) console.error(`billing_requests.fulfilled update failed for ${billingRequestId}: ${error.message}`);
        else if (!data?.length) console.error(`billing_requests.fulfilled ${billingRequestId}: no matching tenancy`);
      }
    }

    if (resource_type === 'payments') {
      const gcPaymentId = links.payment;
      const statusMap: Record<string, string> = {
        submitted: 'submitted',
        confirmed: 'confirmed',
        paid_out: 'paid_out',
        failed: 'failed',
        cancelled: 'cancelled',
        customer_approval_denied: 'customer_approval_denied',
        charged_back: 'charged_back',
      };
      const newStatus = statusMap[action];
      if (newStatus && gcPaymentId) {
        const { data: payment } = await supabase
          .from('rent_payments')
          .select('id, tenancy_id, amount_due')
          .eq('gc_payment_id', gcPaymentId)
          .maybeSingle();

        if (!payment) {
          console.error(`payments.${action}: no rent_payment with gc_payment_id ${gcPaymentId}`);
          continue;
        }

        const isPaid = action === 'paid_out';
        const isFailed = ['failed', 'customer_approval_denied', 'charged_back'].includes(action);

        const { error } = await supabase.from('rent_payments').update({
          gc_payment_status: newStatus,
          ...(isPaid  ? { status: 'paid', paid_at: new Date().toISOString(), amount_paid: payment.amount_due } : {}),
          ...(isFailed ? { status: 'overdue' } : {}),
        }).eq('id', payment.id);
        if (error) console.error(`rent_payment update failed for ${payment.id}: ${error.message}`);

        if (isFailed) {
          const { data: tenancy } = await supabase
            .from('tenancies')
            .select('landlord_id')
            .eq('id', payment.tenancy_id)
            .maybeSingle();
          if (tenancy?.landlord_id) {
            await supabase.from('notifications').insert({
              user_id: tenancy.landlord_id,
              type: 'dd_payment_failed',
              title: 'Direct Debit payment failed',
              body: `A rent payment of £${payment.amount_due} failed via Direct Debit. GoCardless will retry automatically.`,
            });
          }
        }
      }
    }
  }

  return new Response('ok', { headers: corsHeaders });
});
