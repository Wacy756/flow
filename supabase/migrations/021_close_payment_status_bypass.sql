-- ============================================================
-- Abode — Close the landlord payment_status bypass
-- Migration 021
--
-- prevent_contractor_payout_manipulation() blocks contractors and tenants from
-- writing payout_status / landlord_approved / payment_status directly, but
-- never checked role = 'landlord'. Landlords have general UPDATE access to
-- their own incidents (incidents_update RLS), so a landlord — via devtools, a
-- bug elsewhere in the client, or any future code path that touches
-- `incidents` — could set payment_status='payout_sent' directly, with no
-- settlement_method, reference, settled_at or settled_by. The contractor UI
-- would show "Paid" with nothing behind it: exactly what Phase 2 exists to
-- prevent.
--
-- Fix: payment_status may ONLY be set by mark_payout_settled() (migration
-- 019). That function is SECURITY DEFINER and raises a session-local flag for
-- the duration of its one UPDATE, exactly like the pattern used for
-- auto_link_contractor_invite() in migration 018. The flag cannot be set from
-- a client — it requires calling set_config(), and no client-reachable RPC
-- does that. payout_status keeps its existing behaviour (landlord/agent/admin
-- may set it directly — that write means "I approve this", which is a
-- legitimate landlord action) and is now also renamed to reflect that it is
-- no longer contractor-specific.
-- ============================================================

CREATE OR REPLACE FUNCTION public.prevent_payout_manipulation()
RETURNS trigger LANGUAGE plpgsql SET search_path TO '' AS $function$
BEGIN
  IF auth.uid() IS NULL THEN RETURN NEW; END IF;
  IF EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND is_admin = true) THEN
    RETURN NEW;
  END IF;

  -- Set only by mark_payout_settled(), for the duration of its one UPDATE.
  IF coalesce(current_setting('abode.settling_payout', true), '') = 'on' THEN
    RETURN NEW;
  END IF;

  -- payment_status: nobody may set this directly, landlord included. It means
  -- "the landlord confirmed they actually paid" and must carry a method, a
  -- reference and a date — which only mark_payout_settled() records.
  IF NEW.payment_status IS DISTINCT FROM OLD.payment_status THEN
    RAISE EXCEPTION 'payment_status can only be set via mark_payout_settled()';
  END IF;

  -- payout_status / landlord_approved: landlords and agents approving a job
  -- is a legitimate direct write; contractors and tenants are not parties to
  -- that decision.
  IF EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('contractor', 'tenant')) THEN
    IF NEW.payout_status     IS DISTINCT FROM OLD.payout_status OR
       NEW.landlord_approved IS DISTINCT FROM OLD.landlord_approved
    THEN
      RAISE EXCEPTION '% are not permitted to modify payout or approval fields',
        (SELECT role FROM public.profiles WHERE id = auth.uid());
    END IF;
  END IF;

  RETURN NEW;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.prevent_payout_manipulation() FROM public;

DROP TRIGGER IF EXISTS trg_prevent_contractor_payout_manipulation ON public.incidents;
DROP TRIGGER IF EXISTS trg_prevent_payout_manipulation ON public.incidents;
CREATE TRIGGER trg_prevent_payout_manipulation
  BEFORE UPDATE ON public.incidents
  FOR EACH ROW EXECUTE FUNCTION public.prevent_payout_manipulation();

-- Superseded by prevent_payout_manipulation(); drop once the trigger above no
-- longer references it.
DROP FUNCTION IF EXISTS public.prevent_contractor_payout_manipulation();


-- mark_payout_settled() now raises the escape flag around its one UPDATE.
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

  PERFORM set_config('abode.settling_payout', 'on', true);

  UPDATE incidents
  SET payment_status       = 'payout_sent',
      payment_confirmed_at = p_settled_at
  WHERE id = p_job_id;

  PERFORM set_config('abode.settling_payout', 'off', true);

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
