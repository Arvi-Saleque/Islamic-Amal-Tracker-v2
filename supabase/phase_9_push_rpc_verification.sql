-- Verification SQL for Phase 9 Push RPC Schema Alignment
-- Run this in your Supabase SQL Editor to confirm alignment.

-- 1. Confirm function sync_push_v1_phase9h_base compiles and does not reference missing columns
select
  proname as function_name,
  prosrc like '%dhikr_item_local_id%' as references_dhikr_item_local_id,
  prosrc like '%dhikr_item_remote_id%' as references_dhikr_item_remote_id,
  prosrc like '%reading_item_local_id%' as references_reading_item_local_id,
  prosrc like '%read_count%' as references_read_count,
  prosrc like '%last_read_at%' as references_last_read_at
from pg_proc
where proname = 'sync_push_v1_phase9h_base';

-- Expected output:
-- function_name              | references_dhikr_item_local_id | references_dhikr_item_remote_id | references_reading_item_local_id | references_read_count | references_last_read_at
-- ---------------------------+--------------------------------+---------------------------------+----------------------------------+-----------------------+-------------------------
-- sync_push_v1_phase9h_base  | f                              | f                               | f                                | f                     | f

-- 2. Confirm the unique constraint target column for dhikr_logs is dhikr_item_id
select
  conname as constraint_name,
  pg_get_constraintdef(c.oid) as constraint_definition
from pg_constraint c
join pg_class r on c.conrelid = r.oid
where r.relname = 'dhikr_logs'
  and conname = 'dhikr_logs_user_dhikr_item_remote_local_date_key';

-- Expected output:
-- constraint_name                                  | constraint_definition
-- -------------------------------------------------+-----------------------------------------------------------
-- dhikr_logs_user_dhikr_item_remote_local_date_key | UNIQUE (user_id, dhikr_item_id, local_date)

-- 3. Confirm all 14 sync tables are supported between sync_push_v1 and sync_push_v1_phase9h_base
-- sync_push_v1 handles reminder_categories and reminder_rules directly and delegates the other 12 tables.
-- Let's check the table checks in sync_push_v1_phase9h_base source code:
select
  prosrc like '%''app_settings''%' as has_app_settings,
  prosrc like '%''tracker_categories''%' as has_tracker_categories,
  prosrc like '%''tracker_items''%' as has_tracker_items,
  prosrc like '%''daily_amal_logs''%' as has_daily_amal_logs,
  prosrc like '%''dhikr_items''%' as has_dhikr_items,
  prosrc like '%''dhikr_logs''%' as has_dhikr_logs,
  prosrc like '%''reading_items''%' as has_reading_items,
  prosrc like '%''reading_logs''%' as has_reading_logs,
  prosrc like '%''prayer_logs''%' as has_prayer_logs,
  prosrc like '%''kaza_trackers''%' as has_kaza_trackers,
  prosrc like '%''kaza_logs''%' as has_kaza_logs,
  prosrc like '%''dua_user_states''%' as has_dua_user_states
from pg_proc
where proname = 'sync_push_v1_phase9h_base';

-- Expected output: all true.
