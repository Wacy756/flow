-- ============================================================
-- Abode — Landlord-owned contractor relationships
-- Migration 018  (Phase 1)
--
-- Why:
--   create_contractor_invite(text) is admin-only, so today the founder must
--   personally invite every contractor for every landlord. Abode is not an
--   open marketplace: each landlord works with their own trusted trades.
--   Both models must coexist — a landlord's private contractors, plus the
--   centrally-vetted pool.
--
-- What this adds:
--   1. landlord_contractors link table, modelled on agency_landlords (016):
--      links start 'pending', parties are immutable, and only the invited
--      contractor can activate one.
--   2. A landlord-callable invite path that reuses contractor_invites and
--      its token, alongside the unchanged admin central-vetting path.
--   3. auto_link_contractor_invite() also activates the landlord link when a
--      contractor signs up through a landlord's invite email.
--   4. Contractor job visibility = jobs from linked landlords, PLUS the open
--      pool if centrally vetted. Enforced in RLS, not in Dart.
--   5. assign_contractor_to_job() so a landlord can hand a job to a linked
--      contractor instead of waiting for a pool pickup.
-- ============================================================


-- ── 1. Link table ────────────────────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.landlord_contractors (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  landlord_id    uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  -- NULL until an email-invited contractor signs up and is auto-linked.
  contractor_id  uuid REFERENCES public.profiles(id) ON DELETE CASCADE,
  invited_email  text,
  status         text NOT NULL DEFAULT 'pending'
                   CHECK (status IN ('pending', 'active', 'revoked')),
  invited_at     timestamptz NOT NULL DEFAULT now(),
  accepted_at    timestamptz,
  created_at     timestamptz NOT NULL DEFAULT now(),

  -- A link must name someone: an existing contractor, or an email to claim.
  CONSTRAINT landlord_contractors_target_present
    CHECK (contractor_id IS NOT NULL OR invited_email IS NOT NULL),
  -- A link cannot be active without a real contractor on it.
  CONSTRAINT landlord_contractors_active_needs_contractor
    CHECK (status <> 'active' OR contractor_id IS NOT NULL)
);

CREATE UNIQUE INDEX IF NOT EXISTS landlord_contractors_pair_uniq
  ON public.landlord_contractors (landlord_id, contractor_id)
  WHERE contractor_id IS NOT NULL;

CREATE UNIQUE INDEX IF NOT EXISTS landlord_contractors_email_uniq
  ON public.landlord_contractors (landlord_id, lower(invited_email))
  WHERE contractor_id IS NULL AND invited_email IS NOT NULL;

CREATE INDEX IF NOT EXISTS landlord_contractors_contractor_idx
  ON public.landlord_contractors (contractor_id) WHERE contractor_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS landlord_contractors_email_idx
  ON public.landlord_contractors (lower(invited_email)) WHERE invited_email IS NOT NULL;

COMMENT ON TABLE public.landlord_contractors IS
  'A landlord''s own trusted contractors. Separate from central vetting '
  '(contractor_details.verification_status) — a contractor may be linked to a '
  'landlord without being in the open pool, and vice versa.';

ALTER TABLE public.landlord_contractors ENABLE ROW LEVEL SECURITY;

-- Landlord sees their own links; contractor sees links naming them.
DROP POLICY IF EXISTS "landlord_contractors_select" ON public.landlord_contractors;
CREATE POLICY "landlord_contractors_select" ON public.landlord_contractors
  FOR SELECT USING (
    landlord_id   = auth.uid()
    OR contractor_id = auth.uid()
    OR public.is_agent_for(landlord_id)
    OR public.is_admin()
  );

-- Only a landlord may create a link, only for themselves, only as 'pending'.
DROP POLICY IF EXISTS "landlord_contractors_insert" ON public.landlord_contractors;
CREATE POLICY "landlord_contractors_insert" ON public.landlord_contractors
  FOR INSERT WITH CHECK (
    landlord_id = auth.uid()
    AND status  = 'pending'
    AND accepted_at IS NULL
    AND EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'landlord')
  );

-- Landlord may revoke; contractor may accept. The trigger below decides which
-- transitions each party is actually allowed to make.
DROP POLICY IF EXISTS "landlord_contractors_update" ON public.landlord_contractors;
CREATE POLICY "landlord_contractors_update" ON public.landlord_contractors
  FOR UPDATE USING (
    landlord_id = auth.uid() OR contractor_id = auth.uid() OR public.is_admin()
  );

DROP POLICY IF EXISTS "landlord_contractors_delete" ON public.landlord_contractors;
CREATE POLICY "landlord_contractors_delete" ON public.landlord_contractors
  FOR DELETE USING (landlord_id = auth.uid() OR public.is_admin());


-- ── Lifecycle guard (mirrors enforce_agency_landlord_transitions) ────────────

CREATE OR REPLACE FUNCTION public.enforce_landlord_contractor_transitions()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF auth.uid() IS NULL THEN RETURN NEW; END IF;   -- service role / trigger path
  IF public.is_admin() THEN RETURN NEW; END IF;

  IF NEW.landlord_id IS DISTINCT FROM OLD.landlord_id THEN
    RAISE EXCEPTION 'The landlord on a contractor link cannot be changed';
  END IF;

  -- The contractor slot is claimed once and never re-pointed.
  IF OLD.contractor_id IS NOT NULL
     AND NEW.contractor_id IS DISTINCT FROM OLD.contractor_id THEN
    RAISE EXCEPTION 'The contractor on a link cannot be changed';
  END IF;

  IF OLD.contractor_id IS NULL
     AND NEW.contractor_id IS DISTINCT FROM OLD.contractor_id
     AND NEW.contractor_id <> auth.uid() THEN
    RAISE EXCEPTION 'Only the invited contractor can claim a link';
  END IF;

  -- Activation is the contractor's decision alone — a landlord cannot
  -- self-serve an active link to someone who never agreed.
  IF NEW.status = 'active' AND OLD.status IS DISTINCT FROM 'active'
     AND auth.uid() IS DISTINCT FROM COALESCE(NEW.contractor_id, OLD.contractor_id) THEN
    RAISE EXCEPTION 'Only the invited contractor can accept a link';
  END IF;

  RETURN NEW;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.enforce_landlord_contractor_transitions() FROM public;

DROP TRIGGER IF EXISTS trg_landlord_contractor_transitions ON public.landlord_contractors;
CREATE TRIGGER trg_landlord_contractor_transitions
  BEFORE UPDATE ON public.landlord_contractors
  FOR EACH ROW EXECUTE FUNCTION public.enforce_landlord_contractor_transitions();


-- ── Visibility helper ────────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.is_linked_contractor_for(p_landlord uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT p_landlord IS NOT NULL AND EXISTS (
    SELECT 1 FROM landlord_contractors
    WHERE contractor_id = auth.uid()
      AND landlord_id   = p_landlord
      AND status        = 'active'
  );
$$;

REVOKE EXECUTE ON FUNCTION public.is_linked_contractor_for(uuid) FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.is_linked_contractor_for(uuid) TO authenticated;

-- A contractor needs to see the name of the landlord who invited them.
DROP POLICY IF EXISTS "profiles_select_linked_landlord" ON public.profiles;
CREATE POLICY "profiles_select_linked_landlord" ON public.profiles
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.landlord_contractors lc
      WHERE lc.landlord_id   = profiles.id
        AND lc.contractor_id = auth.uid()
    )
  );


-- ── 2. Invite path ───────────────────────────────────────────────────────────

-- Internal: mint (or reuse) a contractor_invites token. Not callable directly —
-- the two public entry points below carry the authorisation checks.
CREATE OR REPLACE FUNCTION public.mint_contractor_invite(p_email text, p_inviter uuid)
RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_token TEXT;
  v_email TEXT := lower(trim(p_email));
BEGIN
  IF v_email !~ '^[^\s@]+@[^\s@]+\.[^\s@]+$' THEN
    RAISE EXCEPTION 'Invalid email address';
  END IF;

  SELECT token INTO v_token
  FROM contractor_invites
  WHERE email = v_email AND expires_at > now() AND accepted_at IS NULL
  LIMIT 1;

  IF v_token IS NOT NULL THEN RETURN v_token; END IF;

  v_token := translate(encode(gen_random_bytes(24), 'base64'), '+/=', '-_');
  INSERT INTO contractor_invites (email, invited_by, token)
  VALUES (v_email, p_inviter, v_token);

  RETURN v_token;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.mint_contractor_invite(text, uuid) FROM public, anon, authenticated;

-- Admin path — central vetting. Behaviour unchanged, logic now shared.
CREATE OR REPLACE FUNCTION public.create_contractor_invite(p_email text)
RETURNS text LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Not authorised';
  END IF;
  RETURN public.mint_contractor_invite(p_email, auth.uid());
END;
$$;

-- Landlord path — invite my own contractor. Creates the invite token AND a
-- pending link. If the email already belongs to a contractor account the link
-- names them directly, but it still starts 'pending': they must accept.
CREATE OR REPLACE FUNCTION public.create_landlord_contractor_invite(p_email text)
RETURNS TABLE (token text, link_id uuid, already_registered boolean)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_landlord   uuid := auth.uid();
  v_email      text := lower(trim(p_email));
  v_contractor uuid;
  v_token      text;
  v_link       uuid;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM profiles WHERE id = v_landlord AND (role = 'landlord' OR is_admin)
  ) THEN
    RAISE EXCEPTION 'Not authorised';
  END IF;

  SELECT id INTO v_contractor
  FROM profiles
  WHERE lower(email) = v_email AND role = 'contractor'
  LIMIT 1;

  IF v_contractor IS NOT NULL THEN
    -- Re-inviting someone already linked is a no-op, not a duplicate.
    SELECT id INTO v_link FROM landlord_contractors
    WHERE landlord_id = v_landlord AND contractor_id = v_contractor;

    IF v_link IS NULL THEN
      INSERT INTO landlord_contractors (landlord_id, contractor_id, invited_email, status)
      VALUES (v_landlord, v_contractor, v_email, 'pending')
      RETURNING id INTO v_link;
    ELSE
      UPDATE landlord_contractors
      SET status = 'pending', invited_at = now()
      WHERE id = v_link AND status = 'revoked';
    END IF;

    INSERT INTO notifications (user_id, type, title, body, data)
    VALUES (
      v_contractor, 'landlord_contractor_invite', 'A landlord wants to add you',
      COALESCE((SELECT full_name FROM profiles WHERE id = v_landlord), 'A landlord')
        || ' has invited you to their contractor list on Abode.',
      jsonb_build_object('link_id', v_link)
    );

    RETURN QUERY SELECT NULL::text, v_link, true;
  ELSE
    v_token := public.mint_contractor_invite(v_email, v_landlord);

    SELECT id INTO v_link FROM landlord_contractors
    WHERE landlord_id = v_landlord AND contractor_id IS NULL
      AND lower(invited_email) = v_email;

    IF v_link IS NULL THEN
      INSERT INTO landlord_contractors (landlord_id, invited_email, status)
      VALUES (v_landlord, v_email, 'pending')
      RETURNING id INTO v_link;
    ELSE
      UPDATE landlord_contractors SET invited_at = now() WHERE id = v_link;
    END IF;

    RETURN QUERY SELECT v_token, v_link, false;
  END IF;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.create_landlord_contractor_invite(text) FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.create_landlord_contractor_invite(text) TO authenticated;

-- Contractor accepts or declines a landlord's invitation.
CREATE OR REPLACE FUNCTION public.respond_to_landlord_link(p_link uuid, p_accept boolean)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_landlord uuid;
BEGIN
  SELECT landlord_id INTO v_landlord
  FROM landlord_contractors
  WHERE id = p_link AND contractor_id = auth.uid() AND status = 'pending';

  IF v_landlord IS NULL THEN
    RAISE EXCEPTION 'No pending invitation found';
  END IF;

  IF p_accept THEN
    UPDATE landlord_contractors
    SET status = 'active', accepted_at = now()
    WHERE id = p_link;

    INSERT INTO notifications (user_id, type, title, body, data)
    VALUES (
      v_landlord, 'contractor_link_accepted', 'Contractor accepted',
      COALESCE((SELECT full_name FROM profiles WHERE id = auth.uid()), 'Your contractor')
        || ' has joined your contractor list.',
      jsonb_build_object('link_id', p_link)
    );
  ELSE
    UPDATE landlord_contractors SET status = 'revoked' WHERE id = p_link;
  END IF;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.respond_to_landlord_link(uuid, boolean) FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.respond_to_landlord_link(uuid, boolean) TO authenticated;


-- ── 3. Auto-link on signup ───────────────────────────────────────────────────
-- Existing behaviour (mark contractor_invites accepted) is preserved; we add
-- activation of any landlord link that was waiting on this email. Signing up
-- through the landlord's own invite email IS the contractor's consent, so the
-- link goes straight to 'active' — no second accept step.

CREATE OR REPLACE FUNCTION public.auto_link_contractor_invite()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_email TEXT;
BEGIN
  SELECT lower(trim(email)) INTO v_email FROM profiles WHERE id = NEW.contractor_id;
  IF v_email IS NULL THEN RETURN NEW; END IF;

  UPDATE contractor_invites
  SET accepted_at = now(), profile_id = NEW.contractor_id
  WHERE email = v_email
    AND accepted_at IS NULL;

  -- Claim + activate landlord links that named this email.
  UPDATE landlord_contractors
  SET contractor_id = NEW.contractor_id,
      status        = 'active',
      accepted_at   = now()
  WHERE contractor_id IS NULL
    AND lower(invited_email) = v_email
    AND status = 'pending'
    -- Guard the partial unique index: skip if this landlord already has a
    -- direct link to this contractor.
    AND NOT EXISTS (
      SELECT 1 FROM landlord_contractors lc2
      WHERE lc2.landlord_id   = landlord_contractors.landlord_id
        AND lc2.contractor_id = NEW.contractor_id
    );

  RETURN NEW;
END;
$$;


-- ── 4. Job visibility: linked landlords + open pool if centrally vetted ──────

-- Assigned jobs are always visible. Otherwise: an open job is visible to a
-- contractor linked to that job's landlord, or to a centrally-vetted
-- contractor (the open pool).
CREATE OR REPLACE FUNCTION public.contractor_can_see_tenancy(p_tenancy uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1
    FROM incidents i
    JOIN tenancies t ON t.id = i.tenancy_id
    WHERE i.tenancy_id = p_tenancy
      AND (
        i.contractor_id = auth.uid()
        OR (
          i.contractor_id IS NULL
          AND i.status = 'approved'
          AND (
            public.is_linked_contractor_for(t.landlord_id)
            OR public.is_verified_contractor()
          )
        )
      )
  );
$$;

-- Legacy policy from 001: grants EVERY authenticated user SELECT on every
-- approved unassigned incident, with no contractor check at all. It is
-- permissive, so it defeats the scoping in incidents_read below.
DROP POLICY IF EXISTS "incidents_select" ON public.incidents;

DROP POLICY IF EXISTS "incidents_read" ON public.incidents;
CREATE POLICY "incidents_read" ON public.incidents FOR SELECT USING (
  auth.uid() = tenant_id
  OR auth.uid() = contractor_id
  OR EXISTS (
    SELECT 1 FROM tenancies t WHERE t.id = incidents.tenancy_id AND t.landlord_id = auth.uid()
  )
  OR public.is_agent_for_tenancy(tenancy_id)
  -- Open jobs: my linked landlords' jobs, or the whole pool if centrally vetted.
  OR (
    contractor_id IS NULL AND status = 'approved' AND (
      public.is_verified_contractor()
      OR public.is_linked_contractor_for(
           (SELECT t.landlord_id FROM tenancies t WHERE t.id = incidents.tenancy_id))
    )
  )
  OR public.is_admin()
);

-- Claiming an open job follows the same rule as seeing one.
DROP POLICY IF EXISTS "contractors_claim_job" ON public.incidents;
CREATE POLICY "contractors_claim_job" ON public.incidents FOR UPDATE
  USING (
    status = 'approved' AND contractor_id IS NULL AND (
      public.is_verified_contractor()
      OR public.is_linked_contractor_for(
           (SELECT t.landlord_id FROM tenancies t WHERE t.id = incidents.tenancy_id))
    )
  )
  WITH CHECK (contractor_id = auth.uid());


-- ── 5. Landlord assigns a linked contractor directly ─────────────────────────

CREATE OR REPLACE FUNCTION public.assign_contractor_to_job(
  p_incident uuid, p_contractor uuid
)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_landlord uuid;
  v_title    text;
  v_status   text;
  v_existing uuid;
BEGIN
  SELECT t.landlord_id, i.title, i.status, i.contractor_id
    INTO v_landlord, v_title, v_status, v_existing
  FROM incidents i
  JOIN tenancies t ON t.id = i.tenancy_id
  WHERE i.id = p_incident;

  IF v_landlord IS NULL THEN
    RAISE EXCEPTION 'Job not found';
  END IF;

  IF auth.uid() <> v_landlord
     AND NOT public.is_agent_for(v_landlord)
     AND NOT public.is_admin() THEN
    RAISE EXCEPTION 'Not authorised';
  END IF;

  IF v_existing IS NOT NULL AND v_existing <> p_contractor THEN
    RAISE EXCEPTION 'This job already has a contractor assigned';
  END IF;

  IF v_status NOT IN ('reported', 'approved') THEN
    RAISE EXCEPTION 'This job can no longer be reassigned';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM landlord_contractors
    WHERE landlord_id = v_landlord AND contractor_id = p_contractor AND status = 'active'
  ) THEN
    RAISE EXCEPTION 'That contractor is not on your active contractor list';
  END IF;

  UPDATE incidents
  SET contractor_id = p_contractor,
      status        = 'approved'
  WHERE id = p_incident;

  INSERT INTO notifications (user_id, type, title, body, data)
  VALUES (
    p_contractor, 'job_assigned', 'New job assigned to you',
    COALESCE(v_title, 'A maintenance job') || ' — assigned to you directly.',
    jsonb_build_object('incident_id', p_incident)
  );
END;
$$;

REVOKE EXECUTE ON FUNCTION public.assign_contractor_to_job(uuid, uuid) FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.assign_contractor_to_job(uuid, uuid) TO authenticated;


-- ── Landlord's contractor list (names + link state in one call) ──────────────

CREATE OR REPLACE FUNCTION public.list_my_contractors()
RETURNS TABLE (
  link_id       uuid,
  contractor_id uuid,
  full_name     text,
  email         text,
  phone         text,
  status        text,
  invited_at    timestamptz,
  accepted_at   timestamptz,
  work_types    text[],
  verification_status text,
  average_rating numeric,
  total_ratings  integer
)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT lc.id, lc.contractor_id,
         p.full_name, COALESCE(p.email, lc.invited_email), p.phone,
         lc.status, lc.invited_at, lc.accepted_at,
         cd.work_types, cd.verification_status, cd.average_rating, cd.total_ratings
  FROM landlord_contractors lc
  LEFT JOIN profiles p ON p.id = lc.contractor_id
  LEFT JOIN contractor_details cd ON cd.contractor_id = lc.contractor_id
  WHERE lc.landlord_id = auth.uid()
  ORDER BY (lc.status = 'active') DESC, lc.invited_at DESC;
$$;

REVOKE EXECUTE ON FUNCTION public.list_my_contractors() FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.list_my_contractors() TO authenticated;

-- Contractor's side: which landlords have invited or linked me.
CREATE OR REPLACE FUNCTION public.list_my_landlords()
RETURNS TABLE (
  link_id      uuid,
  landlord_id  uuid,
  full_name    text,
  status       text,
  invited_at   timestamptz,
  accepted_at  timestamptz
)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT lc.id, lc.landlord_id, p.full_name, lc.status, lc.invited_at, lc.accepted_at
  FROM landlord_contractors lc
  LEFT JOIN profiles p ON p.id = lc.landlord_id
  WHERE lc.contractor_id = auth.uid()
  ORDER BY (lc.status = 'pending') DESC, lc.invited_at DESC;
$$;

REVOKE EXECUTE ON FUNCTION public.list_my_landlords() FROM public, anon;
GRANT  EXECUTE ON FUNCTION public.list_my_landlords() TO authenticated;
