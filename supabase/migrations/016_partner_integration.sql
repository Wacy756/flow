-- ============================================================
-- Abode — Partner Integration (Silver Saints scoping)
-- Migration 016
--
-- 1. Time-based pricing: estimate range + final charge on incidents.
--    Billing (platform_fee / contractor_payout) is computed from
--    COALESCE(final_charge, quote_amount), so a final charge submitted
--    on completion supersedes the estimate everywhere downstream.
-- 2. Platform fee default moves from 4% to 4.5% (per-incident
--    platform_fee_pct still overrides).
-- 3. Fix trg_calculate_payout / payout-manipulation guard interaction:
--    the guard fired after calculate_payout rewrote the derived fee
--    fields, so any legitimate contractor price write tripped it.
-- 4. Partner config on contractor_details (lead inbox + API key hash).
-- 5. partner_leads log (idempotency for outbound lead emails).
-- 6. admin_generate_partner_key() — admin-only RPC that provisions a
--    partner API key and returns the plaintext once.
-- ============================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;


-- ── 1. Incident pricing fields ────────────────────────────────────────────────

ALTER TABLE incidents
  ADD COLUMN IF NOT EXISTS pricing_model    text NOT NULL DEFAULT 'fixed'
    CHECK (pricing_model IN ('fixed', 'time_based')),
  ADD COLUMN IF NOT EXISTS estimate_low     numeric(10,2) CHECK (estimate_low  > 0),
  ADD COLUMN IF NOT EXISTS estimate_high    numeric(10,2) CHECK (estimate_high > 0),
  ADD COLUMN IF NOT EXISTS final_charge     numeric(10,2) CHECK (final_charge  > 0),
  ADD COLUMN IF NOT EXISTS platform_fee_pct numeric;

-- ── 2. Commission default 4 → 4.5 ────────────────────────────────────────────

ALTER TABLE incidents ALTER COLUMN platform_fee_pct SET DEFAULT 4.5;


-- ── 3a. Billing off COALESCE(final_charge, quote_amount) ─────────────────────

CREATE OR REPLACE FUNCTION calculate_payout()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
  billable numeric := COALESCE(NEW.final_charge, NEW.quote_amount);
BEGIN
  IF billable IS NOT NULL THEN
    NEW.platform_fee      := ROUND(billable * (COALESCE(NEW.platform_fee_pct, 4.5) / 100.0), 2);
    NEW.contractor_payout := ROUND(billable - NEW.platform_fee, 2);
  ELSE
    NEW.platform_fee      := NULL;
    NEW.contractor_payout := NULL;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_calculate_payout ON incidents;
CREATE TRIGGER trg_calculate_payout
  BEFORE INSERT OR UPDATE OF quote_amount, final_charge, platform_fee_pct ON incidents
  FOR EACH ROW EXECUTE FUNCTION calculate_payout();


-- ── 3b. Guard fix ─────────────────────────────────────────────────────────────
--
-- trg_calculate_payout runs first (alphabetical order) and overwrites
-- NEW.platform_fee / NEW.contractor_payout whenever the billable amount
-- changes, so by the time this guard compares them against OLD they always
-- differ — blocking every contractor quote submission. When the price
-- legitimately changed, the derived fields are server-computed and safe;
-- only block direct writes to them (no price change in the statement).

CREATE OR REPLACE FUNCTION prevent_contractor_payout_manipulation()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
DECLARE
  price_changed boolean :=
    NEW.quote_amount IS DISTINCT FROM OLD.quote_amount OR
    NEW.final_charge IS DISTINCT FROM OLD.final_charge;
BEGIN
  -- Skip for service_role (auth.uid() is null) and admins
  IF auth.uid() IS NULL THEN RETURN NEW; END IF;
  IF EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND is_admin = true) THEN
    RETURN NEW;
  END IF;

  -- Contractors may not change payout/approval fields
  IF EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'contractor') THEN
    IF NEW.payout_status      IS DISTINCT FROM OLD.payout_status      OR
       NEW.landlord_approved  IS DISTINCT FROM OLD.landlord_approved  OR
       NEW.payment_status     IS DISTINCT FROM OLD.payment_status     OR
       NEW.platform_fee_pct   IS DISTINCT FROM OLD.platform_fee_pct   OR
       (NOT price_changed AND
        (NEW.platform_fee      IS DISTINCT FROM OLD.platform_fee      OR
         NEW.contractor_payout IS DISTINCT FROM OLD.contractor_payout))
    THEN
      RAISE EXCEPTION 'Contractors are not permitted to modify payout or approval fields';
    END IF;
  END IF;

  -- Tenants may not change payout/approval/pricing fields either
  IF EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'tenant') THEN
    IF NEW.payout_status      IS DISTINCT FROM OLD.payout_status      OR
       NEW.landlord_approved  IS DISTINCT FROM OLD.landlord_approved  OR
       NEW.payment_status     IS DISTINCT FROM OLD.payment_status     OR
       NEW.final_charge       IS DISTINCT FROM OLD.final_charge       OR
       NEW.platform_fee_pct   IS DISTINCT FROM OLD.platform_fee_pct
    THEN
      RAISE EXCEPTION 'Tenants are not permitted to modify payout or approval fields';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;


-- ── 4. Partner config on contractor_details ──────────────────────────────────

ALTER TABLE contractor_details
  ADD COLUMN IF NOT EXISTS is_partner           boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS lead_email           text,
  ADD COLUMN IF NOT EXISTS partner_api_key_hash text;


-- ── 5. partner_leads — one row per lead email sent ───────────────────────────

CREATE TABLE IF NOT EXISTS partner_leads (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  incident_id   uuid NOT NULL REFERENCES incidents(id) ON DELETE CASCADE,
  contractor_id uuid NOT NULL REFERENCES profiles(id)  ON DELETE CASCADE,
  sent_to       text NOT NULL,
  sent_at       timestamptz NOT NULL DEFAULT now(),
  UNIQUE (incident_id, contractor_id)
);

CREATE INDEX IF NOT EXISTS idx_partner_leads_incident   ON partner_leads(incident_id);
CREATE INDEX IF NOT EXISTS idx_partner_leads_contractor ON partner_leads(contractor_id);

ALTER TABLE partner_leads ENABLE ROW LEVEL SECURITY;

-- Partners can see their own leads; admins see all. Writes are service-role
-- only (no insert/update policy for authenticated users).
DROP POLICY IF EXISTS "partner_leads_select" ON partner_leads;
CREATE POLICY "partner_leads_select" ON partner_leads FOR SELECT
  USING (
    contractor_id = auth.uid() OR
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND is_admin = true)
  );


-- ── 6. Admin RPC — provision a partner API key ───────────────────────────────
--
-- Returns the plaintext key exactly once; only the SHA-256 hex hash is
-- stored. Re-running rotates the key.

CREATE OR REPLACE FUNCTION admin_generate_partner_key(
  p_contractor_id uuid,
  p_lead_email    text DEFAULT NULL
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_key text;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND is_admin = true) THEN
    RAISE EXCEPTION 'Only admins may generate partner API keys';
  END IF;

  v_key := 'abode_pk_' || encode(gen_random_bytes(24), 'hex');

  UPDATE contractor_details SET
    is_partner           = true,
    partner_api_key_hash = encode(digest(v_key, 'sha256'), 'hex'),
    lead_email           = COALESCE(p_lead_email, lead_email),
    updated_at           = now()
  WHERE contractor_id = p_contractor_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'No contractor_details row for contractor %', p_contractor_id;
  END IF;

  RETURN v_key;
END;
$$;

REVOKE EXECUTE ON FUNCTION admin_generate_partner_key(uuid, text) FROM PUBLIC, anon;
GRANT  EXECUTE ON FUNCTION admin_generate_partner_key(uuid, text) TO authenticated;
