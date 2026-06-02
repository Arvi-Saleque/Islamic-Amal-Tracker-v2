-- Migration 0012: Phase 4.10 Sync Mapper Alignment

-- This migration corrects initial table assumptions from Phase 4 to strictly
-- align with the existing Flutter sync mappers.

--------------------------------------------------------------------------------
-- 1. app_settings
--------------------------------------------------------------------------------
-- Add key-value columns for dynamic key/value settings
alter table public.app_settings add column if not exists key text;
alter table public.app_settings add column if not exists value text;

-- Drop the old 1:1 user unique constraint
alter table public.app_settings drop constraint if exists app_settings_user_id_key;

-- Set temporary defaults for existing records before setting NOT NULL
update public.app_settings set key = '' where key is null;
update public.app_settings set value = '' where value is null;

alter table public.app_settings alter column key set not null;
alter table public.app_settings alter column value set not null;

-- Add the new key-value uniqueness guard
alter table public.app_settings drop constraint if exists app_settings_user_id_key_key;
drop index if exists public.app_settings_user_id_key_key;
create unique index if not exists app_settings_user_id_key_key on public.app_settings(user_id, key);

-- Create settings lookup index
create index if not exists app_settings_user_id_key_idx on public.app_settings(user_id, key);

-- Add comments for future developer guidance
comment on column public.app_settings.key is 'The unique settings key (e.g. app.theme)';
comment on column public.app_settings.value is 'The stringified setting value';
comment on table public.app_settings is 'Generic key/value store matching the mobile AppSettings Drift table. Legacy structured columns are deprecated and unused.';

--------------------------------------------------------------------------------
-- 2. tracker_categories
--------------------------------------------------------------------------------
-- Add color_token and section
alter table public.tracker_categories add column if not exists color_token text;
alter table public.tracker_categories add column if not exists section text;

-- Backfill default section
update public.tracker_categories set section = 'daily_amal' where section is null;

--------------------------------------------------------------------------------
-- 3. tracker_items
--------------------------------------------------------------------------------
-- Add section, tracker_type, target_value, and presentation/status fields
alter table public.tracker_items add column if not exists section text;
alter table public.tracker_items add column if not exists tracker_type text;
alter table public.tracker_items add column if not exists target_value double precision;
alter table public.tracker_items add column if not exists icon_key text;
alter table public.tracker_items add column if not exists color_token text;
alter table public.tracker_items add column if not exists is_favorite boolean not null default false;
alter table public.tracker_items add column if not exists is_archived boolean not null default false;
alter table public.tracker_items add column if not exists reminder_enabled boolean not null default false;
alter table public.tracker_items add column if not exists routine_slot text;

-- Create optimization index
create index if not exists tracker_items_user_id_category_id_idx on public.tracker_items(user_id, category_id);

--------------------------------------------------------------------------------
-- 4. reminder_categories
--------------------------------------------------------------------------------
-- Add name, icon_key, color_token and ordering/defaults
alter table public.reminder_categories add column if not exists name text;
alter table public.reminder_categories add column if not exists icon_key text;
alter table public.reminder_categories add column if not exists color_token text;
alter table public.reminder_categories add column if not exists is_default boolean not null default false;
alter table public.reminder_categories add column if not exists sort_order integer not null default 0;

-- Drop NOT NULL on legacy title column since mapper sends name instead
alter table public.reminder_categories alter column title drop not null;

--------------------------------------------------------------------------------
-- 5. reminder_rules
--------------------------------------------------------------------------------
-- Add missing smart reminder fields
alter table public.reminder_rules add column if not exists target_type text;
alter table public.reminder_rules add column if not exists target_id text;
alter table public.reminder_rules add column if not exists title_key text;
alter table public.reminder_rules add column if not exists description_key text;
alter table public.reminder_rules add column if not exists is_core boolean not null default false;
alter table public.reminder_rules add column if not exists can_disable boolean not null default true;
alter table public.reminder_rules add column if not exists delivery_mode text;
alter table public.reminder_rules add column if not exists prayer_name text;
alter table public.reminder_rules add column if not exists fixed_time_minutes integer;
alter table public.reminder_rules add column if not exists repeat_days text;
alter table public.reminder_rules add column if not exists snooze_policy text;
alter table public.reminder_rules add column if not exists sound_key text;
alter table public.reminder_rules add column if not exists schedule_type text;
alter table public.reminder_rules add column if not exists hour integer;
alter table public.reminder_rules add column if not exists minute integer;
alter table public.reminder_rules add column if not exists days_of_week text;
alter table public.reminder_rules add column if not exists anchor_prayer text;
alter table public.reminder_rules add column if not exists anchor_offset integer;
alter table public.reminder_rules add column if not exists tone text;
alter table public.reminder_rules add column if not exists is_enabled boolean not null default true;
alter table public.reminder_rules add column if not exists note text;

-- Create optimization index
create index if not exists reminder_rules_user_id_category_id_idx on public.reminder_rules(user_id, category_id);

--------------------------------------------------------------------------------
-- 6. prayer_logs
--------------------------------------------------------------------------------
-- Add detailed status/counts and meta columns
alter table public.prayer_logs add column if not exists fard_rakat integer;
alter table public.prayer_logs add column if not exists fard_status text;
alter table public.prayer_logs add column if not exists punctuality_status text;
alter table public.prayer_logs add column if not exists jamaat_status text;
alter table public.prayer_logs add column if not exists sunnah_before_rakat integer;
alter table public.prayer_logs add column if not exists sunnah_before_status text;
alter table public.prayer_logs add column if not exists sunnah_after_rakat integer;
alter table public.prayer_logs add column if not exists sunnah_after_status text;
alter table public.prayer_logs add column if not exists witr_rakat integer;
alter table public.prayer_logs add column if not exists witr_status text;
alter table public.prayer_logs add column if not exists is_jumuah boolean not null default false;
alter table public.prayer_logs add column if not exists jumuah_status text;
alter table public.prayer_logs add column if not exists note text;
alter table public.prayer_logs add column if not exists completed_at timestamptz;
alter table public.prayer_logs add column if not exists is_archived boolean not null default false;

-- Drop NOT NULL on legacy status column
alter table public.prayer_logs alter column status drop not null;

-- Ensure local_date query index exists
create index if not exists prayer_logs_user_id_local_date_idx on public.prayer_logs(user_id, local_date);

--------------------------------------------------------------------------------
-- 7. daily_amal_logs
--------------------------------------------------------------------------------
-- Add dynamic tracker tracking columns
alter table public.daily_amal_logs add column if not exists tracker_item_local_id text;
alter table public.daily_amal_logs add column if not exists tracker_item_remote_id text;
alter table public.daily_amal_logs add column if not exists completed_value double precision;
alter table public.daily_amal_logs add column if not exists completed_at timestamptz;
alter table public.daily_amal_logs add column if not exists note text;

-- Create optimization index
create index if not exists daily_amal_logs_user_id_tracker_item_id_local_date_idx on public.daily_amal_logs(user_id, tracker_item_id, local_date);

--------------------------------------------------------------------------------
-- 8. dhikr_logs
--------------------------------------------------------------------------------
-- Drop old constraint based on dhikr_item_id and local_date
alter table public.dhikr_logs drop constraint if exists dhikr_logs_user_item_date_key;

-- Add mapper-compatible columns
alter table public.dhikr_logs add column if not exists tracker_item_id uuid references public.tracker_items(id) on delete cascade;
alter table public.dhikr_logs add column if not exists log_date date;
alter table public.dhikr_logs add column if not exists target_count integer;
alter table public.dhikr_logs add column if not exists completed_count integer not null default 0;
alter table public.dhikr_logs add column if not exists session_count integer not null default 0;
alter table public.dhikr_logs add column if not exists note text;
alter table public.dhikr_logs add column if not exists completed_at timestamptz;

-- Make legacy columns nullable/optional
alter table public.dhikr_logs alter column dhikr_item_id drop not null;
alter table public.dhikr_logs alter column local_date drop not null;

-- Backfill log_date with local_date
update public.dhikr_logs set log_date = local_date where log_date is null;

-- Apply new uniqueness guard on tracker_item_id and log_date
alter table public.dhikr_logs drop constraint if exists dhikr_logs_user_item_log_date_key;
drop index if exists public.dhikr_logs_user_item_log_date_key;
create unique index if not exists dhikr_logs_user_item_log_date_key on public.dhikr_logs(user_id, tracker_item_id, log_date);

-- Create compound query index
create index if not exists dhikr_logs_user_id_tracker_item_id_log_date_idx on public.dhikr_logs(user_id, tracker_item_id, log_date);

--------------------------------------------------------------------------------
-- 9. reading_logs
--------------------------------------------------------------------------------
-- Drop old constraint
alter table public.reading_logs drop constraint if exists reading_logs_user_item_date_key;

-- Add mapper-compatible columns
alter table public.reading_logs add column if not exists tracker_item_id uuid references public.tracker_items(id) on delete cascade;
alter table public.reading_logs add column if not exists log_date date;
alter table public.reading_logs add column if not exists reading_type text;
alter table public.reading_logs add column if not exists unit text;
alter table public.reading_logs add column if not exists completed_value double precision not null default 0.0;
alter table public.reading_logs add column if not exists target_value double precision;
alter table public.reading_logs add column if not exists source_name text;
alter table public.reading_logs add column if not exists start_reference text;
alter table public.reading_logs add column if not exists end_reference text;
alter table public.reading_logs add column if not exists duration_minutes integer;
alter table public.reading_logs add column if not exists note text;
alter table public.reading_logs add column if not exists completed_at timestamptz;

-- Make legacy columns nullable
alter table public.reading_logs alter column reading_item_id drop not null;
alter table public.reading_logs alter column local_date drop not null;

-- Backfill log_date
update public.reading_logs set log_date = local_date where log_date is null;

-- Apply new uniqueness guard
alter table public.reading_logs drop constraint if exists reading_logs_user_item_log_date_key;
drop index if exists public.reading_logs_user_item_log_date_key;
create unique index if not exists reading_logs_user_item_log_date_key on public.reading_logs(user_id, tracker_item_id, log_date);

-- Create compound index
create index if not exists reading_logs_user_id_tracker_item_id_log_date_idx on public.reading_logs(user_id, tracker_item_id, log_date);

--------------------------------------------------------------------------------
-- 10. reflection_logs
--------------------------------------------------------------------------------
-- Add tracker_item_id and log_date reflection trackers (mapping GunahLogs)
alter table public.reflection_logs add column if not exists tracker_item_id uuid references public.tracker_items(id) on delete cascade;
alter table public.reflection_logs add column if not exists log_date date;
alter table public.reflection_logs add column if not exists logged_at timestamptz;
alter table public.reflection_logs add column if not exists completed_at timestamptz;
alter table public.reflection_logs add column if not exists status text;
alter table public.reflection_logs add column if not exists resistance_count integer;
alter table public.reflection_logs add column if not exists note text;

-- Make legacy content and local_date nullable (since it maps to new fields)
alter table public.reflection_logs alter column content drop not null;
alter table public.reflection_logs alter column local_date drop not null;

-- Backfill log_date
update public.reflection_logs set log_date = local_date where log_date is null;

-- Add uniqueness guard
alter table public.reflection_logs drop constraint if exists reflection_logs_user_item_log_date_key;
drop index if exists public.reflection_logs_user_item_log_date_key;
create unique index if not exists reflection_logs_user_item_log_date_key on public.reflection_logs(user_id, tracker_item_id, log_date);

-- Create query index
create index if not exists reflection_logs_user_id_tracker_item_id_log_date_idx on public.reflection_logs(user_id, tracker_item_id, log_date);

--------------------------------------------------------------------------------
-- 11. kaza_logs
--------------------------------------------------------------------------------
-- Add log_date column to match mapper and drop strict NOT NULL constraint on local_date
alter table public.kaza_logs add column if not exists log_date date;
alter table public.kaza_logs alter column local_date drop not null;

-- Backfill log_date with local_date
update public.kaza_logs set log_date = local_date where log_date is null;

-- Create query index
create index if not exists kaza_logs_user_prayer_log_date_idx on public.kaza_logs(user_id, prayer_name, log_date);
