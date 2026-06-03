-- Verification Query: phase_9_server_version_verification.sql
-- Check that the server_version column is present on all 14 core sync tables.

select table_name, column_name, data_type
from information_schema.columns
where table_schema = 'public'
  and column_name = 'server_version'
  and table_name in (
    'app_settings',
    'tracker_categories',
    'tracker_items',
    'daily_amal_logs',
    'dhikr_items',
    'dhikr_logs',
    'reading_items',
    'reading_logs',
    'prayer_logs',
    'kaza_trackers',
    'kaza_logs',
    'reminder_categories',
    'reminder_rules',
    'dua_user_states'
  )
order by table_name;
