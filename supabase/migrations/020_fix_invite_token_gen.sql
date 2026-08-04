-- ============================================================
-- Abode — Fix contractor invite token generation
-- Migration 020
--
-- gen_random_bytes() comes from pgcrypto, which Supabase installs into the
-- `extensions` schema. Migration 017 pinned these functions to
-- SET search_path = public, so the unqualified call resolved to nothing and
-- every invite raised:
--
--   ERROR: function gen_random_bytes(integer) does not exist
--
-- That silently broke the admin invite path too (contractor_invites had zero
-- rows in production). Qualify the call. gen_random_uuid() needs no change —
-- it is a Postgres built-in from 13 onwards, not pgcrypto.
-- ============================================================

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

  v_token := translate(encode(extensions.gen_random_bytes(24), 'base64'), '+/=', '-_');
  INSERT INTO contractor_invites (email, invited_by, token)
  VALUES (v_email, p_inviter, v_token);

  RETURN v_token;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.mint_contractor_invite(text, uuid)
  FROM public, anon, authenticated;
