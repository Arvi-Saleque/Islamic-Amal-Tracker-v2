-- Migration 0045: Add missing server_version support for settings tables used by sync_pull_v1

alter table public.prayer_time_settings
  add column if not exists server_version bigint not null default 1;

alter table public.notification_settings
  add column if not exists server_version bigint not null default 1;

create index if not exists prayer_time_settings_user_server_version_idx
  on public.prayer_time_settings (user_id, server_version);

create index if not exists notification_settings_user_server_version_idx
  on public.notification_settings (user_id, server_version);

drop trigger if exists set_server_version_prayer_time_settings on public.prayer_time_settings;
create trigger set_server_version_prayer_time_settings
  before insert or update on public.prayer_time_settings
  for each row execute function public.sync_set_server_version();

drop trigger if exists set_server_version_notification_settings on public.notification_settings;
create trigger set_server_version_notification_settings
  before insert or update on public.notification_settings
  for each row execute function public.sync_set_server_version();
