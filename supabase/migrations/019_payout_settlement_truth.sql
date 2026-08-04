-- ============================================================
-- Abode — Tell contractors the truth about payment
-- Migration 019  (Phase 2)
--
-- The problem:
--   release-payout sets payout_status='released', payment_status='payout_sent'
--   and notifies the contractor that their money has been "released". No money
--   moves. There is no Stripe Connect, no bank payout rail, nothing. A
--   contractor is told they have been paid when they have not.
--
-- The honest fix (not the big one):
--   * 'released' now means APPROVED FOR PAYMENT — the landlord has signed off
--     the work. Nothing has been transferred.
--   * payment_status='payout_sent' now means SETTLED — the landlord has
--     confirmed they actually paid the contractor, off-platform, and recorded
--     how and when.
--   * payout_releases carries that settlement record so the contractor can see
--     the method, the reference and the date.
--
-- NO AUTOMATED PAYMENT RAIL EXISTS. Settlement happens between landlord and
-- contractor directly (bank transfer, cash, invoice). Stripe Connect is the
-- intended future path; until it ships, nothing in this codebase moves money.
-- ============================================================


-- ── Settlement record ────────────────────────────────────────────────────────

ALTER TABLE public.payout_releases
  ADD COLUMN IF NOT EXISTS settlement_method    text,
  ADD COLUMN IF NOT EXISTS settlement_reference text,
  ADD COLUMN IF NOT EXISTS settled_at           timestamptz,
  ADD COLUMN IF NOT EXISTS settled_by           uuid REFERENCES public.profiles(id);

DO $$ BEGIN
  ALTER TABLE public.payout_releases
    ADD CONSTRAINT payout_releases_settlement_method_check
    CHECK (settlement_method IS NULL OR settlement_method IN
      ('bank_transfer', 'cash', 'cheque', 'invoice', 'other'));
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

DO $$ BEGIN
  ALTER TABLE public.payout_releases
    ADD CONSTRAINT payout_releases_settled_needs_method
    CHECK (settled_at IS NULL OR settlement_method IS NOT NULL);
EXCEPTION WHEN duplicate_object THEN NULL; END $$;

CREATE INDEX IF NOT EXISTS payout_releases_job_idx ON public.payout_releases (job_id);

COMMENT ON TABLE public.payout_releases IS
  'Audit of payment approval and off-platform settlement. Abode has NO payment '
  'rail for contractor payouts — no Stripe Connect, no bank transfers. '
  'released_at records when the landlord APPROVED the amount; settled_at '
  'records when the landlord confirmed they actually paid the contractor '
  'themselves. Stripe Connect is the intended future path.';
COMMENT ON COLUMN public.payout_releases.released_at IS
  'When the landlord approved the amount for payment. NOT when money moved.';
COMMENT ON COLUMN public.payout_releases.settled_at IS
  'When the landlord confirmed they actually paid the contractor, off-platform.';
COMMENT ON COLUMN public.payout_releases.settlement_method IS
  'How the landlord says they paid: bank_transfer | cash | cheque | invoice | other.';

COMMENT ON COLUMN public.incidents.payout_status IS
  'pending/held = awaiting landlord approval; released = APPROVED FOR PAYMENT '
  '(no money has moved — Abode has no payout rail); withheld = disputed.';
COMMENT ON COLUMN public.incidents.payment_status IS
  'unpaid = not yet settled; payout_sent = the landlord has confirmed they paid '
  'the contractor off-platform (see payout_releases.settled_at).';


-- ── RLS: the parties to a job can see its payment record ─────────────────────

DROP POLICY IF EXISTS "payout_releases_admin_only" ON public.payout_releases;

CREATE POLICY "payout_releases_select" ON public.payout_releases
  FOR SELECT USING (
    public.is_admin()
    OR EXISTS (
      SELECT 1 FROM incidents i
      WHERE i.id = payout_releases.job_id AND i.contractor_id = auth.uid()
    )
    OR EXISTS (
      SELECT 1 FROM incidents i
      JOIN tenancies t ON t.id = i.tenancy_id
      WHERE i.id = payout_releases.job_id
        AND (t.landlord_id = auth.uid() OR public.is_agent_for(t.landlord_id))
    )
  );

-- Writes go through mark_payout_settled() / the release-payout edge function
-- (service role). No direct client INSERT/UPDATE policy on purpose.
CREATE POLICY "payout_releases_admin_write" ON public.payout_releases
  FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());


-- ── Landlord marks a payment genuinely settled ───────────────────────────────

CREATE OR REPLACE FUNCTION public.mark_payout_settled(
  p_job_id    uuid,
  p_method    text,
  p_reference text DEFAULT NULL,
  p_settled_at timestamptz DEFAULT now()
)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_landlord   uuid;
  v_contractor uuid;
  v_amount     numeric;
  v_payout     text;
  v_release    uuid;
BEGIN
  IF p_method NOT IN ('bank_transfer', 'cash', 'cheque', 'invoice', 'other') THEN
    RAISE EXCEPTION 'Unknown payment method';
  END IF;

  IF p_settled_at > now() + interval '1 day' THEN
    RAISE EXCEPTION 'Payment date cannot be in the future';
  END IF;

  SELECT t.landlord_id, i.contractor_id, i.contractor_payout, i.payout_status
    INTO v_landlord, v_contractor, v_amount, v_payout
  FROM incidents i
  JOIN tenancies t ON t.id = i.tenancy_id
  WHERE i.id = p_job_id;

  IF v_landlord IS NULL THEN
    RAISE EXCEPTION 'Job not found';
  END IF;

  IF auth.uid() <> v_landlord
     AND NOT public.is_agent_for(v_landlord)
     AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Not authorised';
  END IF;

  IF v_payout <> 'released' THEN
    RAISE EXCEPTION 'This job has not been approved for payment yet';
  END IF;

  -- Attach to the approval row if there is one; otherwise create the record.
  SELECT id INTO v_release
  FROM payout_releases
  WHERE job_id = p_job_id
  ORDER BY released_at DESC
  LIMIT 1;

  IF v_release IS NULL THEN
    INSERT INTO payout_releases (job_id, amount, released_by, notes)
    VALUES (p_job_id, v_amount, auth.uid(), 'Approved for payment')
    RETURNING id INTO v_release;
  END IF;

  UPDATE payout_releases
  SET settlement_method    = p_method,
      settlement_reference = nullif(trim(coalesce(p_reference, '')), ''),
      settled_at           = p_settled_at,
      settled_by           = auth.uid()
  WHERE id = v_release;

  UPDATE incidents
  SET payment_status       = 'payout_sent',
      payment_confirmed_at = p_settled_at
  WHERE id = p_job_id;

  IF v_contractor IS NOT NULL THEN
    INSERT INTO notifications (user_id, type, title, body, data)
    VALUES (
      v_contractor, 'payout_settled', 'Payment marked as paid',
      CASE WHEN v_amount IS NOT NULL
        THEN 'The landlord has marked £' || to_char(v_amount, 'FM999999990.00')
             || ' as paid to you by '
        ELSE 'The landlord has marked your payment as paid by ' END
      || CASE p_method
           WHEN 'bank_transfer' THEN 'bank transfer'
           WHEN 'cash'          THEN 'cash'
           WHEN 'cheque'        THEN 'cheque'
           WHEN 'invoice'       THEN 'invoice'
           ELSE 'another method' END
      || '. If you have not received it, contact them directly.',
      jsonb_build_object('incident_id', p_job_id)
    );
  END IF;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.mark_payout_settled(uuid, text, text, timestamptz)
  FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.mark_payout_settled(uuid, text, text, timestamptz)
  TO authenticated;


-- ── Backfill: un-lie about jobs already marked "sent" ────────────────────────
-- Rows written under the old semantics claimed payment_status='payout_sent'
-- (rendered as "PAID") at approval time, with no settlement behind them. Reset
-- them to unsettled so they read "Approved for payment"; the landlord can then
-- record how they actually paid. payout_status is left as 'released' — the
-- approval itself was real.

UPDATE public.incidents
SET payment_status       = 'unpaid',
    payment_confirmed_at = NULL
WHERE payment_status = 'payout_sent'
  AND NOT EXISTS (
    SELECT 1 FROM public.payout_releases pr
    WHERE pr.job_id = incidents.id AND pr.settled_at IS NOT NULL
  );


-- ── Settlement state for a set of jobs (contractor + landlord views) ─────────

CREATE OR REPLACE FUNCTION public.job_settlements(p_job_ids uuid[])
RETURNS TABLE (
  job_id               uuid,
  amount               numeric,
  approved_at          timestamptz,
  settled_at           timestamptz,
  settlement_method    text,
  settlement_reference text
)
LANGUAGE sql STABLE SECURITY INVOKER SET search_path = public AS $$
  SELECT DISTINCT ON (pr.job_id)
         pr.job_id, pr.amount, pr.released_at, pr.settled_at,
         pr.settlement_method, pr.settlement_reference
  FROM payout_releases pr
  WHERE pr.job_id = ANY (p_job_ids)
  ORDER BY pr.job_id, pr.released_at DESC;
$$;

REVOKE EXECUTE ON FUNCTION public.job_settlements(uuid[]) FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.job_settlements(uuid[]) TO authenticated;
