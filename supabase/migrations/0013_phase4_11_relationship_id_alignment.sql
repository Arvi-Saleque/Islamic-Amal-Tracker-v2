-- Migration 0013: Phase 4.11 Relationship ID Alignment

-- Correct table assumptions from Phase 4 to strictly support local/remote mapping columns
-- and ON DELETE SET NULL behavior.

--------------------------------------------------------------------------------
-- 1. Correct Tracker Items category columns
--------------------------------------------------------------------------------
alter table public.tracker_items add column if not exists category_local_id text;
alter table public.tracker_items add column if not exists category_remote_id uuid;

comment on column public.tracker_items.category_local_id is 'The local SQLite category primary key (e.g. semantic category_dhikr_tasbih)';
comment on column public.tracker_items.category_remote_id is 'The resolved remote UUID category primary key matching tracker_categories.id';

--------------------------------------------------------------------------------
-- 2. Correct Reminder Rules category columns
--------------------------------------------------------------------------------
alter table public.reminder_rules add column if not exists category_local_id text;
alter table public.reminder_rules add column if not exists category_remote_id uuid;

comment on column public.reminder_rules.category_local_id is 'The local SQLite category primary key';
comment on column public.reminder_rules.category_remote_id is 'The resolved remote UUID category primary key matching reminder_categories.id';

--------------------------------------------------------------------------------
-- 3. Correct Dhikr Logs item columns and FK cascade behaviour
--------------------------------------------------------------------------------
-- Drop existing constraints before recreating them with stable definitions.
alter table public.dhikr_logs drop constraint if exists dhikr_logs_user_item_log_date_key;
alter table public.dhikr_logs drop constraint if exists dhikr_logs_tracker_item_id_fkey;

-- Preserve any existing tracker_item_id values while correcting FK behavior.
alter table public.dhikr_logs add column if not exists tracker_item_id uuid;
alter table public.dhikr_logs
  add constraint dhikr_logs_tracker_item_id_fkey
  foreign key (tracker_item_id)
  references public.tracker_items(id)
  on delete set null;

-- Re-apply uniqueness guard
drop index if exists public.dhikr_logs_user_item_log_date_key;
create unique index if not exists dhikr_logs_user_item_log_date_key on public.dhikr_logs(user_id, tracker_item_id, log_date);

-- Add local/remote identity mapping columns
alter table public.dhikr_logs add column if not exists tracker_item_local_id text;
alter table public.dhikr_logs add column if not exists tracker_item_remote_id uuid;

comment on column public.dhikr_logs.tracker_item_local_id is 'The local SQLite tracker item primary key';
comment on column public.dhikr_logs.tracker_item_remote_id is 'The resolved remote UUID tracker item primary key';

--------------------------------------------------------------------------------
-- 4. Correct Reading Logs item columns and FK cascade behaviour
--------------------------------------------------------------------------------
alter table public.reading_logs drop constraint if exists reading_logs_user_item_log_date_key;
alter table public.reading_logs drop constraint if exists reading_logs_tracker_item_id_fkey;

alter table public.reading_logs add column if not exists tracker_item_id uuid;
alter table public.reading_logs
  add constraint reading_logs_tracker_item_id_fkey
  foreign key (tracker_item_id)
  references public.tracker_items(id)
  on delete set null;

-- Re-apply uniqueness guard
drop index if exists public.reading_logs_user_item_log_date_key;
create unique index if not exists reading_logs_user_item_log_date_key on public.reading_logs(user_id, tracker_item_id, log_date);

alter table public.reading_logs add column if not exists tracker_item_local_id text;
alter table public.reading_logs add column if not exists tracker_item_remote_id uuid;

comment on column public.reading_logs.tracker_item_local_id is 'The local SQLite tracker item primary key';
comment on column public.reading_logs.tracker_item_remote_id is 'The resolved remote UUID tracker item primary key';

--------------------------------------------------------------------------------
-- 5. Correct Reflection Logs item columns and FK cascade behaviour
--------------------------------------------------------------------------------
alter table public.reflection_logs drop constraint if exists reflection_logs_user_item_log_date_key;
alter table public.reflection_logs drop constraint if exists reflection_logs_tracker_item_id_fkey;

alter table public.reflection_logs add column if not exists tracker_item_id uuid;
alter table public.reflection_logs
  add constraint reflection_logs_tracker_item_id_fkey
  foreign key (tracker_item_id)
  references public.tracker_items(id)
  on delete set null;

-- Re-apply uniqueness guard
drop index if exists public.reflection_logs_user_item_log_date_key;
create unique index if not exists reflection_logs_user_item_log_date_key on public.reflection_logs(user_id, tracker_item_id, log_date);

alter table public.reflection_logs add column if not exists tracker_item_local_id text;
alter table public.reflection_logs add column if not exists tracker_item_remote_id uuid;

comment on column public.reflection_logs.tracker_item_local_id is 'The local SQLite tracker item primary key';
comment on column public.reflection_logs.tracker_item_remote_id is 'The resolved remote UUID tracker item primary key';

--------------------------------------------------------------------------------
-- 6. Add Kaza Logs index for performance
--------------------------------------------------------------------------------
create index if not exists kaza_logs_user_prayer_log_date_idx on public.kaza_logs(user_id, prayer_name, log_date);
