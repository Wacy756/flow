-- ============================================================
-- Abode — Job matching that scales (Phase 3)
-- Migration 023
--
-- Today: a contractor's client fetches every open job on the platform, then
-- filters by postcode prefix in Dart. Fine at 2 contractors; at 50, every
-- contractor pulls every open job before filtering, and there is no trade
-- matching at all — a plumber sees electrical work.
--
-- This moves RELEVANCE filtering server-side into available_jobs_for_
-- contractor(). AUTHORISATION stays exactly where it already is — RLS on
-- incidents (incidents_read, contractor_can_see_tenancy, contractors_claim_job
-- from migration 018) is untouched by this migration. The two concerns must
-- stay separate: this function is SECURITY INVOKER specifically so it cannot
-- become a second gatekeeper. As INVOKER, every read inside it is still
-- subject to RLS as the calling contractor — this function can only narrow
-- what RLS already permits, never widen it.
--
-- ── Trade vocabulary ──────────────────────────────────────────────────────
-- incidents.category (8 Title Case values, no DB constraint) and
-- contractor_details.work_types are NOT the same vocabulary, and lowercasing
-- does not reconcile them:
--   - contractor_onboarding.dart (initial signup) writes lowercase codes:
--     'plumbing', 'gas', 'general', 'carpentry', 'painting', 'roofing',
--     'landscaping', 'plastering', 'tiling', 'locksmith', 'cleaning'.
--   - kWorkTypes in contractor_profile.dart, used by contractor_setup_
--     sheet.dart (the profile EDIT screen), writes different Title Case
--     labels: 'Plumbing', 'Carpentry', 'Locksmith', 'Electrical', 'Painting',
--     'Roofing', 'Gardening', 'Cleaning', 'General Maintenance', 'HVAC'.
--   'general' and 'General Maintenance' are different strings, not a case
--   variant of one string — a contractor who edits their trades in Settings
--   after onboarding would silently stop matching if we only recognised one
--   vocabulary.
--
-- Chosen fix: incident_category_trades is seeded with BOTH vocabularies
-- verbatim, rather than normalising work_types on write. Rewriting the two
-- onboarding screens onto one shared taxonomy is a real fix this data quality
-- problem deserves, but it's a separate, larger change (touches two live
-- signup/edit flows and needs a backfill of already-stored work_types) that
-- I'm not making as a side effect of this migration. This mapping table
-- tolerates the mess that exists today; it doesn't clean it up.
--
-- ── Geography ─────────────────────────────────────────────────────────────
-- properties.latitude/longitude exists but is populated for 1 of 6 real
-- properties (17%) — real distance matching would silently under-match
-- almost everything right now. postcode_outward() extracts the outward code
-- (splits on space; falls back to trimming the last 3 characters when a
-- contractor's stored "prefix" is actually a full postcode with no space —
-- Katie's service area is stored exactly this way, 'EC1N8EX') and matches by
-- prefix. No PostGIS — not justified by data this sparse.
--
-- ── Empty profile ─────────────────────────────────────────────────────────
-- A contractor with no work_types or no service_areas set previously saw
-- ZERO jobs, silently — indistinguishable from "nothing matches you" versus
-- "you haven't finished your profile". Both test contractors have values
-- set, so this never surfaced in testing. Decided: empty means unrestricted
-- for that dimension (they see everything, not nothing) — trading a bit of
-- irrelevant noise for a profile that's visibly incomplete rather than a
-- pool that's invisibly empty. The Dart layer surfaces a banner prompting
-- them to narrow it.
-- ============================================================


-- ── Outward code extraction ──────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.postcode_outward(p text)
RETURNS text LANGUAGE sql IMMUTABLE SET search_path = public AS $$
  SELECT upper(trim(
    CASE
      WHEN p IS NULL OR trim(p) = '' THEN NULL
      WHEN position(' ' in trim(p)) > 0 THEN split_part(trim(p), ' ', 1)
      WHEN length(trim(p)) > 3 THEN left(trim(p), length(trim(p)) - 3)
      ELSE trim(p)
    END
  ));
$$;

REVOKE EXECUTE ON FUNCTION public.postcode_outward(text) FROM public;
GRANT  EXECUTE ON FUNCTION public.postcode_outward(text) TO authenticated, anon;


-- ── Category ⇄ trade mapping ──────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.incident_category_trades (
  category  text NOT NULL,
  work_type text NOT NULL,
  PRIMARY KEY (category, work_type)
);

COMMENT ON TABLE public.incident_category_trades IS
  'Many-to-many map from incidents.category to contractor_details.work_types '
  'entries, seeded with both live vocabularies (see migration 023). Used only '
  'for relevance filtering in available_jobs_for_contractor() — never an '
  'authorisation boundary.';

ALTER TABLE public.incident_category_trades ENABLE ROW LEVEL SECURITY;

CREATE POLICY "incident_category_trades_read" ON public.incident_category_trades
  FOR SELECT USING (true);

INSERT INTO public.incident_category_trades (category, work_type) VALUES
  ('Plumbing', 'plumbing'), ('Plumbing', 'Plumbing'),

  ('Electrical', 'electrical'), ('Electrical', 'Electrical'),

  ('Heating', 'gas'), ('Heating', 'HVAC'),
  ('Heating', 'plumbing'), ('Heating', 'Plumbing'),

  ('Damp & Mould', 'general'), ('Damp & Mould', 'General Maintenance'),
  ('Damp & Mould', 'plumbing'), ('Damp & Mould', 'Plumbing'),
  ('Damp & Mould', 'roofing'), ('Damp & Mould', 'Roofing'),

  ('Structural', 'general'), ('Structural', 'General Maintenance'),
  ('Structural', 'carpentry'), ('Structural', 'Carpentry'),
  ('Structural', 'roofing'), ('Structural', 'Roofing'),

  ('Pest Control', 'general'), ('Pest Control', 'General Maintenance'),

  ('Appliances', 'electrical'), ('Appliances', 'Electrical'),
  ('Appliances', 'plumbing'), ('Appliances', 'Plumbing'),
  ('Appliances', 'general'), ('Appliances', 'General Maintenance')
ON CONFLICT DO NOTHING;

-- Note: locksmith / cleaning / painting / landscaping / gardening / plastering
-- / tiling have no corresponding incident category today — a contractor whose
-- only trade is one of these sees nothing from the open pool unless linked to
-- a landlord directly. That's a real gap in the category list, not a bug in
-- this matching logic; not fixed here (out of Phase 3's scope).


-- ── The relevance RPC ─────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.available_jobs_for_contractor()
RETURNS SETOF public.incidents
LANGUAGE sql STABLE SECURITY INVOKER SET search_path = public AS $$
  WITH me AS (
    SELECT work_types, service_areas
    FROM contractor_details
    WHERE contractor_id = auth.uid()
  )
  SELECT i.*
  FROM incidents i
  JOIN tenancies t ON t.id = i.tenancy_id
  WHERE i.status = 'approved'
    AND i.contractor_id IS NULL
    AND NOT (auth.uid()::text = ANY (COALESCE(i.declined_by, '{}')))
    AND (
      -- Linked contractors bypass relevance entirely for their own
      -- landlord's jobs — trade and area are irrelevant to that decision.
      public.is_linked_contractor_for(t.landlord_id)
      OR (
        public.is_verified_contractor()
        AND (
          -- Trade match. Empty/unset work_types = unrestricted, not zero.
          i.category IS NULL
          OR lower(trim(i.category)) = 'other'
          OR COALESCE((SELECT work_types FROM me), '{}') = '{}'
          OR EXISTS (
            SELECT 1
            FROM unnest((SELECT work_types FROM me)) wt
            JOIN incident_category_trades ct
              ON lower(trim(ct.category)) = lower(trim(i.category))
             AND lower(trim(ct.work_type)) = lower(trim(wt))
          )
        )
        AND (
          -- Geography match. Empty/unset service_areas = unrestricted.
          COALESCE((SELECT service_areas FROM me), '[]'::jsonb) = '[]'::jsonb
          OR EXISTS (
            SELECT 1 FROM jsonb_array_elements((SELECT service_areas FROM me)) area
            WHERE public.postcode_outward(i.property_postcode)
                  LIKE public.postcode_outward(area->>'postcode_prefix') || '%'
          )
        )
      )
    )
  ORDER BY i.created_at DESC;
$$;

REVOKE EXECUTE ON FUNCTION public.available_jobs_for_contractor() FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.available_jobs_for_contractor() TO authenticated;
