-- Migration 0011: Phase 4.9 Kaza and Dua Tables

--------------------------------------------------------------------------------
-- 1. kaza_trackers
--------------------------------------------------------------------------------
create table if not exists public.kaza_trackers (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  prayer_name text not null check (char_length(prayer_name) > 0),
  pending_count integer not null default 0 check (pending_count >= 0),
  completed_count integer not null default 0 check (completed_count >= 0),
  daily_target integer,
  metadata_json jsonb not null default '{}'::jsonb,
  
  constraint kaza_trackers_user_prayer_key unique (user_id, prayer_name)
);

create index if not exists kaza_trackers_user_id_idx on public.kaza_trackers(user_id);
create index if not exists kaza_trackers_user_id_updated_at_idx on public.kaza_trackers(user_id, updated_at);
create index if not exists kaza_trackers_user_id_deleted_at_idx on public.kaza_trackers(user_id, deleted_at);

alter table public.kaza_trackers enable row level security;
drop policy if exists "Users can select own kaza_trackers" on public.kaza_trackers;
create policy "Users can select own kaza_trackers" on public.kaza_trackers for select using (user_id = auth.uid());
drop policy if exists "Users can insert own kaza_trackers" on public.kaza_trackers;
create policy "Users can insert own kaza_trackers" on public.kaza_trackers for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own kaza_trackers" on public.kaza_trackers;
create policy "Users can update own kaza_trackers" on public.kaza_trackers for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own kaza_trackers" on public.kaza_trackers;
create policy "Users can delete own kaza_trackers" on public.kaza_trackers for delete using (user_id = auth.uid());

drop trigger if exists set_kaza_trackers_updated_at on public.kaza_trackers;
create trigger set_kaza_trackers_updated_at before update on public.kaza_trackers for each row execute function public.set_updated_at();

--------------------------------------------------------------------------------
-- 2. kaza_logs
--------------------------------------------------------------------------------
create table if not exists public.kaza_logs (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  prayer_name text not null check (char_length(prayer_name) > 0),
  local_date date not null,
  count integer not null, -- can be negative if undoing
  logged_at timestamptz,
  note text,
  metadata_json jsonb not null default '{}'::jsonb
);

create index if not exists kaza_logs_user_id_idx on public.kaza_logs(user_id);
create index if not exists kaza_logs_user_id_updated_at_idx on public.kaza_logs(user_id, updated_at);
create index if not exists kaza_logs_user_id_deleted_at_idx on public.kaza_logs(user_id, deleted_at);
create index if not exists kaza_logs_user_id_local_date_idx on public.kaza_logs(user_id, local_date);
create index if not exists kaza_logs_user_prayer_idx on public.kaza_logs(user_id, prayer_name);

alter table public.kaza_logs enable row level security;
drop policy if exists "Users can select own kaza_logs" on public.kaza_logs;
create policy "Users can select own kaza_logs" on public.kaza_logs for select using (user_id = auth.uid());
drop policy if exists "Users can insert own kaza_logs" on public.kaza_logs;
create policy "Users can insert own kaza_logs" on public.kaza_logs for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own kaza_logs" on public.kaza_logs;
create policy "Users can update own kaza_logs" on public.kaza_logs for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own kaza_logs" on public.kaza_logs;
create policy "Users can delete own kaza_logs" on public.kaza_logs for delete using (user_id = auth.uid());

drop trigger if exists set_kaza_logs_updated_at on public.kaza_logs;
create trigger set_kaza_logs_updated_at before update on public.kaza_logs for each row execute function public.set_updated_at();

--------------------------------------------------------------------------------
-- 3. dua_user_states
--------------------------------------------------------------------------------
create table if not exists public.dua_user_states (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  dua_id text not null check (char_length(dua_id) > 0),
  is_favorite boolean not null default false,
  personal_note text,
  metadata_json jsonb not null default '{}'::jsonb,
  
  constraint dua_user_states_user_dua_key unique (user_id, dua_id)
);

create index if not exists dua_user_states_user_id_idx on public.dua_user_states(user_id);
create index if not exists dua_user_states_user_id_updated_at_idx on public.dua_user_states(user_id, updated_at);
create index if not exists dua_user_states_user_id_deleted_at_idx on public.dua_user_states(user_id, deleted_at);

alter table public.dua_user_states enable row level security;
drop policy if exists "Users can select own dua_user_states" on public.dua_user_states;
create policy "Users can select own dua_user_states" on public.dua_user_states for select using (user_id = auth.uid());
drop policy if exists "Users can insert own dua_user_states" on public.dua_user_states;
create policy "Users can insert own dua_user_states" on public.dua_user_states for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own dua_user_states" on public.dua_user_states;
create policy "Users can update own dua_user_states" on public.dua_user_states for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own dua_user_states" on public.dua_user_states;
create policy "Users can delete own dua_user_states" on public.dua_user_states for delete using (user_id = auth.uid());

drop trigger if exists set_dua_user_states_updated_at on public.dua_user_states;
create trigger set_dua_user_states_updated_at before update on public.dua_user_states for each row execute function public.set_updated_at();
