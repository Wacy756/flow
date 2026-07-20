-- ============================================================
-- Abode — Scope agent/contractor access & close RLS gaps
-- Migration 016
--
-- Problems fixed:
--   1. Every "agent" policy granted PLATFORM-WIDE access: any account that
--      self-selects role='agent' at signup could read (and often write)
--      every tenancy, incident, rent payment, certificate, compliance doc,
--      rent review and Section 8 notice on the platform. Agents are now
--      scoped to landlords actively linked via agency_landlords.
--   2. Contractors could read ALL tenancies (001: tenancies_agent_read
--      included role='contractor'). Now scoped to tenancies where they have
--      an assigned job or an open unassigned approved job.
--   3. agency_landlords could be forged: an agent could INSERT a link with
--      status='active' (self-granting portfolio access), or UPDATE their own
--      row to re-point landlord_id at any landlord. Links now start as
--      'pending', only the landlord can activate them, and the parties on a
--      link are immutable.
--   4. applications had WITH CHECK (true): any user could INSERT rows as
--      someone else, and applicants could self-approve. Now scoped.
--   5. properties had SELECT USING (true): every address + landlord id was
--      readable by any (even anon) key holder. Now scoped to involved
--      parties, plus properties with an active public listing.
--   6. An invited tenant accepting a tenancy could modify any column
--      (rent, deposit, dates) in the same UPDATE. A trigger now restricts
--      the accept transition to the intended columns.
-- ============================================================


-- ── Helper functions (SECURITY DEFINER: bypass RLS inside policy checks and
--    avoid cross-table policy recursion) ─────────────────────────────────────

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND is_admin = true);
$$;

-- Agent ⇄ landlord relationship must be an *accepted* link.
CREATE OR REPLACE FUNCTION public.is_agent_for(p_landlord uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT p_landlord IS NOT NULL AND EXISTS (
    SELECT 1 FROM agency_landlords
    WHERE agency_id = auth.uid()
      AND landlord_id = p_landlord
      AND status = 'active'
  );
$$;

-- Agent access to a tenancy = active link to that tenancy's landlord.
CREATE OR REPLACE FUNCTION public.is_agent_for_tenancy(p_tenancy uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1
    FROM tenancies t
    JOIN agency_landlords al
      ON al.landlord_id = t.landlord_id
     AND al.agency_id   = auth.uid()
     AND al.status      = 'active'
    WHERE t.id = p_tenancy
  );
$$;

-- Verified contractor visibility of a tenancy: assigned to one of its jobs,
-- or there is an open unassigned approved job on it (job board).
CREATE OR REPLACE FUNCTION public.contractor_can_see_tenancy(p_tenancy uuid)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM contractor_details cd
    WHERE cd.contractor_id = auth.uid() AND cd.verification_status = 'approved'
  ) AND EXISTS (
    SELECT 1 FROM incidents i
    WHERE i.tenancy_id = p_tenancy
      AND (i.contractor_id = auth.uid()
           OR (i.contractor_id IS NULL AND i.status = 'approved'))
  );
$$;

REVOKE EXECUTE ON FUNCTION public.is_admin() FROM public, anon;
REVOKE EXECUTE ON FUNCTION public.is_agent_for(uuid) FROM public, anon;
REVOKE EXECUTE ON FUNCTION public.is_agent_for_tenancy(uuid) FROM public, anon;
REVOKE EXECUTE ON FUNCTION public.contractor_can_see_tenancy(uuid) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_agent_for(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_agent_for_tenancy(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.contractor_can_see_tenancy(uuid) TO authenticated;


-- ── 3. Harden agency_landlords lifecycle (do this before relying on it) ──────

-- Links created by agents must start as 'pending' — never directly 'active'.
DROP POLICY IF EXISTS "agency_landlords_insert" ON agency_landlords;
CREATE POLICY "agency_landlords_insert" ON agency_landlords
  FOR INSERT WITH CHECK (
    agency_id = auth.uid() AND
    status = 'pending' AND
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'agent')
  );

-- Parties on a link are immutable; only the landlord can activate a link.
CREATE OR REPLACE FUNCTION public.enforce_agency_landlord_transitions()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF auth.uid() IS NULL THEN RETURN NEW; END IF;  -- service role
  IF public.is_admin() THEN RETURN NEW; END IF;

  IF NEW.agency_id   IS DISTINCT FROM OLD.agency_id
     OR NEW.landlord_id IS DISTINCT FROM OLD.landlord_id THEN
    RAISE EXCEPTION 'The parties on an agency link cannot be changed';
  END IF;

  IF NEW.status IS DISTINCT FROM OLD.status
     AND NEW.status = 'active'
     AND auth.uid() <> OLD.landlord_id THEN
    RAISE EXCEPTION 'Only the invited landlord can accept an agency link';
  END IF;

  RETURN NEW;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.enforce_agency_landlord_transitions() FROM public;

DROP TRIGGER IF EXISTS trg_agency_landlord_transitions ON agency_landlords;
CREATE TRIGGER trg_agency_landlord_transitions
  BEFORE UPDATE ON agency_landlords
  FOR EACH ROW EXECUTE FUNCTION public.enforce_agency_landlord_transitions();


-- ── 1+2. tenancies: scope agent & contractor read ────────────────────────────

DROP POLICY IF EXISTS "tenancies_agent_read" ON tenancies;
CREATE POLICY "tenancies_agent_read" ON tenancies FOR SELECT
  USING (
    public.is_agent_for(landlord_id)
    OR public.contractor_can_see_tenancy(id)
    OR public.is_admin()
  );

-- Agents manage tenancies for landlords they are actively linked to (create,
-- edit, end). Scoped to the link — never platform-wide.
DROP POLICY IF EXISTS "tenancies_agent_write" ON tenancies;
CREATE POLICY "tenancies_agent_write" ON tenancies FOR ALL
  USING (public.is_agent_for(landlord_id))
  WITH CHECK (public.is_agent_for(landlord_id));


-- ── incidents: scope agent clauses; keep contractor job board working ────────

DROP POLICY IF EXISTS "incidents_read" ON incidents;
CREATE POLICY "incidents_read" ON incidents FOR SELECT USING (
  auth.uid() = tenant_id
  OR auth.uid() = contractor_id
  OR EXISTS (
    SELECT 1 FROM tenancies t WHERE t.id = incidents.tenancy_id AND t.landlord_id = auth.uid()
  )
  OR public.is_agent_for_tenancy(tenancy_id)
  -- Verified contractors can browse unassigned approved jobs
  OR (contractor_id IS NULL AND status = 'approved' AND EXISTS (
        SELECT 1 FROM contractor_details cd
        WHERE cd.contractor_id = auth.uid() AND cd.verification_status = 'approved'))
  OR public.is_admin()
);

DROP POLICY IF EXISTS "incidents_agent_write" ON incidents;
CREATE POLICY "incidents_agent_write" ON incidents FOR ALL
  USING (public.is_agent_for_tenancy(tenancy_id))
  WITH CHECK (public.is_agent_for_tenancy(tenancy_id));


-- ── compliance_certificates: scope agent clause ──────────────────────────────

DROP POLICY IF EXISTS "certs_select" ON compliance_certificates;
DROP POLICY IF EXISTS "certs_write"  ON compliance_certificates;

CREATE POLICY "certs_select" ON compliance_certificates FOR SELECT
  USING (
    EXISTS (SELECT 1 FROM properties WHERE id = compliance_certificates.property_id AND landlord_id = auth.uid()) OR
    EXISTS (SELECT 1 FROM tenancies  WHERE id = compliance_certificates.tenancy_id  AND landlord_id = auth.uid()) OR
    EXISTS (SELECT 1 FROM tenancies  WHERE id = compliance_certificates.tenancy_id  AND tenant_id   = auth.uid()) OR
    (compliance_certificates.property_id IS NOT NULL AND
     public.is_agent_for((SELECT landlord_id FROM properties WHERE id = compliance_certificates.property_id))) OR
    public.is_agent_for_tenancy(compliance_certificates.tenancy_id) OR
    public.is_admin()
  );

CREATE POLICY "certs_write" ON compliance_certificates FOR ALL
  USING (
    EXISTS (SELECT 1 FROM properties WHERE id = compliance_certificates.property_id AND landlord_id = auth.uid()) OR
    EXISTS (SELECT 1 FROM tenancies  WHERE id = compliance_certificates.tenancy_id  AND landlord_id = auth.uid()) OR
    (compliance_certificates.property_id IS NOT NULL AND
     public.is_agent_for((SELECT landlord_id FROM properties WHERE id = compliance_certificates.property_id))) OR
    public.is_agent_for_tenancy(compliance_certificates.tenancy_id) OR
    public.is_admin()
  )
  WITH CHECK (
    EXISTS (SELECT 1 FROM properties WHERE id = compliance_certificates.property_id AND landlord_id = auth.uid()) OR
    EXISTS (SELECT 1 FROM tenancies  WHERE id = compliance_certificates.tenancy_id  AND landlord_id = auth.uid()) OR
    (compliance_certificates.property_id IS NOT NULL AND
     public.is_agent_for((SELECT landlord_id FROM properties WHERE id = compliance_certificates.property_id))) OR
    public.is_agent_for_tenancy(compliance_certificates.tenancy_id) OR
    public.is_admin()
  );


-- ── compliance_docs: scope agent clause ──────────────────────────────────────

DROP POLICY IF EXISTS "compliance_docs_select" ON compliance_docs;
DROP POLICY IF EXISTS "compliance_docs_write"  ON compliance_docs;

CREATE POLICY "compliance_docs_select" ON compliance_docs FOR SELECT
  USING (
    EXISTS (SELECT 1 FROM tenancies
            WHERE id = compliance_docs.tenancy_id AND landlord_id = auth.uid()) OR
    EXISTS (SELECT 1 FROM tenancies
            WHERE id = compliance_docs.tenancy_id AND tenant_id = auth.uid()) OR
    public.is_agent_for_tenancy(compliance_docs.tenancy_id) OR
    public.is_admin()
  );

CREATE POLICY "compliance_docs_write" ON compliance_docs FOR ALL
  USING (
    EXISTS (SELECT 1 FROM tenancies
            WHERE id = compliance_docs.tenancy_id AND landlord_id = auth.uid()) OR
    public.is_agent_for_tenancy(compliance_docs.tenancy_id) OR
    public.is_admin()
  )
  WITH CHECK (
    EXISTS (SELECT 1 FROM tenancies
            WHERE id = compliance_docs.tenancy_id AND landlord_id = auth.uid()) OR
    public.is_agent_for_tenancy(compliance_docs.tenancy_id) OR
    public.is_admin()
  );


-- ── rent_payments: scope agent policy ────────────────────────────────────────

DROP POLICY IF EXISTS "rent_payments_agent" ON rent_payments;
CREATE POLICY "rent_payments_agent" ON rent_payments FOR ALL
  USING (public.is_agent_for_tenancy(tenancy_id) OR public.is_admin())
  WITH CHECK (public.is_agent_for_tenancy(tenancy_id) OR public.is_admin());


-- ── rent_reviews: scope agent clause ─────────────────────────────────────────

DROP POLICY IF EXISTS "rent_reviews_select" ON rent_reviews;
DROP POLICY IF EXISTS "rent_reviews_write"  ON rent_reviews;

CREATE POLICY "rent_reviews_select" ON rent_reviews FOR SELECT
  USING (
    EXISTS (SELECT 1 FROM tenancies WHERE id = rent_reviews.tenancy_id AND landlord_id = auth.uid()) OR
    EXISTS (SELECT 1 FROM tenancies WHERE id = rent_reviews.tenancy_id AND tenant_id   = auth.uid()) OR
    public.is_agent_for_tenancy(rent_reviews.tenancy_id) OR
    public.is_admin()
  );

CREATE POLICY "rent_reviews_write" ON rent_reviews FOR ALL
  USING (
    EXISTS (SELECT 1 FROM tenancies WHERE id = rent_reviews.tenancy_id AND landlord_id = auth.uid()) OR
    public.is_agent_for_tenancy(rent_reviews.tenancy_id) OR
    public.is_admin()
  )
  WITH CHECK (
    EXISTS (SELECT 1 FROM tenancies WHERE id = rent_reviews.tenancy_id AND landlord_id = auth.uid()) OR
    public.is_agent_for_tenancy(rent_reviews.tenancy_id) OR
    public.is_admin()
  );


-- ── section8_grounds: scope agent clause ─────────────────────────────────────

DROP POLICY IF EXISTS "s8_select" ON section8_grounds;
DROP POLICY IF EXISTS "s8_write"  ON section8_grounds;

CREATE POLICY "s8_select" ON section8_grounds FOR SELECT
  USING (
    EXISTS (SELECT 1 FROM tenancies WHERE id = section8_grounds.tenancy_id AND landlord_id = auth.uid()) OR
    EXISTS (SELECT 1 FROM tenancies WHERE id = section8_grounds.tenancy_id AND tenant_id   = auth.uid()) OR
    public.is_agent_for_tenancy(section8_grounds.tenancy_id) OR
    public.is_admin()
  );

CREATE POLICY "s8_write" ON section8_grounds FOR ALL
  USING (
    EXISTS (SELECT 1 FROM tenancies WHERE id = section8_grounds.tenancy_id AND landlord_id = auth.uid()) OR
    public.is_agent_for_tenancy(section8_grounds.tenancy_id) OR
    public.is_admin()
  )
  WITH CHECK (
    EXISTS (SELECT 1 FROM tenancies WHERE id = section8_grounds.tenancy_id AND landlord_id = auth.uid()) OR
    public.is_agent_for_tenancy(section8_grounds.tenancy_id) OR
    public.is_admin()
  );


-- ── pet_requests: scope agent clause ─────────────────────────────────────────

DROP POLICY IF EXISTS "pet_requests_select"          ON pet_requests;
DROP POLICY IF EXISTS "pet_requests_landlord_update" ON pet_requests;

CREATE POLICY "pet_requests_select" ON pet_requests FOR SELECT
  USING (
    auth.uid() = tenant_id OR
    EXISTS (SELECT 1 FROM tenancies WHERE id = pet_requests.tenancy_id AND landlord_id = auth.uid()) OR
    public.is_agent_for_tenancy(pet_requests.tenancy_id) OR
    public.is_admin()
  );

CREATE POLICY "pet_requests_landlord_update" ON pet_requests FOR UPDATE
  USING (
    EXISTS (SELECT 1 FROM tenancies WHERE id = pet_requests.tenancy_id AND landlord_id = auth.uid()) OR
    public.is_agent_for_tenancy(pet_requests.tenancy_id) OR
    public.is_admin()
  );


-- ── incident_comments: scope agent clause ────────────────────────────────────

DROP POLICY IF EXISTS "comments_select" ON incident_comments;
DROP POLICY IF EXISTS "comments_insert" ON incident_comments;

CREATE POLICY "comments_select" ON incident_comments FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM incidents i WHERE i.id = incident_id AND (
        auth.uid() = i.tenant_id     OR
        auth.uid() = i.contractor_id OR
        EXISTS (SELECT 1 FROM tenancies t WHERE t.id = i.tenancy_id AND t.landlord_id = auth.uid()) OR
        public.is_agent_for_tenancy(i.tenancy_id)
      )
    ) OR public.is_admin()
  );

CREATE POLICY "comments_insert" ON incident_comments FOR INSERT
  WITH CHECK (
    auth.uid() = author_id AND (
      EXISTS (
        SELECT 1 FROM incidents i WHERE i.id = incident_id AND (
          auth.uid() = i.tenant_id     OR
          auth.uid() = i.contractor_id OR
          EXISTS (SELECT 1 FROM tenancies t WHERE t.id = i.tenancy_id AND t.landlord_id = auth.uid()) OR
          public.is_agent_for_tenancy(i.tenancy_id)
        )
      ) OR public.is_admin()
    )
  );


-- ── 4. applications: replace WITH CHECK (true) ───────────────────────────────

DROP POLICY IF EXISTS "applications_all" ON applications;

CREATE POLICY "applications_select" ON applications FOR SELECT
  USING (
    auth.uid() = applicant_id OR
    auth.uid() = landlord_id OR
    public.is_agent_for(landlord_id) OR
    public.is_admin()
  );

-- Applicants may only create applications as themselves.
CREATE POLICY "applications_insert" ON applications FOR INSERT
  WITH CHECK (auth.uid() = applicant_id);

-- Applicants can edit or withdraw their own application, but cannot move it
-- to approved/rejected (that is the landlord's decision).
CREATE POLICY "applications_applicant_update" ON applications FOR UPDATE
  USING (auth.uid() = applicant_id)
  WITH CHECK (auth.uid() = applicant_id AND status IN ('pending', 'withdrawn'));

CREATE POLICY "applications_landlord_update" ON applications FOR UPDATE
  USING (
    auth.uid() = landlord_id OR
    public.is_agent_for(landlord_id) OR
    public.is_admin()
  )
  WITH CHECK (
    auth.uid() = landlord_id OR
    public.is_agent_for(landlord_id) OR
    public.is_admin()
  );

CREATE POLICY "applications_applicant_delete" ON applications FOR DELETE
  USING (auth.uid() = applicant_id OR auth.uid() = landlord_id OR public.is_admin());


-- ── 5. properties: replace SELECT USING (true) ───────────────────────────────

DROP POLICY IF EXISTS "properties_select" ON properties;

CREATE POLICY "properties_select" ON properties FOR SELECT
  USING (
    -- Own portfolio
    auth.uid() = landlord_id
    -- Tenant (or invited tenant) of a tenancy on this property
    OR EXISTS (
      SELECT 1 FROM tenancies t
      WHERE t.property_id = properties.id
        AND (t.tenant_id = auth.uid()
             OR (t.invited_email = auth.email() AND t.status = 'pending'))
    )
    -- Actively linked agent
    OR public.is_agent_for(landlord_id)
    -- Contractor with a job (assigned or open) on a tenancy of this property
    OR EXISTS (
      SELECT 1 FROM tenancies t
      WHERE t.property_id = properties.id
        AND public.contractor_can_see_tenancy(t.id)
    )
    -- Anyone (incl. anon share links) for properties with an active listing
    OR EXISTS (
      SELECT 1 FROM property_listings pl
      WHERE pl.property_id = properties.id AND pl.is_active = true
    )
    OR public.is_admin()
  );


-- ── 6. Invited-tenant accept may only touch the accept columns ───────────────

CREATE OR REPLACE FUNCTION public.restrict_invited_tenant_accept()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF auth.uid() IS NULL THEN RETURN NEW; END IF;          -- service role
  IF auth.uid() = OLD.landlord_id THEN RETURN NEW; END IF; -- landlord edits freely
  IF public.is_admin() THEN RETURN NEW; END IF;
  IF public.is_agent_for(OLD.landlord_id) THEN RETURN NEW; END IF; -- linked agent

  -- Anyone else (i.e. the invited tenant accepting via the
  -- tenancies_invited_accept policy) may only set tenant_id / invited_email /
  -- status — not rewrite rent, deposit or dates in the same statement.
  IF (to_jsonb(NEW) - 'tenant_id' - 'invited_email' - 'status')
     IS DISTINCT FROM
     (to_jsonb(OLD) - 'tenant_id' - 'invited_email' - 'status') THEN
    RAISE EXCEPTION 'Only the invitation fields can be changed when accepting a tenancy';
  END IF;
  RETURN NEW;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.restrict_invited_tenant_accept() FROM public;

DROP TRIGGER IF EXISTS trg_restrict_invited_tenant_accept ON tenancies;
CREATE TRIGGER trg_restrict_invited_tenant_accept
  BEFORE UPDATE ON tenancies
  FOR EACH ROW EXECUTE FUNCTION public.restrict_invited_tenant_accept();
