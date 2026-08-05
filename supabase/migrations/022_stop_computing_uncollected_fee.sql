-- ============================================================
-- Abode — Stop computing a platform fee nothing collects
-- Migration 022
--
-- calculate_payout() computed platform_fee = 4% of quote_amount and
-- contractor_payout = 96% on every quote acceptance, and wrote both into
-- incidents. But nothing collects that fee: the landlord pays the contractor
-- directly, in full, off-platform. The stored contractor_payout was false —
-- the same lie the Dart display layer told, except here it was baked into
-- the database itself, not just the UI.
--
-- Fix: platform_fee_pct defaults to 0, not 4. calculate_payout() falls back
-- to 0, not 4, when the column is null (belt and braces alongside the
-- column default). Existing rows are backfilled: quote_amount is unchanged,
-- contractor_payout becomes the full amount, platform_fee becomes 0.
--
-- The one already-settled test job (fe29977d..., a £350 quote) had recorded
-- payout_releases.amount = £336 — 96% of the quote, the same wrong number.
-- Corrected to £350 so the settlement record matches the corrected
-- contractor_payout. Both rows affected are test data from prior
-- verification sessions, not real user activity.
--
-- Reactivating fee collection later is a column-default flip plus flipping
-- PlatformFee.kPlatformFeeLive client-side (payment_state.dart) — not a
-- schema change.
-- ============================================================

ALTER TABLE public.incidents ALTER COLUMN platform_fee_pct SET DEFAULT 0;

CREATE OR REPLACE FUNCTION public.calculate_payout()
RETURNS trigger LANGUAGE plpgsql SET search_path TO '' AS $function$
BEGIN
  IF NEW.quote_amount IS NOT NULL THEN
    NEW.platform_fee      := ROUND(NEW.quote_amount * (COALESCE(NEW.platform_fee_pct, 0) / 100.0), 2);
    NEW.contractor_payout := ROUND(NEW.quote_amount - NEW.platform_fee, 2);
  ELSE
    NEW.platform_fee      := NULL;
    NEW.contractor_payout := NULL;
  END IF;
  RETURN NEW;
END;
$function$;

-- Backfill ALL rows' platform_fee_pct, not just quoted ones — an unquoted
-- job still carries a stale 4 from the old column default, which would
-- reintroduce the fee the moment it receives a quote (caught by a
-- role-simulated test against a real unquoted row before this line existed).
UPDATE public.incidents SET platform_fee_pct = 0 WHERE platform_fee_pct IS DISTINCT FROM 0;

UPDATE public.incidents
SET platform_fee        = 0,
    contractor_payout   = quote_amount
WHERE quote_amount IS NOT NULL;

-- The one already-settled test job recorded £336 (96% of £350) as "amount
-- paid" — correct it to the true £350 so the settlement record matches.
UPDATE public.payout_releases
SET amount = 350.00
WHERE job_id = 'fe29977d-3ef8-4e89-b890-e733da94faff' AND amount = 336.00;

COMMENT ON COLUMN public.incidents.platform_fee_pct IS
  'Per-job override of the platform fee percentage. Defaults to 0 — Abode '
  'currently collects no fee; the landlord pays the contractor directly, in '
  'full. Will default to the live rate once Stripe Connect direct charges '
  'ship (see PlatformFee.kPlatformFeeLive in the client).';
