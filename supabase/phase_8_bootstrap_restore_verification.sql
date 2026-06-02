-- Backend Phase 8 bootstrap restore verification notes.
--
-- Run after applying migrations through Supabase SQL Editor or psql.
-- The RPC reads auth.uid() from the request context, so the behavioral checks
-- below are intended for authenticated API/RPC calls from two test accounts
-- rather than direct SQL Editor execution as postgres.

-- 1. Function exists and is granted only to authenticated clients.
select
  p.proname,
  pg_get_function_result(p.oid) as result_type,
  obj_description(p.oid, 'pg_proc') as comment
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname = 'sync_bootstrap_restore_v1';

-- 2. RLS remains enabled on all Phase 8 tables and user_devices.
select
  relname,
  relrowsecurity
from pg_class
where relnamespace = 'public'::regnamespace
  and relname in (
    'app_settings',
    'tracker_categories',
    'tracker_items',
    'user_devices'
  )
order by relname;

-- 3. Unauthenticated request rejected.
-- Call public.sync_bootstrap_restore_v1 through PostgREST without an auth token.
-- Expected: RPC error "Authentication is required for sync_bootstrap_restore_v1."

-- 4. Unsupported schemaVersion rejected with structured detail.
-- Authenticated RPC body:
-- {"deviceId":"00000000-0000-4000-8000-000000000001","schemaVersion":2}
-- Expected: RPC error message "unsupported_bootstrap_schema_version" and detail
-- containing {"reason":"unsupported_schema_version","supportedSchemaVersion":1}.

-- 5. Empty account returns empty arrays and a valid cursor.
-- Authenticated RPC body:
-- {"deviceId":"00000000-0000-4000-8000-000000000001","schemaVersion":1}
-- Expected shape:
-- {
--   "serverCursor": "0",
--   "tables": {
--     "app_settings": [],
--     "tracker_categories": [],
--     "tracker_items": []
--   }
-- }

-- 6. User isolation check.
-- Seed rows for user A and user B, then call the RPC as each user.
-- Expected: user A receives only rows where user_id = user A auth.uid();
-- user B receives only rows where user_id = user B auth.uid().

-- 7. Soft-delete check.
-- Soft-delete one supported row by setting deleted_at.
-- Expected: the row is still present in its table array with deleted_at set.

-- 8. Device registration check.
-- After any authenticated restore call, the caller's deviceId should be present
-- or touched in user_devices for that same auth.uid().
select
  id,
  user_id,
  platform,
  last_seen_at
from public.user_devices
order by last_seen_at desc nulls last
limit 10;
