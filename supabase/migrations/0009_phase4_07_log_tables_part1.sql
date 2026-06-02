-- Migration 0009: Phase 4.7 Log Tables Part 1

--------------------------------------------------------------------------------
-- 1. prayer_logs
--------------------------------------------------------------------------------
create table if not exists public.prayer_logs (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  local_date date not null,
  prayer_key text not null check (char_length(prayer_key) > 0),
  status text not null, -- intentionally left without enum check for safe migration
  logged_at timestamptz,
  is_jamaah boolean not null default false,
  metadata_json jsonb not null default '{}'::jsonb,
  
  constraint prayer_logs_user_date_prayer_key unique (user_id, local_date, prayer_key)
);

create index if not exists prayer_logs_user_id_idx on public.prayer_logs(user_id);
create index if not exists prayer_logs_user_id_updated_at_idx on public.prayer_logs(user_id, updated_at);
create index if not exists prayer_logs_user_id_deleted_at_idx on public.prayer_logs(user_id, deleted_at);
create index if not exists prayer_logs_user_id_local_date_idx on public.prayer_logs(user_id, local_date);

alter table public.prayer_logs enable row level security;
drop policy if exists "Users can select own prayer_logs" on public.prayer_logs;
create policy "Users can select own prayer_logs" on public.prayer_logs for select using (user_id = auth.uid());
drop policy if exists "Users can insert own prayer_logs" on public.prayer_logs;
create policy "Users can insert own prayer_logs" on public.prayer_logs for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own prayer_logs" on public.prayer_logs;
create policy "Users can update own prayer_logs" on public.prayer_logs for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own prayer_logs" on public.prayer_logs;
create policy "Users can delete own prayer_logs" on public.prayer_logs for delete using (user_id = auth.uid());

drop trigger if exists set_prayer_logs_updated_at on public.prayer_logs;
create trigger set_prayer_logs_updated_at before update on public.prayer_logs for each row execute function public.set_updated_at();

--------------------------------------------------------------------------------
-- 2. daily_amal_logs
--------------------------------------------------------------------------------
create table if not exists public.daily_amal_logs (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  tracker_item_id uuid not null,
  local_date date not null,
  is_completed boolean not null default false,
  logged_value integer check (logged_value is null or logged_value >= 0),
  logged_at timestamptz,
  metadata_json jsonb not null default '{}'::jsonb,
  
  constraint daily_amal_logs_user_item_date_key unique (user_id, tracker_item_id, local_date)
);

create index if not exists daily_amal_logs_user_id_idx on public.daily_amal_logs(user_id);
create index if not exists daily_amal_logs_user_id_updated_at_idx on public.daily_amal_logs(user_id, updated_at);
create index if not exists daily_amal_logs_user_id_deleted_at_idx on public.daily_amal_logs(user_id, deleted_at);
create index if not exists daily_amal_logs_user_id_local_date_idx on public.daily_amal_logs(user_id, local_date);
create index if not exists daily_amal_logs_user_item_idx on public.daily_amal_logs(user_id, tracker_item_id);

alter table public.daily_amal_logs enable row level security;
drop policy if exists "Users can select own daily_amal_logs" on public.daily_amal_logs;
create policy "Users can select own daily_amal_logs" on public.daily_amal_logs for select using (user_id = auth.uid());
drop policy if exists "Users can insert own daily_amal_logs" on public.daily_amal_logs;
create policy "Users can insert own daily_amal_logs" on public.daily_amal_logs for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own daily_amal_logs" on public.daily_amal_logs;
create policy "Users can update own daily_amal_logs" on public.daily_amal_logs for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own daily_amal_logs" on public.daily_amal_logs;
create policy "Users can delete own daily_amal_logs" on public.daily_amal_logs for delete using (user_id = auth.uid());

drop trigger if exists set_daily_amal_logs_updated_at on public.daily_amal_logs;
create trigger set_daily_amal_logs_updated_at before update on public.daily_amal_logs for each row execute function public.set_updated_at();
