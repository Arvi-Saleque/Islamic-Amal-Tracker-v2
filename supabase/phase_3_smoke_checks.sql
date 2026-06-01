-- Phase 3 Smoke Checks (Read-Only)
-- Run these queries in the Supabase SQL Editor to manually verify the setup.

-- 1. Tables exist:
select table_schema, table_name
from information_schema.tables
where table_schema = 'public'
and table_name in ('user_profiles', 'user_devices')
order by table_name;

-- 2. RLS enabled:
select schemaname, tablename, rowsecurity
from pg_tables
where schemaname = 'public'
and tablename in ('user_profiles', 'user_devices');

-- 3. Policies exist:
select schemaname, tablename, policyname, cmd
from pg_policies
where schemaname = 'public'
and tablename in ('user_profiles', 'user_devices')
order by tablename, policyname;

-- 4. Indexes exist:
select schemaname, tablename, indexname, indexdef
from pg_indexes
where schemaname = 'public'
and tablename in ('user_profiles', 'user_devices')
order by tablename, indexname;

-- 5. Triggers exist:
select event_object_table, trigger_name, action_timing, event_manipulation
from information_schema.triggers
where event_object_schema = 'public'
and event_object_table in ('user_profiles', 'user_devices')
order by event_object_table, trigger_name;
