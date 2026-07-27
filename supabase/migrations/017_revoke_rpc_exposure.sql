-- ============================================================
-- Abode — Close direct RPC exposure of internal functions
-- Migration 017
--
-- Earlier migrations used `REVOKE EXECUTE ... FROM public`, which does not
-- remove the grants Supabase issues to the `anon` and `authenticated` roles.
-- Every SECURITY DEFINER function therefore stayed callable over PostgREST at
-- /rest/v1/rpc/<name>, bypassing RLS.
--
-- Two classes are closed here:
--   1. Trigger functions — attached to triggers, never meant to be called
--      directly. Triggers execute as the table owner, so revoking role EXECUTE
--      does not affect them.
--   2. Rent schedule generators — intended for pg_cron / edge functions
--      (service_role) and for the on_tenancy_activated trigger, which is
--      SECURITY DEFINER and so calls them regardless of caller grants.
--      Previously ANY unauthenticated caller could invoke them.
--
-- Deliberately left callable:
--   * get_check_in_property / use_check_in_token / save_check_in_report — the
--     anonymous /inspect/:token check-in flow depends on these.
--   * is_admin / is_agent_for / is_agent_for_tenancy / contractor_can_see_tenancy
--     — evaluated inside RLS policies, so `authenticated` needs EXECUTE.
--   * append_declined_by / delete_my_account / list_contractor_invites /
--     gc_connected — called by the app as a signed-in user.
-- ============================================================

-- ── 1. Trigger-only functions: no direct callers at all ─────────────────────

REVOKE EXECUTE ON FUNCTION public.auto_link_contractor_invite()
  FROM anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.enforce_agency_landlord_transitions()
  FROM anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.on_tenancy_activated()
  FROM anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.prevent_privileged_profile_update()
  FROM anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.restrict_invited_tenant_accept()
  FROM anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.restrict_tenant_rent_payment_update()
  FROM anon, authenticated;

-- ── 2. Rent generators: service_role and the SECURITY DEFINER trigger only ───

REVOKE EXECUTE ON FUNCTION public.generate_rent_payments(uuid, int)
  FROM anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.generate_all_rent_payments()
  FROM anon, authenticated;

GRANT EXECUTE ON FUNCTION public.generate_rent_payments(uuid, int) TO service_role;
GRANT EXECUTE ON FUNCTION public.generate_all_rent_payments()      TO service_role;

-- ── 3. Signed-in-only helpers: drop the anonymous grant ─────────────────────

REVOKE EXECUTE ON FUNCTION public.create_contractor_invite(text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.list_contractor_invites()      FROM anon;
REVOKE EXECUTE ON FUNCTION public.append_declined_by(uuid, uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.delete_my_account()            FROM anon;
REVOKE EXECUTE ON FUNCTION public.gc_connected()                 FROM anon;
