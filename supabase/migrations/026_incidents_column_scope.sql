-- ============================================================
-- Abode — Column-scoped incidents_update (Phase 5)
-- Migration 026
--
-- The legacy incidents_update policy from migration 001 lets any tenant,
-- contractor or landlord party to a job update ANY column on it, with only
-- triggers holding a line — and only on payout fields (migration 021). A
-- tenant could rewrite the job's title or category; a landlord could
-- overwrite what a contractor claimed in their own work report or forge a
-- contractor's dispute testimony; a contractor could edit fields that are
-- properly a landlord's editorial call.
--
-- Audited every real .update() call against `incidents` in the Dart client
-- (contractor_providers.dart, dashboard_providers.dart, agent_providers.dart)
-- to build the allowed column set per role from what the product actually
-- does today, not from guesswork — see the ALLOWED arrays below.
--
-- Composes with migration 021, does not replace it: this trigger explicitly
-- never inspects payment_status, which 021's prevent_payout_manipulation
-- continues to own exclusively.
--
-- Trigger ordering matters here, unlike with 021. trg_calculate_payout
-- (BEFORE UPDATE OF quote_amount) derives platform_fee and contractor_payout
-- from quote_amount as a side effect of a column a contractor legitimately
-- writes (submitting a quote). Postgres fires same-timing triggers in
-- alphabetical order by name — if trg_calculate_payout ran first, this
-- trigger would see platform_fee/contractor_payout as "changed" on a write
-- the contractor never touched directly, and a contractor submitting a quote
-- would fail. Rather than widen the contractor's allowed columns to include
-- platform_fee/contractor_payout directly — which would let a contractor set
-- them to anything, reopening exactly what migration 016's original
-- prevent_contractor_payout_manipulation existed to close — this trigger is
-- named to sort BEFORE trg_calculate_payout, so it inspects NEW as the
-- client actually submitted it, before the payout calculation mutates it.
-- Caught by testing every real call site against real accounts before
-- considering this migration done — a first draft got this wrong.
--
-- Also fixes a genuine pre-existing gap found during the audit: no RLS
-- policy on incidents grants admins UPDATE at all — AdminResolveDispute has
-- been silently failing for any admin who isn't also a party to the
-- specific job. Not a Phase 1/2 hole, but the natural place to fix it, since
-- "column-scoped rights per role" necessarily includes the admin role.
-- ============================================================

-- ── Fix: admins can actually update incidents ────────────────────────────

DROP POLICY IF EXISTS "incidents_admin_write" ON public.incidents;
CREATE POLICY "incidents_admin_write" ON public.incidents
  FOR UPDATE USING (public.is_admin()) WITH CHECK (public.is_admin());


-- ── Column scope ──────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.enforce_incident_column_scope()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_role      text;
  v_allowed   text[];
  v_changed   text[];
  v_forbidden text[];
BEGIN
  IF auth.uid() IS NULL THEN RETURN NEW; END IF;   -- service role
  IF public.is_admin() THEN RETURN NEW; END IF;

  SELECT role INTO v_role FROM profiles WHERE id = auth.uid();

  v_allowed := CASE v_role
    -- Tenant: confirm their own visit slot, mark their own side of
    -- completion done. status only moves via those two actions.
    WHEN 'tenant' THEN ARRAY[
      'status', 'is_tenant_completed', 'confirmed_visit_slot'
    ]
    -- Contractor: quote, claim, schedule, report and dispute their own
    -- work. declined_by is theirs via append_declined_by().
    -- confirmed_visit_slot is cleared by ReleaseJob alongside visit_slots.
    -- Deliberately does NOT include platform_fee / contractor_payout — see
    -- the trigger-ordering note below for why a contractor's quote_amount
    -- write doesn't need them listed.
    WHEN 'contractor' THEN ARRAY[
      'status', 'quote_amount', 'contractor_id', 'visit_slots',
      'confirmed_visit_slot', 'contractor_report_text',
      'contractor_report_photos', 'contractor_submitted_at',
      'is_contractor_completed', 'contractor_dispute_response',
      'contractor_dispute_response_at', 'declined_by'
    ]
    -- Landlord / agent (acting for the landlord): the editorial and
    -- approval columns. Deliberately excludes the tenant's and contractor's
    -- own testimony/evidence fields (is_tenant_completed,
    -- contractor_report_*, contractor_dispute_response*,
    -- is_contractor_completed) — a landlord should not be able to forge what
    -- the other parties claimed. payment_status is excluded because 021
    -- owns it exclusively, not because landlords shouldn't touch it.
    WHEN 'landlord' THEN ARRAY[
      'status', 'title', 'description', 'category', 'media_urls',
      'landlord_approved', 'landlord_reviewed_at', 'quote_accepted_at',
      'quote_amount', 'contractor_id', 'platform_fee', 'contractor_payout',
      'platform_fee_pct', 'dispute_reason', 'dispute_raised_at',
      'dispute_resolved_at', 'dispute_resolution', 'dispute_resolved_by',
      'payout_status', 'visit_slots', 'confirmed_visit_slot'
    ]
    WHEN 'agent' THEN ARRAY[
      'status', 'title', 'description', 'category', 'media_urls',
      'landlord_approved', 'landlord_reviewed_at', 'quote_accepted_at',
      'quote_amount', 'contractor_id', 'platform_fee', 'contractor_payout',
      'platform_fee_pct', 'dispute_reason', 'dispute_raised_at',
      'dispute_resolved_at', 'dispute_resolution', 'dispute_resolved_by',
      'payout_status', 'visit_slots', 'confirmed_visit_slot'
    ]
    ELSE ARRAY[]::text[]
  END;

  SELECT array_agg(n.key) INTO v_changed
  FROM jsonb_each(to_jsonb(NEW)) n
  JOIN jsonb_each(to_jsonb(OLD)) o USING (key)
  WHERE n.value IS DISTINCT FROM o.value
    -- payment_status: governed exclusively by migration 021's trigger.
    -- Structural / immutable columns: never a role-scope question.
    AND n.key NOT IN ('payment_status', 'id', 'tenancy_id', 'tenant_id',
                       'created_at', 'updated_at');

  IF v_changed IS NULL THEN RETURN NEW; END IF;

  SELECT array_agg(c) INTO v_forbidden
  FROM unnest(v_changed) c
  WHERE NOT (c = ANY(v_allowed));

  IF v_forbidden IS NOT NULL THEN
    RAISE EXCEPTION '% not permitted to modify: %',
      COALESCE(v_role, 'this account'), array_to_string(v_forbidden, ', ');
  END IF;

  RETURN NEW;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.enforce_incident_column_scope() FROM public;

-- Named trg_aa_... deliberately: BEFORE triggers with the same timing fire in
-- alphabetical order by name, and this must run before trg_calculate_payout
-- (see the file header note) and before trg_prevent_payout_manipulation
-- (021) for the same reason — it should see quote_amount as the contractor
-- submitted it, not the derived fields another trigger writes afterward.
DROP TRIGGER IF EXISTS trg_enforce_incident_column_scope ON public.incidents;
DROP TRIGGER IF EXISTS trg_aa_enforce_incident_column_scope ON public.incidents;
CREATE TRIGGER trg_aa_enforce_incident_column_scope
  BEFORE UPDATE ON public.incidents
  FOR EACH ROW EXECUTE FUNCTION public.enforce_incident_column_scope();
