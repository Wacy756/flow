import Stripe from 'https://esm.sh/stripe@16.2.0?target=deno';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

const stripe = new Stripe(Deno.env.get('STRIPE_SECRET_KEY') ?? '', {
  apiVersion: '2024-06-20',
  httpClient: Stripe.createFetchHttpClient(),
});

function json(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  // Require a valid Supabase session
  const authHeader = req.headers.get('Authorization');
  if (!authHeader) return json({ error: 'Unauthorised' }, 401);

  try {
    const supabase = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_ANON_KEY') ?? '',
      { global: { headers: { Authorization: authHeader } } },
    );

    const { data: { user }, error: authError } = await supabase.auth.getUser();
    if (authError || !user) return json({ error: 'Unauthorised' }, 401);

    const body = await req.json();
    const { propertyId, partner, accessMethod, preferredDate, notes, checkout, returnUrl } = body;

    // Pricing (in pence)
    const PRICES: Record<string, number> = {
      'aiic': 9900,          // £99 — AIIC clerk booking
      'no_letting_go': 8900, // £89 — No Letting Go booking
    };
    const NAMES: Record<string, string> = {
      'aiic': 'AIIC accredited clerk — inventory & check-in',
      'no_letting_go': 'No Letting Go clerk — inventory & check-in',
    };

    const amount = PRICES[partner as string];
    if (!amount) return json({ error: 'Unknown partner' }, 400);

    const service = createClient(
      Deno.env.get('SUPABASE_URL') ?? '',
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
    );

    // Web: PaymentSheet has no web implementation, so use Stripe Checkout
    // (hosted redirect) instead. The booking row is created first and linked
    // to the payment via metadata.booking_id, which the webhook picks up.
    if (checkout === true) {
      const { data: booking, error: insErr } = await service
        .from('clerk_booking_requests')
        .insert({
          landlord_id: user.id,
          property_id: propertyId,
          partner,
          access_method: accessMethod,
          preferred_date: preferredDate || null,
          notes: notes || null,
          payment_status: 'pending',
        })
        .select('id')
        .single();
      if (insErr || !booking) {
        console.error('booking insert failed:', insErr?.message);
        return json({ error: 'Could not create booking — please try again' }, 500);
      }

      const base = (typeof returnUrl === 'string' && returnUrl.startsWith('https://'))
        ? returnUrl
        : (Deno.env.get('APP_URL') ?? 'https://app.useabode.co.uk');

      const session = await stripe.checkout.sessions.create({
        mode: 'payment',
        line_items: [{
          price_data: {
            currency: 'gbp',
            unit_amount: amount,
            product_data: { name: NAMES[partner as string] ?? 'Clerk booking' },
          },
          quantity: 1,
        }],
        success_url: `${base}/dashboard?clerk_booking=success`,
        cancel_url:  `${base}/dashboard?clerk_booking=cancelled`,
        client_reference_id: user.id,
        payment_intent_data: {
          metadata: { booking_id: booking.id, landlord_id: user.id },
        },
        metadata: { booking_id: booking.id },
      });

      return json({ url: session.url });
    }

    // Mobile: PaymentIntent for the native PaymentSheet.
    const paymentIntent = await stripe.paymentIntents.create({
      amount,
      currency: 'gbp',
      automatic_payment_methods: { enabled: true },
      metadata: {
        landlord_id: user.id,
        property_id: propertyId ?? '',
        partner: partner ?? '',
        access_method: accessMethod ?? '',
        preferred_date: preferredDate ?? '',
      },
    });

    // Pre-create the booking row in pending state so we have a record
    // before the client confirms payment. Webhook updates payment_status to 'paid'.
    await service.from('clerk_booking_requests').insert({
      landlord_id: user.id,
      property_id: propertyId,
      partner,
      access_method: accessMethod,
      preferred_date: preferredDate || null,
      notes: notes || null,
      stripe_payment_intent_id: paymentIntent.id,
      payment_status: 'pending',
    });

    return json({ clientSecret: paymentIntent.client_secret });
  } catch (err) {
    console.error(err);
    return json({ error: (err as Error).message }, 500);
  }
});
