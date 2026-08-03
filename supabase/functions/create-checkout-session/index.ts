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

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  const authHeader = req.headers.get('Authorization');
  if (!authHeader) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), {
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

  const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

  // Banded pricing, keyed off portfolio size. Replaces the old
  // "first property free, quantity = count - 1" per-property model, which was
  // gameable by splitting a portfolio across accounts and forced customers to
  // do arithmetic to work out their bill.
  //
  // Bands must match public.abode_price_band() and plan.dart:
  //   1–4 → £9.99 · 5–14 → £19.99 · 15–49 → £49 · 50+ → £1.25/property
  const BANDS = [
    { tier: 'starter',   max: 4,        env: 'STRIPE_PRICE_ID_STARTER' },
    { tier: 'growth',    max: 14,       env: 'STRIPE_PRICE_ID_GROWTH' },
    { tier: 'portfolio', max: 49,       env: 'STRIPE_PRICE_ID_PORTFOLIO' },
    // Metered: quantity = property count, unit price £1.25.
    { tier: 'enterprise', max: Infinity, env: 'STRIPE_PRICE_ID_ENTERPRISE' },
  ] as const;

  // Get profile for existing stripe_customer_id and property count
  const { data: profile } = await supabase
    .from('profiles')
    .select('email, full_name, stripe_customer_id')
    .eq('id', user.id)
    .maybeSingle();

  const { count: propertyCount } = await supabase
    .from('properties')
    .select('id', { count: 'exact', head: true })
    .eq('landlord_id', user.id);

  // Get or create Stripe customer
  let customerId = profile?.stripe_customer_id as string | null;
  if (!customerId) {
    const customer = await stripe.customers.create({
      email: profile?.email ?? user.email ?? undefined,
      name: profile?.full_name ?? undefined,
      metadata: { supabase_user_id: user.id },
    });
    customerId = customer.id;
    // Save immediately so the portal can use it even before checkout.session.completed fires
    await supabase.from('profiles').update({ stripe_customer_id: customerId }).eq('id', user.id);
  }

  const appUrl = Deno.env.get('APP_URL') ?? 'https://app.useabode.co.uk';

  const count = propertyCount ?? 0;
  const band = BANDS.find((b) => count <= b.max)!;
  const priceId = Deno.env.get(band.env);

  if (!priceId) {
    console.error(`missing price id env ${band.env} for band ${band.tier} (${count} properties)`);
    return new Response(JSON.stringify({ error: 'Billing not configured — contact support.' }), {
      status: 503, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }

  // Flat bands are quantity 1; only the 50+ band is metered per property.
  const quantity = band.tier === 'enterprise' ? count : 1;

  const session = await stripe.checkout.sessions.create({
    mode: 'subscription',
    customer: customerId,
    client_reference_id: user.id,
    line_items: [{ price: priceId, quantity }],
    success_url: `${appUrl}/dashboard?checkout=success`,
    cancel_url: `${appUrl}/dashboard?checkout=cancel`,
    subscription_data: {
      metadata: { supabase_user_id: user.id, band: band.tier, properties: String(count) },
    },
  });

  return new Response(JSON.stringify({ url: session.url }), {
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });
});
