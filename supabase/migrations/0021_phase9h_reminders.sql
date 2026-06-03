--------------------------------------------------------------------------------
-- Backend Phase 9H: reminder_categories and reminder_rules sync contract
--------------------------------------------------------------------------------

-- Reminder categories/rules already exist from Phase 4. Phase 9H makes their
-- sync contract explicit: stable UUID identities, server_version pull cursors,
-- category remote UUID relationships, RLS ownership, and useful sync indexes.

alter table public.reminder_categories
  add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq');

alter table public.reminder_rules
  add column if not exists server_version bigint not null default nextval('public.sync_server_version_seq');

alter table public.reminder_rules
  add column if not exists category_local_id text;

alter table public.reminder_rules
  add column if not exists category_remote_id uuid;

update public.reminder_rules
set category_remote_id = coalesce(category_remote_id, category_id)
where category_remote_id is null
  and category_id is not null;

do $$
begin
  if exists (
    select 1
    from information_schema.table_constraints
    where table_schema = 'public'
      and table_name = 'reminder_rules'
      and constraint_name = 'reminder_rules_category_remote_id_fkey'
  ) then
    alter table public.reminder_rules
      drop constraint reminder_rules_category_remote_id_fkey;
  end if;
end $$;

alter table public.reminder_rules
  add constraint reminder_rules_category_remote_id_fkey
  foreign key (category_remote_id)
  references public.reminder_categories(id)
  on delete set null;

comment on column public.reminder_rules.category_local_id is
  'Local-only Drift category id kept for diagnostics; cloud relationships must not depend on it.';

comment on column public.reminder_rules.category_remote_id is
  'Stable reminder_categories.id UUID used for cloud sync and restore relationships.';

create index if not exists reminder_categories_user_id_server_version_idx
  on public.reminder_categories(user_id, server_version);

create index if not exists reminder_rules_user_id_server_version_idx
  on public.reminder_rules(user_id, server_version);

create index if not exists reminder_rules_user_id_category_remote_id_idx
  on public.reminder_rules(user_id, category_remote_id);

drop trigger if exists sync_server_version_reminder_categories on public.reminder_categories;
create trigger sync_server_version_reminder_categories
  before update on public.reminder_categories
  for each row execute function public.sync_set_server_version();

drop trigger if exists sync_server_version_reminder_rules on public.reminder_rules;
create trigger sync_server_version_reminder_rules
  before update on public.reminder_rules
  for each row execute function public.sync_set_server_version();

alter table public.reminder_categories enable row level security;
alter table public.reminder_rules enable row level security;

drop policy if exists "Users can select own reminder_categories" on public.reminder_categories;
create policy "Users can select own reminder_categories"
  on public.reminder_categories
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert own reminder_categories" on public.reminder_categories;
create policy "Users can insert own reminder_categories"
  on public.reminder_categories
  for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update own reminder_categories" on public.reminder_categories;
create policy "Users can update own reminder_categories"
  on public.reminder_categories
  for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can delete own reminder_categories" on public.reminder_categories;
create policy "Users can delete own reminder_categories"
  on public.reminder_categories
  for delete
  to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can select own reminder_rules" on public.reminder_rules;
create policy "Users can select own reminder_rules"
  on public.reminder_rules
  for select
  to authenticated
  using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert own reminder_rules" on public.reminder_rules;
create policy "Users can insert own reminder_rules"
  on public.reminder_rules
  for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update own reminder_rules" on public.reminder_rules;
create policy "Users can update own reminder_rules"
  on public.reminder_rules
  for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "Users can delete own reminder_rules" on public.reminder_rules;
create policy "Users can delete own reminder_rules"
  on public.reminder_rules
  for delete
  to authenticated
  using ((select auth.uid()) = user_id);

create or replace function public.sync_phase6_row_state(
  table_name text,
  owner_user_id uuid,
  record_id uuid
)
returns jsonb
language plpgsql
volatile
as $$
declare
  state jsonb;
begin
  if table_name not in (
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
  ) then
    return null;
  end if;

  execute format(
    'select jsonb_build_object(
       ''serverVersion'', r.version,
       ''serverUpdatedAt'', r.updated_at,
       ''serverPayloadJson'', to_jsonb(r) - ''user_id''
     )
     from public.%I r
     where r.id = $1 and r.user_id = $2',
    table_name
  )
  into state
  using record_id, owner_user_id;

  return state;
end;
$$;

comment on function public.sync_push_v1(jsonb) is
  'Backend Phase 9H push sync RPC contract includes reminder_categories and reminder_rules. reminder_rules payloads must use category_remote_id/reminder_category_remote_id, not category_local_id, for cloud relationships.';

comment on function public.sync_pull_v1(jsonb) is
  'Backend Phase 9H pull sync RPC contract includes reminder_categories and reminder_rules ordered after reminder_categories so local restore can resolve category_remote_id.';

comment on function public.sync_bootstrap_restore_v1("deviceId" text, "schemaVersion" integer) is
  'Backend Phase 9H bootstrap restore contract includes reminder_categories before reminder_rules so Android alarms can be rescheduled after local restore.';

revoke all on function public.sync_phase6_row_state(text, uuid, uuid) from public;
