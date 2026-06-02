create table if not exists public.user_devices (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  device_name text,
  platform text not null default 'unknown',
  app_version text,
  os_version text,
  model text,
  last_seen_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint user_devices_platform_check check (platform in ('android', 'ios', 'web', 'windows', 'macos', 'linux', 'unknown'))
);

create index if not exists user_devices_user_id_idx on public.user_devices(user_id);
create index if not exists user_devices_user_last_seen_idx on public.user_devices(user_id, last_seen_at desc);

alter table public.user_devices enable row level security;

drop policy if exists "Users can read own devices" on public.user_devices;
create policy "Users can read own devices"
on public.user_devices
for select
using (user_id = auth.uid());

drop policy if exists "Users can insert own devices" on public.user_devices;
create policy "Users can insert own devices"
on public.user_devices
for insert
with check (user_id = auth.uid());

drop policy if exists "Users can update own devices" on public.user_devices;
create policy "Users can update own devices"
on public.user_devices
for update
using (user_id = auth.uid())
with check (user_id = auth.uid());

drop policy if exists "Users can delete own devices" on public.user_devices;
create policy "Users can delete own devices"
on public.user_devices
for delete
using (user_id = auth.uid());

drop trigger if exists set_user_devices_updated_at on public.user_devices;
create trigger set_user_devices_updated_at
before update on public.user_devices
for each row
execute function public.set_updated_at();
