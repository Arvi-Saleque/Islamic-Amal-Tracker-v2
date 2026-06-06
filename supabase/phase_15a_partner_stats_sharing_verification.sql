-- phase_15a_partner_stats_sharing_verification.sql
--
-- Verifies Phase 15A Partner/Friend Stats Sharing.
--
-- SQL Editor safe version:
-- Supabase SQL Editor may run as a privileged DB role, so this file does NOT
-- test direct INSERT/UPDATE by executing those writes directly.
-- Instead, it verifies authenticated role table privileges are revoked.
--
-- Expected:
-- - Required tables/functions exist.
-- - authenticated direct write privileges are blocked.
-- - Sensitive payload detection works.
-- - Request/accept flow works through RPC.
-- - Snapshot upload works through RPC.
-- - Sensitive RPC payload is rejected.
-- - Direct partner snapshot SELECT through table RLS is blocked.
-- - Accepted partner can fetch snapshot through RPC.
-- - Unconnected user cannot fetch partner snapshot.
--
-- Safe to run: it rolls back temporary test data.

BEGIN;

DO $$
DECLARE
  user_a_id uuid := gen_random_uuid();
  user_b_id uuid := gen_random_uuid();
  user_c_id uuid := gen_random_uuid();

  user_a_email text := 'phase15a_a_' || replace(gen_random_uuid()::text, '-', '') || '@example.test';
  user_b_email text := 'phase15a_b_' || replace(gen_random_uuid()::text, '-', '') || '@example.test';
  user_c_email text := 'phase15a_c_' || replace(gen_random_uuid()::text, '-', '') || '@example.test';

  connection_id uuid;
  fetched_payload jsonb;

  sensitive_rpc_blocked boolean := false;
  unconnected_fetch_blocked boolean := false;

  direct_count int;
  constraint_count int;
BEGIN
  RAISE NOTICE 'Phase 15A verification started';

  -- ============================================================
  -- 1. Required schema checks
  -- ============================================================

  IF to_regclass('public.partner_connections') IS NULL THEN
    RAISE EXCEPTION 'Missing table: public.partner_connections';
  END IF;

  IF to_regclass('public.partner_stats_snapshots') IS NULL THEN
    RAISE EXCEPTION 'Missing table: public.partner_stats_snapshots';
  END IF;

  IF to_regprocedure('public.partner_stats_payload_contains_sensitive_key(jsonb)') IS NULL THEN
    RAISE EXCEPTION 'Missing function: partner_stats_payload_contains_sensitive_key(jsonb)';
  END IF;

  IF to_regprocedure('public.search_user_for_partner(text)') IS NULL THEN
    RAISE EXCEPTION 'Missing function: search_user_for_partner(text)';
  END IF;

  IF to_regprocedure('public.send_partner_request(text)') IS NULL THEN
    RAISE EXCEPTION 'Missing function: send_partner_request(text)';
  END IF;

  IF to_regprocedure('public.respond_partner_request(uuid, boolean)') IS NULL THEN
    RAISE EXCEPTION 'Missing function: respond_partner_request(uuid, boolean)';
  END IF;

  IF to_regprocedure('public.remove_partner_connection(uuid)') IS NULL THEN
    RAISE EXCEPTION 'Missing function: remove_partner_connection(uuid)';
  END IF;

  IF to_regprocedure('public.get_partner_status()') IS NULL THEN
    RAISE EXCEPTION 'Missing function: get_partner_status()';
  END IF;

  IF to_regprocedure('public.upsert_my_partner_stats_snapshot(text, date, jsonb)') IS NULL THEN
    RAISE EXCEPTION 'Missing function: upsert_my_partner_stats_snapshot(text, date, jsonb)';
  END IF;

  IF to_regprocedure('public.get_partner_stats_snapshot(text, date)') IS NULL THEN
    RAISE EXCEPTION 'Missing function: get_partner_stats_snapshot(text, date)';
  END IF;

  SELECT count(*)
  INTO constraint_count
  FROM pg_constraint
  WHERE conrelid = 'public.partner_stats_snapshots'::regclass
    AND conname = 'partner_stats_snapshots_no_sensitive_payload_check';

  IF constraint_count <> 1 THEN
    RAISE EXCEPTION 'Missing CHECK constraint: partner_stats_snapshots_no_sensitive_payload_check';
  END IF;

  RAISE NOTICE 'Schema checks passed';

  -- ============================================================
  -- 2. Privilege hardening checks
  -- ============================================================

  IF has_table_privilege('authenticated', 'public.partner_stats_snapshots', 'INSERT') THEN
    RAISE EXCEPTION 'authenticated still has INSERT on partner_stats_snapshots';
  END IF;

  IF has_table_privilege('authenticated', 'public.partner_stats_snapshots', 'UPDATE') THEN
    RAISE EXCEPTION 'authenticated still has UPDATE on partner_stats_snapshots';
  END IF;

  IF has_table_privilege('authenticated', 'public.partner_stats_snapshots', 'DELETE') THEN
    RAISE EXCEPTION 'authenticated still has DELETE on partner_stats_snapshots';
  END IF;

  IF has_table_privilege('authenticated', 'public.partner_connections', 'INSERT') THEN
    RAISE EXCEPTION 'authenticated still has INSERT on partner_connections';
  END IF;

  IF has_table_privilege('authenticated', 'public.partner_connections', 'UPDATE') THEN
    RAISE EXCEPTION 'authenticated still has UPDATE on partner_connections';
  END IF;

  IF has_table_privilege('authenticated', 'public.partner_connections', 'DELETE') THEN
    RAISE EXCEPTION 'authenticated still has DELETE on partner_connections';
  END IF;

  RAISE NOTICE 'Privilege hardening checks passed';

  -- ============================================================
  -- 3. Sensitive key detector checks
  -- ============================================================

  IF public.partner_stats_payload_contains_sensitive_key(
    '{"overall_score": 90, "prayer": {"score": 95}}'::jsonb
  ) THEN
    RAISE EXCEPTION 'Safe payload incorrectly detected as sensitive';
  END IF;

  IF NOT public.partner_stats_payload_contains_sensitive_key(
    '{"overall_score": 90, "reflection": "private text"}'::jsonb
  ) THEN
    RAISE EXCEPTION 'reflection key was not detected as sensitive';
  END IF;

  IF NOT public.partner_stats_payload_contains_sensitive_key(
    '{"nested": {"gunah": "private text"}}'::jsonb
  ) THEN
    RAISE EXCEPTION 'nested gunah key was not detected as sensitive';
  END IF;

  IF NOT public.partner_stats_payload_contains_sensitive_key(
    '{"items": [{"private_notes": "secret"}]}'::jsonb
  ) THEN
    RAISE EXCEPTION 'array private_notes key was not detected as sensitive';
  END IF;

  RAISE NOTICE 'Sensitive key detector checks passed';

  -- ============================================================
  -- 4. Create temporary users
  -- ============================================================

  INSERT INTO auth.users (
    id,
    instance_id,
    aud,
    role,
    email,
    encrypted_password,
    email_confirmed_at,
    created_at,
    updated_at
  )
  VALUES
    (
      user_a_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated',
      'authenticated',
      user_a_email,
      crypt('password', gen_salt('bf')),
      now(),
      now(),
      now()
    ),
    (
      user_b_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated',
      'authenticated',
      user_b_email,
      crypt('password', gen_salt('bf')),
      now(),
      now(),
      now()
    ),
    (
      user_c_id,
      '00000000-0000-0000-0000-000000000000',
      'authenticated',
      'authenticated',
      user_c_email,
      crypt('password', gen_salt('bf')),
      now(),
      now(),
      now()
    );

  INSERT INTO public.user_profiles (
    id,
    display_name,
    locale,
    created_at,
    updated_at
  )
  VALUES
    (user_a_id, 'Phase15A User A', 'en', now(), now()),
    (user_b_id, 'Phase15A User B', 'en', now(), now()),
    (user_c_id, 'Phase15A User C', 'en', now(), now())
  ON CONFLICT (id) DO UPDATE SET
    display_name = EXCLUDED.display_name,
    updated_at = now();

  RAISE NOTICE 'Temporary users created';

  -- ============================================================
  -- 5. User A searches User B
  -- ============================================================

  PERFORM set_config('request.jwt.claim.sub', user_a_id::text, true);
  PERFORM set_config('request.jwt.claim.role', 'authenticated', true);

  IF NOT EXISTS (
    SELECT 1
    FROM public.search_user_for_partner(user_b_email)
  ) THEN
    RAISE EXCEPTION 'User A could not search User B by email';
  END IF;

  RAISE NOTICE 'User search passed';

  -- ============================================================
  -- 6. User A sends request
  -- ============================================================

  SELECT sr.connection_id
  INTO connection_id
  FROM public.send_partner_request(user_b_email) sr;

  IF connection_id IS NULL THEN
    RAISE EXCEPTION 'send_partner_request failed';
  END IF;

  RAISE NOTICE 'Request created: %', connection_id;

  -- ============================================================
  -- 7. User B accepts request
  -- ============================================================

  PERFORM set_config('request.jwt.claim.sub', user_b_id::text, true);
  PERFORM set_config('request.jwt.claim.role', 'authenticated', true);

  PERFORM public.respond_partner_request(connection_id, true);

  IF NOT EXISTS (
    SELECT 1
    FROM public.partner_connections
    WHERE id = connection_id
      AND status = 'accepted'
      AND accepted_at IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'Request was not accepted';
  END IF;

  RAISE NOTICE 'Request accepted';

  -- ============================================================
  -- 8. User B uploads safe snapshot through RPC
  -- ============================================================

  PERFORM public.upsert_my_partner_stats_snapshot(
    'today',
    current_date,
    jsonb_build_object(
      'schema_version', 1,
      'owner_name', 'Phase15A User B',
      'overall_score', 88,
      'prayer', jsonb_build_object('score', 90),
      'dhikr', jsonb_build_object('count', 300),
      'reading', jsonb_build_object('sessions', 2),
      'amal', jsonb_build_object('score', 80)
    )
  );

  IF NOT EXISTS (
    SELECT 1
    FROM public.partner_stats_snapshots
    WHERE user_id = user_b_id
      AND period = 'today'
      AND summary_date = current_date
  ) THEN
    RAISE EXCEPTION 'Safe snapshot was not saved through RPC';
  END IF;

  RAISE NOTICE 'Safe snapshot RPC upload passed';

  -- ============================================================
  -- 9. Sensitive payload through RPC must be rejected
  -- ============================================================

  BEGIN
    PERFORM public.upsert_my_partner_stats_snapshot(
      'today',
      current_date,
      jsonb_build_object(
        'overall_score', 50,
        'reflection', 'private reflection should not be shared'
      )
    );
  EXCEPTION
    WHEN others THEN
      IF SQLERRM ILIKE '%sensitive%' THEN
        sensitive_rpc_blocked := true;
      ELSE
        RAISE EXCEPTION 'Sensitive RPC rejection failed with unexpected error: %', SQLERRM;
      END IF;
  END;

  IF NOT sensitive_rpc_blocked THEN
    RAISE EXCEPTION 'Sensitive payload through RPC was not blocked';
  END IF;

  RAISE NOTICE 'Sensitive RPC rejection passed';

  -- ============================================================
  -- 10. Direct table writes are blocked by authenticated privileges
  -- ============================================================

  IF has_table_privilege('authenticated', 'public.partner_stats_snapshots', 'INSERT') THEN
    RAISE EXCEPTION 'authenticated role still has INSERT on partner_stats_snapshots';
  END IF;

  IF has_table_privilege('authenticated', 'public.partner_stats_snapshots', 'UPDATE') THEN
    RAISE EXCEPTION 'authenticated role still has UPDATE on partner_stats_snapshots';
  END IF;

  IF has_table_privilege('authenticated', 'public.partner_stats_snapshots', 'DELETE') THEN
    RAISE EXCEPTION 'authenticated role still has DELETE on partner_stats_snapshots';
  END IF;

  IF has_table_privilege('authenticated', 'public.partner_connections', 'INSERT') THEN
    RAISE EXCEPTION 'authenticated role still has INSERT on partner_connections';
  END IF;

  IF has_table_privilege('authenticated', 'public.partner_connections', 'UPDATE') THEN
    RAISE EXCEPTION 'authenticated role still has UPDATE on partner_connections';
  END IF;

  IF has_table_privilege('authenticated', 'public.partner_connections', 'DELETE') THEN
    RAISE EXCEPTION 'authenticated role still has DELETE on partner_connections';
  END IF;

  RAISE NOTICE 'Direct table write privileges blocked';

-- ============================================================
-- 11. Direct partner snapshot table access policy check
-- ============================================================
--
-- SQL Editor runs as a privileged role and may bypass normal app RLS.
-- So we verify that authenticated users only have SELECT privilege and
-- that the only SELECT policy on partner_stats_snapshots is own-user scoped.

IF NOT has_table_privilege('authenticated', 'public.partner_stats_snapshots', 'SELECT') THEN
  RAISE EXCEPTION 'authenticated role does not have SELECT on partner_stats_snapshots';
END IF;

IF EXISTS (
  SELECT 1
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'partner_stats_snapshots'
    AND cmd = 'SELECT'
    AND qual NOT ILIKE '%user_id%'
) THEN
  RAISE EXCEPTION 'Unsafe SELECT policy exists on partner_stats_snapshots';
END IF;

IF NOT EXISTS (
  SELECT 1
  FROM pg_policies
  WHERE schemaname = 'public'
    AND tablename = 'partner_stats_snapshots'
    AND cmd = 'SELECT'
    AND qual ILIKE '%user_id%'
    AND qual ILIKE '%auth.uid%'
) THEN
  RAISE EXCEPTION 'Missing own-user SELECT policy on partner_stats_snapshots';
END IF;

RAISE NOTICE 'Partner snapshot direct table access policy check passed';

  -- ============================================================
  -- 12. Accepted partner can fetch snapshot through RPC
  -- ============================================================

-- ============================================================
-- 12. Accepted partner can fetch snapshot through RPC
-- ============================================================

-- Switch back to User A.
-- User A should fetch User B's snapshot.
PERFORM set_config('request.jwt.claim.sub', user_a_id::text, true);
PERFORM set_config('request.jwt.claim.role', 'authenticated', true);

SELECT gps.payload_json
INTO fetched_payload
FROM public.get_partner_stats_snapshot('today', current_date) gps;

  IF fetched_payload IS NULL THEN
    RAISE EXCEPTION 'Accepted partner could not fetch snapshot through RPC';
  END IF;

  IF (fetched_payload ->> 'overall_score')::int <> 88 THEN
    RAISE EXCEPTION 'Fetched partner snapshot payload mismatch: %', fetched_payload;
  END IF;

  RAISE NOTICE 'Accepted partner RPC fetch passed';

  -- ============================================================
  -- 13. Unconnected User C cannot fetch snapshot
  -- ============================================================

  PERFORM set_config('request.jwt.claim.sub', user_c_id::text, true);
  PERFORM set_config('request.jwt.claim.role', 'authenticated', true);

  BEGIN
    PERFORM public.get_partner_stats_snapshot('today', current_date);
  EXCEPTION
    WHEN others THEN
      IF SQLERRM ILIKE '%partner%'
        OR SQLERRM ILIKE '%connection%'
        OR SQLERRM ILIKE '%accepted%' THEN
        unconnected_fetch_blocked := true;
      ELSE
        RAISE EXCEPTION 'Unconnected fetch failed with unexpected error: %', SQLERRM;
      END IF;
  END;

  IF NOT unconnected_fetch_blocked THEN
    RAISE EXCEPTION 'Unconnected User C could fetch partner snapshot';
  END IF;

  RAISE NOTICE 'Unconnected user RPC fetch blocked';

  RAISE NOTICE 'FULL_PHASE_15A_FLOW_VERIFICATION_PASSED';

  -- Rollback marker.
  RAISE EXCEPTION 'ROLLBACK_SUCCESS';

EXCEPTION
  WHEN others THEN
    IF SQLERRM = 'ROLLBACK_SUCCESS' THEN
      RAISE NOTICE 'Phase 15A verification passed. Rolling back temporary test data.';
    ELSE
      RAISE;
    END IF;
END;
$$;

ROLLBACK;