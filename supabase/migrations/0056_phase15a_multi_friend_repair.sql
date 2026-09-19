-- Migration 0056: Phase 15A Multi-Friend Repair
-- Replaces single-friend assumed logic with full multi-friend support
-- while maintaining backward compatibility with legacy frontends.

create or replace function public.get_partner_status()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
  accepted_friends jsonb;
  incoming_requests jsonb;
  outgoing_requests jsonb;
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for get_partner_status.' using errcode = '28000';
  end if;

  select coalesce(jsonb_agg(
    jsonb_build_object(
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
    order by connections.accepted_at desc nulls last, connections.updated_at desc
  ), '[]'::jsonb)
  into accepted_friends
  from public.partner_connections as connections
  join auth.users as partner_users
    on partner_users.id = case
      when connections.requester_id = caller_user_id then connections.receiver_id
      else connections.requester_id
    end
  left join public.user_profiles as partner_profiles
    on partner_profiles.id = partner_users.id
  where connections.status = 'accepted'
    and (connections.requester_id = caller_user_id or connections.receiver_id = caller_user_id);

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
    'accepted', case when jsonb_array_length(accepted_friends) > 0 then accepted_friends->0 else null end,
    'accepted_friends', accepted_friends,
    'incoming_pending', incoming_requests,
    'outgoing_pending', outgoing_requests
  );
end;
$$;

comment on function public.get_partner_status() is
  'Returns all accepted partner connections plus incoming and outgoing pending requests with safe basic identity fields only. Preserves legacy "accepted" key for old frontends.';

-- PostgreSQL cannot change a function's OUT/table return row type with
-- CREATE OR REPLACE. This exact RPC may already exist on a hosted project
-- from a pre-migration/manual rollout with an older return shape.
--
-- Drop only the exact input signature first (intentionally NO CASCADE), so
-- unexpected database dependencies fail safely instead of being removed.
drop function if exists public.get_partner_stats_snapshot_for_user(uuid, text, date);

create or replace function public.get_partner_stats_snapshot_for_user(
  friend_user_id_input uuid,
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
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for get_partner_stats_snapshot_for_user.' using errcode = '28000';
  end if;

  if friend_user_id_input is null then
    raise exception 'friend_user_id_input is required.' using errcode = '22023';
  end if;

  if normalized_period is null or normalized_period not in ('today', 'week', 'month') then
    raise exception 'period_input must be one of today, week, or month.' using errcode = '22023';
  end if;

  if summary_date_input is null then
    raise exception 'summary_date_input is required.' using errcode = '22023';
  end if;

  if not exists (
    select 1
    from public.partner_connections as connections
    where connections.status = 'accepted'
      and (
        (connections.requester_id = caller_user_id and connections.receiver_id = friend_user_id_input)
        or
        (connections.receiver_id = caller_user_id and connections.requester_id = friend_user_id_input)
      )
  ) then
    raise exception 'No accepted partner connection found with this user.' using errcode = '42501';
  end if;

  return query
  select
    friend_user_id_input,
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
  where snapshots.user_id = friend_user_id_input
    and snapshots.period = normalized_period
    and snapshots.summary_date = summary_date_input
  order by snapshots.updated_at desc
  limit 1;
end;
$$;

comment on function public.get_partner_stats_snapshot_for_user(uuid, text, date) is
  'Fetches a specific accepted partners sanitized summary snapshot only. Validates connection before querying.';

-- The legacy two-argument snapshot RPC can also exist with an older
-- RETURNS TABLE row shape. PostgreSQL cannot change OUT columns through
-- CREATE OR REPLACE, so replace this exact signature explicitly as well.
-- Intentionally NO CASCADE: unexpected dependencies must fail safely.
drop function if exists public.get_partner_stats_snapshot(text, date);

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
  latest_friend_id uuid;
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for get_partner_stats_snapshot.' using errcode = '28000';
  end if;

  select case
    when connections.requester_id = caller_user_id then connections.receiver_id
    else connections.requester_id
  end
  into latest_friend_id
  from public.partner_connections as connections
  where connections.status = 'accepted'
    and (connections.requester_id = caller_user_id or connections.receiver_id = caller_user_id)
  order by connections.accepted_at desc nulls last, connections.updated_at desc
  limit 1;

  if latest_friend_id is null then
    raise exception 'No accepted partner connection found for current user.' using errcode = '42501';
  end if;

  return query select * from public.get_partner_stats_snapshot_for_user(latest_friend_id, period_input, summary_date_input);
end;
$$;

comment on function public.get_partner_stats_snapshot(text, date) is
  'Legacy fallback wrapper. Selects the most recently accepted friend and delegates to get_partner_stats_snapshot_for_user.';

revoke all on function public.get_partner_status() from public;
revoke all on function public.get_partner_stats_snapshot_for_user(uuid, text, date) from public;
revoke all on function public.get_partner_stats_snapshot(text, date) from public;

grant execute on function public.get_partner_status() to authenticated;
grant execute on function public.get_partner_stats_snapshot_for_user(uuid, text, date) to authenticated;
grant execute on function public.get_partner_stats_snapshot(text, date) to authenticated;
