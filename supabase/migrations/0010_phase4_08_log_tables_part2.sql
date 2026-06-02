-- Migration 0010: Phase 4.8 Log Tables Part 2

--------------------------------------------------------------------------------
-- 1. dhikr_logs
--------------------------------------------------------------------------------
create table if not exists public.dhikr_logs (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  dhikr_item_id uuid not null,
  local_date date not null,
  count integer not null default 0 check (count >= 0),
  logged_at timestamptz,
  metadata_json jsonb not null default '{}'::jsonb,
  
  constraint dhikr_logs_user_item_date_key unique (user_id, dhikr_item_id, local_date)
);

create index if not exists dhikr_logs_user_id_idx on public.dhikr_logs(user_id);
create index if not exists dhikr_logs_user_id_updated_at_idx on public.dhikr_logs(user_id, updated_at);
create index if not exists dhikr_logs_user_id_deleted_at_idx on public.dhikr_logs(user_id, deleted_at);
create index if not exists dhikr_logs_user_id_local_date_idx on public.dhikr_logs(user_id, local_date);
create index if not exists dhikr_logs_user_item_idx on public.dhikr_logs(user_id, dhikr_item_id);

alter table public.dhikr_logs enable row level security;
drop policy if exists "Users can select own dhikr_logs" on public.dhikr_logs;
create policy "Users can select own dhikr_logs" on public.dhikr_logs for select using (user_id = auth.uid());
drop policy if exists "Users can insert own dhikr_logs" on public.dhikr_logs;
create policy "Users can insert own dhikr_logs" on public.dhikr_logs for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own dhikr_logs" on public.dhikr_logs;
create policy "Users can update own dhikr_logs" on public.dhikr_logs for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own dhikr_logs" on public.dhikr_logs;
create policy "Users can delete own dhikr_logs" on public.dhikr_logs for delete using (user_id = auth.uid());

drop trigger if exists set_dhikr_logs_updated_at on public.dhikr_logs;
create trigger set_dhikr_logs_updated_at before update on public.dhikr_logs for each row execute function public.set_updated_at();

--------------------------------------------------------------------------------
-- 2. reading_logs
--------------------------------------------------------------------------------
create table if not exists public.reading_logs (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  reading_item_id uuid not null,
  local_date date not null,
  amount integer not null default 0 check (amount >= 0),
  logged_at timestamptz,
  metadata_json jsonb not null default '{}'::jsonb,
  
  constraint reading_logs_user_item_date_key unique (user_id, reading_item_id, local_date)
);

create index if not exists reading_logs_user_id_idx on public.reading_logs(user_id);
create index if not exists reading_logs_user_id_updated_at_idx on public.reading_logs(user_id, updated_at);
create index if not exists reading_logs_user_id_deleted_at_idx on public.reading_logs(user_id, deleted_at);
create index if not exists reading_logs_user_id_local_date_idx on public.reading_logs(user_id, local_date);
create index if not exists reading_logs_user_item_idx on public.reading_logs(user_id, reading_item_id);

alter table public.reading_logs enable row level security;
drop policy if exists "Users can select own reading_logs" on public.reading_logs;
create policy "Users can select own reading_logs" on public.reading_logs for select using (user_id = auth.uid());
drop policy if exists "Users can insert own reading_logs" on public.reading_logs;
create policy "Users can insert own reading_logs" on public.reading_logs for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own reading_logs" on public.reading_logs;
create policy "Users can update own reading_logs" on public.reading_logs for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own reading_logs" on public.reading_logs;
create policy "Users can delete own reading_logs" on public.reading_logs for delete using (user_id = auth.uid());

drop trigger if exists set_reading_logs_updated_at on public.reading_logs;
create trigger set_reading_logs_updated_at before update on public.reading_logs for each row execute function public.set_updated_at();

--------------------------------------------------------------------------------
-- 3. reflection_logs
--------------------------------------------------------------------------------
create table if not exists public.reflection_logs (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  local_date date not null,
  content text not null,
  is_private boolean not null default true,
  metadata_json jsonb not null default '{}'::jsonb
);

create index if not exists reflection_logs_user_id_idx on public.reflection_logs(user_id);
create index if not exists reflection_logs_user_id_updated_at_idx on public.reflection_logs(user_id, updated_at);
create index if not exists reflection_logs_user_id_deleted_at_idx on public.reflection_logs(user_id, deleted_at);
create index if not exists reflection_logs_user_id_local_date_idx on public.reflection_logs(user_id, local_date);

alter table public.reflection_logs enable row level security;
drop policy if exists "Users can select own reflection_logs" on public.reflection_logs;
create policy "Users can select own reflection_logs" on public.reflection_logs for select using (user_id = auth.uid());
drop policy if exists "Users can insert own reflection_logs" on public.reflection_logs;
create policy "Users can insert own reflection_logs" on public.reflection_logs for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own reflection_logs" on public.reflection_logs;
create policy "Users can update own reflection_logs" on public.reflection_logs for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own reflection_logs" on public.reflection_logs;
create policy "Users can delete own reflection_logs" on public.reflection_logs for delete using (user_id = auth.uid());

drop trigger if exists set_reflection_logs_updated_at on public.reflection_logs;
create trigger set_reflection_logs_updated_at before update on public.reflection_logs for each row execute function public.set_updated_at();

COMMENT ON TABLE public.reflection_logs IS 'sensitive/private content';
