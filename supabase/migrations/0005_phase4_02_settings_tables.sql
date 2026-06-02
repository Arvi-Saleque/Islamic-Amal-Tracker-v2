-- Migration 0005: Phase 4.2 Settings Tables

--------------------------------------------------------------------------------
-- 1. app_settings
--------------------------------------------------------------------------------
create table if not exists public.app_settings (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  locale text,
  theme_preset text,
  theme_mode text check (theme_mode in ('system', 'light', 'dark') or theme_mode is null),
  calendar_type text,
  onboarding_completed boolean not null default false,
  dashboard_layout_json jsonb not null default '{}'::jsonb,
  privacy_settings_json jsonb not null default '{}'::jsonb,
  metadata_json jsonb not null default '{}'::jsonb,
  
  constraint app_settings_user_id_key unique (user_id)
);

create index if not exists app_settings_user_id_idx on public.app_settings(user_id);
create index if not exists app_settings_user_id_updated_at_idx on public.app_settings(user_id, updated_at);
create index if not exists app_settings_user_id_deleted_at_idx on public.app_settings(user_id, deleted_at);

alter table public.app_settings enable row level security;

drop policy if exists "Users can select own app_settings" on public.app_settings;
create policy "Users can select own app_settings" on public.app_settings for select using (user_id = auth.uid());
drop policy if exists "Users can insert own app_settings" on public.app_settings;
create policy "Users can insert own app_settings" on public.app_settings for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own app_settings" on public.app_settings;
create policy "Users can update own app_settings" on public.app_settings for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own app_settings" on public.app_settings;
create policy "Users can delete own app_settings" on public.app_settings for delete using (user_id = auth.uid());

drop trigger if exists set_app_settings_updated_at on public.app_settings;
create trigger set_app_settings_updated_at
  before update on public.app_settings
  for each row execute function public.set_updated_at();


--------------------------------------------------------------------------------
-- 2. prayer_time_settings
--------------------------------------------------------------------------------
create table if not exists public.prayer_time_settings (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  calculation_method text,
  madhab text, -- Expected values typically include 'hanafi', 'shafi', 'standard'. Left as text to avoid migration conflicts if custom local values exist.
  high_latitude_rule text,
  timezone text,
  location_name text,
  latitude double precision,
  longitude double precision,
  manual_adjustments_json jsonb not null default '{}'::jsonb,
  metadata_json jsonb not null default '{}'::jsonb,
  
  constraint prayer_time_settings_user_id_key unique (user_id)
);

create index if not exists prayer_time_settings_user_id_idx on public.prayer_time_settings(user_id);
create index if not exists prayer_time_settings_user_id_updated_at_idx on public.prayer_time_settings(user_id, updated_at);
create index if not exists prayer_time_settings_user_id_deleted_at_idx on public.prayer_time_settings(user_id, deleted_at);

alter table public.prayer_time_settings enable row level security;

drop policy if exists "Users can select own prayer_time_settings" on public.prayer_time_settings;
create policy "Users can select own prayer_time_settings" on public.prayer_time_settings for select using (user_id = auth.uid());
drop policy if exists "Users can insert own prayer_time_settings" on public.prayer_time_settings;
create policy "Users can insert own prayer_time_settings" on public.prayer_time_settings for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own prayer_time_settings" on public.prayer_time_settings;
create policy "Users can update own prayer_time_settings" on public.prayer_time_settings for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own prayer_time_settings" on public.prayer_time_settings;
create policy "Users can delete own prayer_time_settings" on public.prayer_time_settings for delete using (user_id = auth.uid());

drop trigger if exists set_prayer_time_settings_updated_at on public.prayer_time_settings;
create trigger set_prayer_time_settings_updated_at
  before update on public.prayer_time_settings
  for each row execute function public.set_updated_at();


--------------------------------------------------------------------------------
-- 3. notification_settings
--------------------------------------------------------------------------------
create table if not exists public.notification_settings (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  notifications_enabled boolean not null default true,
  exact_alarm_preferred boolean not null default false,
  full_screen_alarm_enabled boolean not null default false,
  strong_alarm_enabled boolean not null default false,
  beep_enabled boolean not null default true,
  vibration_enabled boolean not null default true,
  default_snooze_minutes integer check (default_snooze_minutes >= 0 or default_snooze_minutes is null),
  permission_guidance_state_json jsonb not null default '{}'::jsonb,
  metadata_json jsonb not null default '{}'::jsonb,
  
  constraint notification_settings_user_id_key unique (user_id)
);

create index if not exists notification_settings_user_id_idx on public.notification_settings(user_id);
create index if not exists notification_settings_user_id_updated_at_idx on public.notification_settings(user_id, updated_at);
create index if not exists notification_settings_user_id_deleted_at_idx on public.notification_settings(user_id, deleted_at);

alter table public.notification_settings enable row level security;

drop policy if exists "Users can select own notification_settings" on public.notification_settings;
create policy "Users can select own notification_settings" on public.notification_settings for select using (user_id = auth.uid());
drop policy if exists "Users can insert own notification_settings" on public.notification_settings;
create policy "Users can insert own notification_settings" on public.notification_settings for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own notification_settings" on public.notification_settings;
create policy "Users can update own notification_settings" on public.notification_settings for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own notification_settings" on public.notification_settings;
create policy "Users can delete own notification_settings" on public.notification_settings for delete using (user_id = auth.uid());

drop trigger if exists set_notification_settings_updated_at on public.notification_settings;
create trigger set_notification_settings_updated_at
  before update on public.notification_settings
  for each row execute function public.set_updated_at();
