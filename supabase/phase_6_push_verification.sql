-- Backend Phase 6 push RPC verification checks.
-- Run these in Supabase SQL Editor or psql after applying migrations.
-- They are read-only and do not require privileged backend keys in the app.

--------------------------------------------------------------------------------
-- 1. Function exists and uses the expected single-jsonb RPC signature.
--------------------------------------------------------------------------------
select
  n.nspname as schema_name,
  p.proname as function_name,
  pg_get_function_identity_arguments(p.oid) as identity_arguments,
  pg_get_function_result(p.oid) as result_type,
  p.prosecdef as is_security_definer
from pg_proc p
join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname = 'sync_push_v1';

--------------------------------------------------------------------------------
-- 2. Phase 6 tables and sync_operation_log have RLS enabled.
--------------------------------------------------------------------------------
select
  c.relname as table_name,
  c.relrowsecurity as rls_enabled,
  c.relforcerowsecurity as rls_forced
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public'
  and c.relname in (
    'app_settings',
    'tracker_categories',
    'tracker_items',
    'sync_operation_log'
  )
order by c.relname;

--------------------------------------------------------------------------------
-- 3. Ownership policies exist for Phase 6 user tables.
--------------------------------------------------------------------------------
select
  schemaname,
  tablename,
  policyname,
  cmd,
  qual,
  with_check
from pg_policies
where schemaname = 'public'
  and tablename in (
    'app_settings',
    'tracker_categories',
    'tracker_items',
    'sync_operation_log'
  )
order by tablename, policyname;

--------------------------------------------------------------------------------
-- 4. Expected indexes exist for owner filtering, change ordering, and idempotency.
--------------------------------------------------------------------------------
select
  schemaname,
  tablename,
  indexname,
  indexdef
from pg_indexes
where schemaname = 'public'
  and tablename in (
    'app_settings',
    'tracker_categories',
    'tracker_items',
    'sync_operation_log'
  )
order by tablename, indexname;

--------------------------------------------------------------------------------
-- 5. Confirm only Phase 6 tables are documented in the RPC definition.
--    The comment also documents that missing delete targets are accepted as
--    idempotent no-ops, so clients can safely retry Phase 6 deletes.
--------------------------------------------------------------------------------
select
  obj_description('public.sync_push_v1(jsonb)'::regprocedure, 'pg_proc')
    as sync_push_v1_comment;

--------------------------------------------------------------------------------
-- 6. Confirm the SQL body still whitelists only Backend Phase 6 tables.
--------------------------------------------------------------------------------
select
  pg_get_functiondef('public.sync_push_v1(jsonb)'::regprocedure)
    like '%table_name not in (''app_settings'', ''tracker_categories'', ''tracker_items'')%'
      as phase6_whitelist_only;
