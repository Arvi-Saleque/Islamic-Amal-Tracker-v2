-- Migration 0053: Phase 15A Online Friend/Partner Stats Sharing MVP
-- This feature shares summary snapshots only. It does not expose raw personal
-- tracking tables, private notes, reflection content, sync metadata, or settings.

create table if not exists public.partner_connections (
  id uuid primary key default gen_random_uuid(),
  requester_id uuid not null references auth.users(id) on delete cascade,
  receiver_id uuid not null references auth.users(id) on delete cascade,
  status text not null,
  created_at timestamptz not null default now(),
  accepted_at timestamptz null,
  updated_at timestamptz not null default now(),
  user_low uuid generated always as (least(requester_id, receiver_id)) stored,
  user_high uuid generated always as (greatest(requester_id, receiver_id)) stored,
  constraint partner_connections_status_check check (status in ('pending', 'accepted', 'declined', 'blocked', 'removed')),
  constraint partner_connections_not_self_check check (requester_id <> receiver_id),
  constraint partner_connections_pair_unique unique (user_low, user_high)
);

comment on table public.partner_connections is
  'Two-user partner/friend connection state for online summary stats sharing. This table stores relationship metadata only, not raw logs or private notes.';
comment on column public.partner_connections.user_low is
  'Generated lower UUID used with user_high to prevent duplicate reversed partner requests.';
comment on column public.partner_connections.user_high is
  'Generated higher UUID used with user_low to prevent duplicate reversed partner requests.';

create index if not exists partner_connections_requester_id_idx on public.partner_connections(requester_id);
create index if not exists partner_connections_receiver_id_idx on public.partner_connections(receiver_id);
create index if not exists partner_connections_status_idx on public.partner_connections(status);
create index if not exists partner_connections_requester_status_idx on public.partner_connections(requester_id, status);
create index if not exists partner_connections_receiver_status_idx on public.partner_connections(receiver_id, status);

drop trigger if exists set_partner_connections_updated_at on public.partner_connections;
create trigger set_partner_connections_updated_at
before update on public.partner_connections
for each row
execute function public.set_updated_at();

create table if not exists public.partner_stats_snapshots (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  period text not null,
  summary_date date not null,
  payload_json jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint partner_stats_snapshots_period_check check (period in ('today', 'week', 'month')),
  constraint partner_stats_snapshots_user_period_date_unique unique (user_id, period, summary_date)
);

comment on table public.partner_stats_snapshots is
  'Shareable partner stats are snapshot-only summaries uploaded by the owning user. Raw prayer, amal, dhikr, reading, reflection, reminder, settings, sync, location, token, device, and note data must not be stored here.';
comment on column public.partner_stats_snapshots.payload_json is
  'Sanitized shareable summary payload. Partner access is online-only through get_partner_stats_snapshot RPC, never through direct table SELECT.';

create index if not exists partner_stats_snapshots_user_id_idx on public.partner_stats_snapshots(user_id);
create index if not exists partner_stats_snapshots_user_period_date_idx on public.partner_stats_snapshots(user_id, period, summary_date);
create index if not exists partner_stats_snapshots_updated_at_idx on public.partner_stats_snapshots(updated_at);

drop trigger if exists set_partner_stats_snapshots_updated_at on public.partner_stats_snapshots;
create trigger set_partner_stats_snapshots_updated_at
before update on public.partner_stats_snapshots
for each row
execute function public.set_updated_at();

alter table public.partner_connections enable row level security;
alter table public.partner_stats_snapshots enable row level security;

revoke all on public.partner_connections from anon, authenticated;
grant select, insert on public.partner_connections to authenticated;

revoke all on public.partner_stats_snapshots from anon, authenticated;
grant select, insert, update, delete on public.partner_stats_snapshots to authenticated;

drop policy if exists "Users can select their own partner connections" on public.partner_connections;
create policy "Users can select their own partner connections"
on public.partner_connections
for select
to authenticated
using (
  (select auth.uid()) = requester_id
  or (select auth.uid()) = receiver_id
);

drop policy if exists "Users can insert outgoing partner requests" on public.partner_connections;
create policy "Users can insert outgoing partner requests"
on public.partner_connections
for insert
to authenticated
with check (
  (select auth.uid()) = requester_id
  and requester_id <> receiver_id
  and status = 'pending'
  and accepted_at is null
);

drop policy if exists "Users can update only their partner connections" on public.partner_connections;
create policy "Users can update only their partner connections"
on public.partner_connections
for update
to authenticated
using (
  (select auth.uid()) = requester_id
  or (select auth.uid()) = receiver_id
)
with check (
  (select auth.uid()) = requester_id
  or (select auth.uid()) = receiver_id
);

drop policy if exists "Users can select own partner stats snapshots" on public.partner_stats_snapshots;
create policy "Users can select own partner stats snapshots"
on public.partner_stats_snapshots
for select
to authenticated
using ((select auth.uid()) = user_id);

drop policy if exists "Users can insert own partner stats snapshots" on public.partner_stats_snapshots;
create policy "Users can insert own partner stats snapshots"
on public.partner_stats_snapshots
for insert
to authenticated
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can update own partner stats snapshots" on public.partner_stats_snapshots;
create policy "Users can update own partner stats snapshots"
on public.partner_stats_snapshots
for update
to authenticated
using ((select auth.uid()) = user_id)
with check ((select auth.uid()) = user_id);

drop policy if exists "Users can delete own partner stats snapshots" on public.partner_stats_snapshots;
create policy "Users can delete own partner stats snapshots"
on public.partner_stats_snapshots
for delete
to authenticated
using ((select auth.uid()) = user_id);

create or replace function public.partner_stats_payload_contains_sensitive_key(payload jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  with recursive walk(value) as (
    select payload
    union all
    select child.value
    from walk
    cross join lateral (
      select entry.value
      from jsonb_each(
        case when jsonb_typeof(walk.value) = 'object' then walk.value else '{}'::jsonb end
      ) as entry(key, value)
      union all
      select item.value
      from jsonb_array_elements(
        case when jsonb_typeof(walk.value) = 'array' then walk.value else '[]'::jsonb end
      ) as item(value)
    ) as child(value)
  )
  select exists (
    select 1
    from walk
    cross join lateral jsonb_object_keys(
      case when jsonb_typeof(walk.value) = 'object' then walk.value else '{}'::jsonb end
    ) as key_name(key)
    where lower(key_name.key) in (
      'reflection',
      'gunah',
      'private_notes',
      'auth',
      'token',
      'device_id',
      'sync_metadata',
      'location'
    )
  );
$$;

comment on function public.partner_stats_payload_contains_sensitive_key(jsonb) is
  'Internal validation helper for partner stats snapshots. Rejects sensitive keys anywhere in a JSON payload before sharing.';

create or replace function public.search_user_for_partner(email_input text)
returns table (
  user_id uuid,
  email text,
  display_name text
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
  normalized_email text := lower(btrim(email_input));
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for search_user_for_partner.' using errcode = '28000';
  end if;

  if normalized_email is null or normalized_email = '' then
    raise exception 'email_input is required.' using errcode = '22023';
  end if;

  return query
  select
    users.id as user_id,
    users.email::text as email,
    profiles.display_name::text as display_name
  from auth.users as users
  left join public.user_profiles as profiles
    on profiles.id = users.id
  where users.id <> caller_user_id
    and lower(users.email) = normalized_email
  order by users.created_at asc
  limit 1;
end;
$$;

comment on function public.search_user_for_partner(text) is
  'Finds one exact email match for partner requests and returns only safe identity fields: user_id, email, and optional display_name.';

create or replace function public.send_partner_request(receiver_email text)
returns table (
  connection_id uuid,
  status text
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  requester_user_id uuid := auth.uid();
  receiver_user_id uuid;
  normalized_email text := lower(btrim(receiver_email));
  existing_connection public.partner_connections%rowtype;
begin
  if requester_user_id is null then
    raise exception 'Authentication is required for send_partner_request.' using errcode = '28000';
  end if;

  if normalized_email is null or normalized_email = '' then
    raise exception 'receiver_email is required.' using errcode = '22023';
  end if;

  select users.id
  into receiver_user_id
  from auth.users as users
  where lower(users.email) = normalized_email
  order by users.created_at asc
  limit 1;

  if receiver_user_id is null then
    raise exception 'No user found for receiver_email.' using errcode = 'P0002';
  end if;

  if receiver_user_id = requester_user_id then
    raise exception 'Cannot send a partner request to yourself.' using errcode = '22023';
  end if;

  select *
  into existing_connection
  from public.partner_connections as connections
  where connections.user_low = least(requester_user_id, receiver_user_id)
    and connections.user_high = greatest(requester_user_id, receiver_user_id)
  for update;

  if found then
    if existing_connection.status in ('declined', 'removed') then
      update public.partner_connections as connections
      set requester_id = requester_user_id,
          receiver_id = receiver_user_id,
          status = 'pending',
          accepted_at = null,
          updated_at = now()
      where connections.id = existing_connection.id
      returning connections.id, connections.status
      into connection_id, status;
    else
      connection_id := existing_connection.id;
      status := existing_connection.status;
    end if;

    return next;
    return;
  end if;

  insert into public.partner_connections (requester_id, receiver_id, status)
  values (requester_user_id, receiver_user_id, 'pending')
  returning partner_connections.id, partner_connections.status
  into connection_id, status;

  return next;
exception
  when unique_violation then
    select connections.id, connections.status
    into connection_id, status
    from public.partner_connections as connections
    where connections.user_low = least(requester_user_id, receiver_user_id)
      and connections.user_high = greatest(requester_user_id, receiver_user_id)
    limit 1;

    if connection_id is null then
      raise;
    end if;

    return next;
end;
$$;

comment on function public.send_partner_request(text) is
  'Creates or reactivates a partner request by receiver email while preventing self-requests and duplicate reversed pairs.';

create or replace function public.respond_partner_request(connection_id uuid, accept boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
  target_connection public.partner_connections%rowtype;
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for respond_partner_request.' using errcode = '28000';
  end if;

  if connection_id is null then
    raise exception 'connection_id is required.' using errcode = '22023';
  end if;

  if accept is null then
    raise exception 'accept is required.' using errcode = '22023';
  end if;

  select *
  into target_connection
  from public.partner_connections as connections
  where connections.id = connection_id
    and connections.receiver_id = caller_user_id
  for update;

  if not found then
    raise exception 'Only the request receiver can respond to a partner request.' using errcode = '42501';
  end if;

  if target_connection.status <> 'pending' then
    return jsonb_build_object(
      'connection_id', target_connection.id,
      'status', target_connection.status
    );
  end if;

  update public.partner_connections as connections
  set status = case when accept then 'accepted' else 'declined' end,
      accepted_at = case when accept then now() else connections.accepted_at end,
      updated_at = now()
  where connections.id = target_connection.id
  returning connections.id, connections.status
  into target_connection.id, target_connection.status;

  return jsonb_build_object(
    'connection_id', target_connection.id,
    'status', target_connection.status
  );
end;
$$;

comment on function public.respond_partner_request(uuid, boolean) is
  'Lets only the receiver accept or decline an incoming pending partner request.';

create or replace function public.remove_partner_connection(connection_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
  removed_connection_id uuid;
  removed_status text;
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for remove_partner_connection.' using errcode = '28000';
  end if;

  if connection_id is null then
    raise exception 'connection_id is required.' using errcode = '22023';
  end if;

  update public.partner_connections as connections
  set status = 'removed',
      updated_at = now()
  where connections.id = connection_id
    and (connections.requester_id = caller_user_id or connections.receiver_id = caller_user_id)
  returning connections.id, connections.status
  into removed_connection_id, removed_status;

  if removed_connection_id is null then
    raise exception 'Partner connection not found for current user.' using errcode = '42501';
  end if;

  return jsonb_build_object(
    'connection_id', removed_connection_id,
    'status', removed_status
  );
end;
$$;

comment on function public.remove_partner_connection(uuid) is
  'Marks an existing partner connection as removed without deleting historical relationship metadata.';

create or replace function public.get_partner_status()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
  accepted_connection jsonb;
  incoming_requests jsonb;
  outgoing_requests jsonb;
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for get_partner_status.' using errcode = '28000';
  end if;

  select jsonb_build_object(
    'connection_id', connections.id,
    'status', connections.status,
    'requester_id', connections.requester_id,
    'receiver_id', connections.receiver_id,
    'created_at', connections.created_at,
    'accepted_at', connections.accepted_at,
    'updated_at', connections.updated_at,
    'partner', jsonb_build_object(
      'user_id', partner_users.id,
      'email', partner_users.email,
      'display_name', partner_profiles.display_name
    )
  )
  into accepted_connection
  from public.partner_connections as connections
  join auth.users as partner_users
    on partner_users.id = case
      when connections.requester_id = caller_user_id then connections.receiver_id
      else connections.requester_id
    end
  left join public.user_profiles as partner_profiles
    on partner_profiles.id = partner_users.id
  where connections.status = 'accepted'
    and (connections.requester_id = caller_user_id or connections.receiver_id = caller_user_id)
  order by connections.accepted_at desc nulls last, connections.updated_at desc
  limit 1;

  select coalesce(jsonb_agg(
    jsonb_build_object(
      'connection_id', connections.id,
      'status', connections.status,
      'requester_id', connections.requester_id,
      'receiver_id', connections.receiver_id,
      'created_at', connections.created_at,
      'updated_at', connections.updated_at,
      'requester', jsonb_build_object(
        'user_id', requester_users.id,
        'email', requester_users.email,
        'display_name', requester_profiles.display_name
      )
    )
    order by connections.created_at desc
  ), '[]'::jsonb)
  into incoming_requests
  from public.partner_connections as connections
  join auth.users as requester_users
    on requester_users.id = connections.requester_id
  left join public.user_profiles as requester_profiles
    on requester_profiles.id = requester_users.id
  where connections.receiver_id = caller_user_id
    and connections.status = 'pending';

  select coalesce(jsonb_agg(
    jsonb_build_object(
      'connection_id', connections.id,
      'status', connections.status,
      'requester_id', connections.requester_id,
      'receiver_id', connections.receiver_id,
      'created_at', connections.created_at,
      'updated_at', connections.updated_at,
      'receiver', jsonb_build_object(
        'user_id', receiver_users.id,
        'email', receiver_users.email,
        'display_name', receiver_profiles.display_name
      )
    )
    order by connections.created_at desc
  ), '[]'::jsonb)
  into outgoing_requests
  from public.partner_connections as connections
  join auth.users as receiver_users
    on receiver_users.id = connections.receiver_id
  left join public.user_profiles as receiver_profiles
    on receiver_profiles.id = receiver_users.id
  where connections.requester_id = caller_user_id
    and connections.status = 'pending';

  return jsonb_build_object(
    'accepted', accepted_connection,
    'incoming_pending', incoming_requests,
    'outgoing_pending', outgoing_requests
  );
end;
$$;

comment on function public.get_partner_status() is
  'Returns the current users accepted partner connection plus incoming and outgoing pending requests with safe basic identity fields only.';

create or replace function public.upsert_my_partner_stats_snapshot(
  period_input text,
  summary_date_input date,
  payload_input jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
  normalized_period text := lower(btrim(period_input));
  payload_size integer;
  snapshot_id uuid;
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for upsert_my_partner_stats_snapshot.' using errcode = '28000';
  end if;

  if normalized_period is null or normalized_period not in ('today', 'week', 'month') then
    raise exception 'period_input must be one of today, week, or month.' using errcode = '22023';
  end if;

  if summary_date_input is null then
    raise exception 'summary_date_input is required.' using errcode = '22023';
  end if;

  if payload_input is null or jsonb_typeof(payload_input) <> 'object' then
    raise exception 'payload_input must be a JSON object.' using errcode = '22023';
  end if;

  payload_size := octet_length(payload_input::text);
  if payload_size > 102400 then
    raise exception 'payload_input exceeds the 100KB partner snapshot limit.' using errcode = '22023';
  end if;

  if public.partner_stats_payload_contains_sensitive_key(payload_input) then
    raise exception 'payload_input contains sensitive keys that cannot be shared with a partner.' using errcode = '22023';
  end if;

  insert into public.partner_stats_snapshots (
    user_id,
    period,
    summary_date,
    payload_json,
    updated_at
  )
  values (
    caller_user_id,
    normalized_period,
    summary_date_input,
    payload_input,
    now()
  )
  on conflict (user_id, period, summary_date)
  do update set
    payload_json = excluded.payload_json,
    updated_at = now()
  returning id
  into snapshot_id;

  return jsonb_build_object(
    'success', true,
    'snapshot_id', snapshot_id,
    'period', normalized_period,
    'summary_date', summary_date_input
  );
end;
$$;

comment on function public.upsert_my_partner_stats_snapshot(text, date, jsonb) is
  'Uploads the current users sanitized shareable stats snapshot. This function rejects oversized payloads and sensitive keys.';

create or replace function public.get_partner_stats_snapshot(
  period_input text,
  summary_date_input date
)
returns table (
  partner_user_id uuid,
  partner_email text,
  partner_display_name text,
  period text,
  summary_date date,
  payload_json jsonb,
  updated_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
  normalized_period text := lower(btrim(period_input));
  accepted_connection public.partner_connections%rowtype;
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for get_partner_stats_snapshot.' using errcode = '28000';
  end if;

  if normalized_period is null or normalized_period not in ('today', 'week', 'month') then
    raise exception 'period_input must be one of today, week, or month.' using errcode = '22023';
  end if;

  if summary_date_input is null then
    raise exception 'summary_date_input is required.' using errcode = '22023';
  end if;

  select *
  into accepted_connection
  from public.partner_connections as connections
  where connections.status = 'accepted'
    and (connections.requester_id = caller_user_id or connections.receiver_id = caller_user_id)
  order by connections.accepted_at desc nulls last, connections.updated_at desc
  limit 1;

  if not found then
    raise exception 'No accepted partner connection found for current user.' using errcode = '42501';
  end if;

  partner_user_id := case
    when accepted_connection.requester_id = caller_user_id then accepted_connection.receiver_id
    else accepted_connection.requester_id
  end;

  return query
  select
    partner_user_id,
    users.email::text,
    profiles.display_name::text,
    snapshots.period,
    snapshots.summary_date,
    snapshots.payload_json,
    snapshots.updated_at
  from public.partner_stats_snapshots as snapshots
  join auth.users as users
    on users.id = snapshots.user_id
  left join public.user_profiles as profiles
    on profiles.id = users.id
  where snapshots.user_id = partner_user_id
    and snapshots.period = normalized_period
    and snapshots.summary_date = summary_date_input
  order by snapshots.updated_at desc
  limit 1;
end;
$$;

comment on function public.get_partner_stats_snapshot(text, date) is
  'Fetches an accepted partners sanitized summary snapshot only. It never reads or returns raw personal tracking logs, reflection content, private notes, reminders, settings, or sync metadata.';

revoke all on function public.partner_stats_payload_contains_sensitive_key(jsonb) from public;
revoke all on function public.search_user_for_partner(text) from public;
revoke all on function public.send_partner_request(text) from public;
revoke all on function public.respond_partner_request(uuid, boolean) from public;
revoke all on function public.remove_partner_connection(uuid) from public;
revoke all on function public.get_partner_status() from public;
revoke all on function public.upsert_my_partner_stats_snapshot(text, date, jsonb) from public;
revoke all on function public.get_partner_stats_snapshot(text, date) from public;

grant execute on function public.search_user_for_partner(text) to authenticated;
grant execute on function public.send_partner_request(text) to authenticated;
grant execute on function public.respond_partner_request(uuid, boolean) to authenticated;
grant execute on function public.remove_partner_connection(uuid) to authenticated;
grant execute on function public.get_partner_status() to authenticated;
grant execute on function public.upsert_my_partner_stats_snapshot(text, date, jsonb) to authenticated;
grant execute on function public.get_partner_stats_snapshot(text, date) to authenticated;
