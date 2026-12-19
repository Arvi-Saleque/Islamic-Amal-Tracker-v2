-- partner_full_access_0086_check.sql
--
-- Read-only check after migration 0086 (Trusted Circle full access).
-- Run it in the SQL Editor; every column should be true. Changes nothing.

select
  to_regclass('public.partner_access_grants') is not null as grants_table,
  to_regclass('public.partner_access_log') is not null as log_table,
  (select relrowsecurity from pg_class where oid = 'public.partner_access_grants'::regclass) as grants_rls_on,
  (select relrowsecurity from pg_class where oid = 'public.partner_access_log'::regclass) as log_rls_on,
  not has_table_privilege('authenticated', 'public.partner_access_grants', 'select') as grants_not_readable,
  not has_table_privilege('authenticated', 'public.partner_access_log', 'select') as log_not_readable,
  has_function_privilege('authenticated', 'public.send_partner_request_v2(text, text, jsonb, date, timestamptz)', 'execute') as send_v2_ok,
  has_function_privilege('authenticated', 'public.respond_partner_request_v2(uuid, boolean, text, jsonb, date, timestamptz)', 'execute') as respond_v2_ok,
  has_function_privilege('authenticated', 'public.set_partner_access(uuid, text, jsonb, date, timestamptz)', 'execute') as set_access_ok,
  has_function_privilege('authenticated', 'public.get_my_partner_access()', 'execute') as my_access_ok,
  has_function_privilege('authenticated', 'public.get_partner_access_history(uuid)', 'execute') as history_ok,
  has_function_privilege('authenticated', 'public.get_shared_days(uuid, date, date, uuid)', 'execute') as shared_days_ok,
  not has_function_privilege('anon', 'public.get_shared_days(uuid, date, date, uuid)', 'execute') as shared_days_not_anon,
  not has_function_privilege('authenticated', 'public.partner_access_full_grant(uuid, uuid)', 'execute') as helper_locked,
  exists (
    select 1 from pg_trigger
    where tgname = 'partner_access_follow_connection' and not tgisinternal
  ) as connection_trigger;
