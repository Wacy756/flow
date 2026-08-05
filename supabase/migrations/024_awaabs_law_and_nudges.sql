-- ============================================================
-- Abode — Awaab's Law auto-escalation and landlord nudges (Phase 4)
-- Migration 024
--
-- IMPORTANT: the task brief that requested this stated
-- "incidents.awaabs_escalated exists and NOTHING sets it" — verified false.
-- The column does not exist at all; Incident.awaabsEscalated in Dart has
-- been reading its `?? false` fallback this whole time, silently. This
-- migration adds it, since the entire escalation feature has nothing to
-- flip without it.
--
-- Deadline logic mirrors Incident.nextDeadline / isDeadlineBreached in
-- incident.dart exactly, rather than inventing new rules server-side:
--   - Only active (status <> 'completed') Awaab's Law incidents.
--   - The next applicable deadline is the EARLIEST of: emergency_deadline
--     (only if is_emergency), investigation_deadline, repair_start_deadline
--     — a LEAST(), not a fixed priority order, matching the Dart getter's
--     "sort ascending, take first".
--   - Escalate once that deadline is in the past and awaabs_escalated is
--     still false (idempotent — never re-notifies for the same breach).
--
-- Landlord nudges: jobs stuck waiting on a landlord action — 'reported' (not
-- yet approved) or 'work_submitted' (work done, payment approval blocked) —
-- past a threshold. Deduped by checking for a recent notification of the
-- same type for the same job, rather than adding another tracking column.
-- ============================================================

ALTER TABLE public.incidents
  ADD COLUMN IF NOT EXISTS awaabs_escalated boolean NOT NULL DEFAULT false;

COMMENT ON COLUMN public.incidents.awaabs_escalated IS
  'Set once by escalate_overdue_incidents() when an Awaab''s Law deadline is '
  'missed. Mirrors Incident.isDeadlineBreached in the client — do not set '
  'this from anywhere else, or the two will disagree about what "breached" '
  'means.';


-- ── Awaab's Law escalation ───────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.escalate_overdue_incidents()
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  r RECORD;
  v_deadline timestamptz;
  v_label text;
BEGIN
  FOR r IN
    SELECT i.id, i.title, i.is_emergency, i.emergency_deadline,
           i.investigation_deadline, i.repair_start_deadline, t.landlord_id
    FROM incidents i
    JOIN tenancies t ON t.id = i.tenancy_id
    WHERE i.status <> 'completed'
      AND i.is_awaabs_law = true
      AND i.awaabs_escalated = false
  LOOP
    v_deadline := LEAST(
      CASE WHEN r.is_emergency THEN r.emergency_deadline END,
      r.investigation_deadline,
      r.repair_start_deadline
    );

    CONTINUE WHEN v_deadline IS NULL OR v_deadline >= now();

    v_label := CASE
      WHEN r.is_emergency AND r.emergency_deadline = v_deadline THEN 'Emergency response due'
      WHEN r.investigation_deadline = v_deadline THEN 'Investigation due'
      ELSE 'Repair work due to start'
    END;

    UPDATE incidents SET awaabs_escalated = true WHERE id = r.id;

    INSERT INTO notifications (user_id, type, title, body, data)
    VALUES (
      r.landlord_id, 'awaabs_law_escalated', 'Awaab''s Law deadline missed',
      '"' || r.title || '" has missed its Awaab''s Law deadline (' || v_label ||
        ') and has been escalated.',
      jsonb_build_object('incident_id', r.id)
    );

    INSERT INTO notifications (user_id, type, title, body, data)
    SELECT al.agency_id, 'awaabs_law_escalated', 'Awaab''s Law deadline missed',
      '"' || r.title || '" has missed its Awaab''s Law deadline (' || v_label ||
        ') and has been escalated.',
      jsonb_build_object('incident_id', r.id)
    FROM agency_landlords al
    WHERE al.landlord_id = r.landlord_id AND al.status = 'active';
  END LOOP;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.escalate_overdue_incidents() FROM public, anon, authenticated;


-- ── Landlord nudges ───────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.nudge_unapproved_incidents()
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  r RECORD;
  v_title text;
  v_body text;
BEGIN
  FOR r IN
    SELECT i.id, i.title, i.status, i.created_at, i.contractor_submitted_at,
           t.landlord_id
    FROM incidents i
    JOIN tenancies t ON t.id = i.tenancy_id
    WHERE (i.status = 'reported' AND i.created_at < now() - interval '3 days')
       OR (i.status = 'work_submitted' AND i.contractor_submitted_at < now() - interval '2 days')
  LOOP
    -- Dedup: skip if already nudged for this job in the last 3 days.
    CONTINUE WHEN EXISTS (
      SELECT 1 FROM notifications
      WHERE type = 'unapproved_nudge'
        AND (data->>'incident_id')::uuid = r.id
        AND created_at > now() - interval '3 days'
    );

    IF r.status = 'reported' THEN
      v_title := 'A repair is still waiting for your approval';
      v_body  := '"' || r.title || '" was reported ' ||
        extract(day FROM now() - r.created_at)::int || ' days ago and hasn''t been approved yet.';
    ELSE
      v_title := 'Work is waiting for your review';
      v_body  := '"' || r.title || '" was marked done ' ||
        extract(day FROM now() - r.contractor_submitted_at)::int ||
        ' days ago — review it to approve payment.';
    END IF;

    INSERT INTO notifications (user_id, type, title, body, data)
    VALUES (r.landlord_id, 'unapproved_nudge', v_title, v_body,
            jsonb_build_object('incident_id', r.id));

    INSERT INTO notifications (user_id, type, title, body, data)
    SELECT al.agency_id, 'unapproved_nudge', v_title, v_body,
           jsonb_build_object('incident_id', r.id)
    FROM agency_landlords al
    WHERE al.landlord_id = r.landlord_id AND al.status = 'active';
  END LOOP;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.nudge_unapproved_incidents() FROM public, anon, authenticated;


-- ── Schedule ──────────────────────────────────────────────────────────────
-- Following the existing pattern (gocardless-daily-collect, rent-schedule-
-- topup): a direct `select public.<fn>()`, no edge function needed since
-- these only touch the database and notifications table.

SELECT cron.schedule(
  'awaabs-law-escalate', '*/15 * * * *', 'select public.escalate_overdue_incidents()'
);

SELECT cron.schedule(
  'landlord-unapproved-nudge', '30 8 * * *', 'select public.nudge_unapproved_incidents()'
);
