-- Migration 0086: Trusted Circle full access.
-- A user can let chosen friends (one or more) see their day in detail, not
-- only the summary snapshot. Each side decides only for its own data: when
-- sending a request, when accepting one, and later from the friend's access
-- sheet. Accepting a request is the consent for what the requester offered.
--
-- Nothing new is uploaded: the functions read the rows the app already syncs
-- (prayer_logs, daily_amal_logs, dhikr_logs, reading_logs, kaza_*,
-- plan_blocks, block_day_statuses, goals, plan_tasks, focus_sessions,
-- reflection_logs). Every field a friend gets is listed by name below.
-- Never shared, whatever the scopes say: self-correction / gunah entries,
-- muhasabah notes and texts, any free-text note, extra_private_note,
-- metadata_json, source_device_id, locations, settings, lock codes.
--
-- A friend with no grant row sees the summary snapshot, as before. A grant
-- row is either 'full' (day details, per scope) or 'none' (the friend stays
-- connected but sees nothing, not even the summary). An expired full grant
-- falls back to the summary by itself.
--
-- Tables are reached only through the functions below (RLS on, no grants).
-- The old partner RPCs stay for older app versions.

create table if not exists public.partner_access_grants (
  id uuid primary key default gen_random_uuid(),
  connection_id uuid not null references public.partner_connections(id) on delete cascade,
  owner_id uuid not null references auth.users(id) on delete cascade,
  viewer_id uuid not null references auth.users(id) on delete cascade,
  level text not null,
  scopes text[] not null default '{}',
  -- First day the viewer may open; null = every earlier day too.
  share_from date null,
  expires_at timestamptz null,
  status text not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  activated_at timestamptz null,
  revoked_at timestamptz null,
  last_viewed_at timestamptz null,
  constraint partner_access_grants_level_check check (level in ('full', 'none')),
  constraint partner_access_grants_status_check check (status in ('pending', 'active', 'revoked')),
  constraint partner_access_grants_not_self_check check (owner_id <> viewer_id),
  constraint partner_access_grants_scopes_check check (
    scopes <@ array['prayer', 'jamaat', 'sunnah', 'amal', 'dhikr', 'reading',
                    'kaza', 'routine', 'goals', 'mood']::text[]
  ),
  constraint partner_access_grants_pair_unique unique (owner_id, viewer_id)
);

comment on table public.partner_access_grants is
  'What one user (owner) lets one connected friend (viewer) see beyond the summary. level full = day details for the listed scopes, none = nothing at all. No row = summary only.';

create index if not exists partner_access_grants_viewer_idx on public.partner_access_grants(viewer_id, status);
create index if not exists partner_access_grants_connection_idx on public.partner_access_grants(connection_id);

drop trigger if exists set_partner_access_grants_updated_at on public.partner_access_grants;
create trigger set_partner_access_grants_updated_at
before update on public.partner_access_grants
for each row
execute function public.set_updated_at();

-- Owner-side history: changes and the viewer's opens, last 30 days only.
create table if not exists public.partner_access_log (
  id bigint generated always as identity primary key,
  owner_id uuid not null references auth.users(id) on delete cascade,
  viewer_id uuid not null references auth.users(id) on delete cascade,
  kind text not null,
  day_from date null,
  day_to date null,
  level text null,
  scopes text[] null,
  at timestamptz not null default now(),
  constraint partner_access_log_kind_check check (kind in ('granted', 'changed', 'summary', 'blocked', 'viewed'))
);

comment on table public.partner_access_log is
  'When a viewer opened which day or range of an owner''s data, and when the owner changed the access. Only times and dates, kept 30 days.';

create index if not exists partner_access_log_owner_viewer_idx on public.partner_access_log(owner_id, viewer_id, at desc);

alter table public.partner_access_grants enable row level security;
alter table public.partner_access_log enable row level security;
revoke all on public.partner_access_grants from anon, authenticated;
revoke all on public.partner_access_log from anon, authenticated;

--------------------------------------------------------------------------------
-- Internal helpers
--------------------------------------------------------------------------------

-- Scope list from the app: known values only, no repeats; jamaat and sunnah
-- need the prayer rows, so they bring prayer with them.
create or replace function public.partner_access_clean_scopes(p_scopes jsonb)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  result text[];
begin
  if p_scopes is null or jsonb_typeof(p_scopes) <> 'array' then
    return '{}'::text[];
  end if;
  select coalesce(array_agg(distinct value order by value), '{}'::text[])
  into result
  from jsonb_array_elements_text(p_scopes) as value
  where value in ('prayer', 'jamaat', 'sunnah', 'amal', 'dhikr', 'reading',
                  'kaza', 'routine', 'goals', 'mood');
  if ('jamaat' = any(result) or 'sunnah' = any(result)) and not ('prayer' = any(result)) then
    result := array_append(result, 'prayer');
  end if;
  return result;
end;
$$;

-- The other side of an accepted (or, with p_allow_pending, pending)
-- connection the caller belongs to.
create or replace function public.partner_access_other_side(
  p_connection_id uuid,
  p_caller uuid,
  p_allow_pending boolean
)
returns uuid
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  conn public.partner_connections%rowtype;
begin
  select * into conn
  from public.partner_connections c
  where c.id = p_connection_id
    and (c.requester_id = p_caller or c.receiver_id = p_caller);
  if not found then
    return null;
  end if;
  if conn.status = 'accepted' or (p_allow_pending and conn.status = 'pending') then
    return case when conn.requester_id = p_caller then conn.receiver_id else conn.requester_id end;
  end if;
  return null;
end;
$$;

-- Writes the owner's grant for one viewer. level summary removes it.
create or replace function public.partner_access_write(
  p_connection_id uuid,
  p_owner uuid,
  p_viewer uuid,
  p_level text,
  p_scopes jsonb,
  p_share_from date,
  p_expires_at timestamptz,
  p_status text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_level text := lower(btrim(coalesce(p_level, 'summary')));
  v_scopes text[] := public.partner_access_clean_scopes(p_scopes);
  v_existing public.partner_access_grants%rowtype;
  v_kind text;
begin
  if v_level not in ('summary', 'full', 'none') then
    raise exception 'p_level must be summary, full or none.' using errcode = '22023';
  end if;
  if v_level = 'full' and coalesce(array_length(v_scopes, 1), 0) = 0 then
    raise exception 'Full access needs at least one part.' using errcode = '22023';
  end if;
  if p_expires_at is not null and p_expires_at <= now() then
    raise exception 'p_expires_at must be in the future.' using errcode = '22023';
  end if;

  select * into v_existing
  from public.partner_access_grants g
  where g.owner_id = p_owner and g.viewer_id = p_viewer
  for update;

  if v_level = 'summary' then
    if found and v_existing.status <> 'revoked' then
      update public.partner_access_grants g
      set status = 'revoked', revoked_at = now()
      where g.id = v_existing.id;
      if v_existing.status = 'active' then
        insert into public.partner_access_log (owner_id, viewer_id, kind)
        values (p_owner, p_viewer, 'summary');
      end if;
    end if;
    return;
  end if;

  v_kind := case
    when v_level = 'none' then 'blocked'
    when found and v_existing.status = 'active' and v_existing.level = 'full' then 'changed'
    else 'granted'
  end;

  insert into public.partner_access_grants as g (
    connection_id, owner_id, viewer_id, level, scopes, share_from, expires_at,
    status, activated_at, revoked_at
  )
  values (
    p_connection_id, p_owner, p_viewer, v_level,
    case when v_level = 'full' then v_scopes else '{}'::text[] end,
    case when v_level = 'full' then p_share_from end,
    case when v_level = 'full' then p_expires_at end,
    p_status,
    case when p_status = 'active' then now() end,
    null
  )
  on conflict (owner_id, viewer_id) do update
  set connection_id = excluded.connection_id,
      level = excluded.level,
      scopes = excluded.scopes,
      share_from = excluded.share_from,
      expires_at = excluded.expires_at,
      status = excluded.status,
      activated_at = case
        when excluded.status = 'active' and g.status = 'active' then g.activated_at
        else excluded.activated_at
      end,
      revoked_at = null;

  if p_status = 'active' then
    insert into public.partner_access_log (owner_id, viewer_id, kind, level, scopes)
    values (p_owner, p_viewer, v_kind, v_level,
            case when v_level = 'full' then v_scopes end);
  end if;
end;
$$;

-- The active full grant the viewer holds from the owner, or none.
create or replace function public.partner_access_full_grant(p_owner uuid, p_viewer uuid)
returns public.partner_access_grants
language sql
stable
security definer
set search_path = ''
as $$
  select g.*
  from public.partner_access_grants g
  join public.partner_connections c on c.id = g.connection_id
  where g.owner_id = p_owner
    and g.viewer_id = p_viewer
    and g.level = 'full'
    and g.status = 'active'
    and (g.expires_at is null or g.expires_at > now())
    and c.status = 'accepted'
  limit 1;
$$;

--------------------------------------------------------------------------------
-- Connection changes keep the grants in step (old app versions too)
--------------------------------------------------------------------------------

create or replace function public.partner_access_follow_connection()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status = old.status then
    return new;
  end if;

  if new.status = 'accepted' then
    -- Accepting is the receiver's consent to what the requester offered.
    update public.partner_access_grants g
    set status = 'active', activated_at = now()
    where g.connection_id = new.id and g.status = 'pending';
    insert into public.partner_access_log (owner_id, viewer_id, kind, level, scopes)
    select g.owner_id, g.viewer_id, 'granted', g.level, g.scopes
    from public.partner_access_grants g
    where g.connection_id = new.id and g.status = 'active' and g.activated_at >= now() - interval '1 second';
  elsif new.status = 'pending' then
    -- A removed or declined pair asked again: earlier grants do not return.
    update public.partner_access_grants g
    set status = 'revoked', revoked_at = now()
    where g.connection_id = new.id and g.status = 'active';
  else
    update public.partner_access_grants g
    set status = 'revoked', revoked_at = now()
    where g.connection_id = new.id and g.status <> 'revoked';
  end if;
  return new;
end;
$$;

drop trigger if exists partner_access_follow_connection on public.partner_connections;
create trigger partner_access_follow_connection
after update of status on public.partner_connections
for each row
execute function public.partner_access_follow_connection();

--------------------------------------------------------------------------------
-- Requests with an access choice
--------------------------------------------------------------------------------

create or replace function public.send_partner_request_v2(
  p_receiver_email text,
  p_level text,
  p_scopes jsonb,
  p_share_from date,
  p_expires_at timestamptz
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
  v_connection_id uuid;
  v_status text;
  v_other uuid;
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for send_partner_request_v2.' using errcode = '28000';
  end if;

  select r.connection_id, r.status
  into v_connection_id, v_status
  from public.send_partner_request(p_receiver_email) as r
  limit 1;

  if v_connection_id is null then
    raise exception 'Partner request could not be created.' using errcode = 'P0001';
  end if;

  v_other := public.partner_access_other_side(v_connection_id, caller_user_id, true);
  if v_other is not null then
    perform public.partner_access_write(
      v_connection_id, caller_user_id, v_other, p_level, p_scopes,
      p_share_from, p_expires_at,
      case when v_status = 'accepted' then 'active' else 'pending' end
    );
  end if;

  return jsonb_build_object('connection_id', v_connection_id, 'status', v_status);
end;
$$;

comment on function public.send_partner_request_v2(text, text, jsonb, date, timestamptz) is
  'Sends a friend request (send_partner_request) together with what the requester lets the receiver see. The offer becomes active when the receiver accepts.';

create or replace function public.respond_partner_request_v2(
  p_connection_id uuid,
  p_accept boolean,
  p_level text,
  p_scopes jsonb,
  p_share_from date,
  p_expires_at timestamptz
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
  target public.partner_connections%rowtype;
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for respond_partner_request_v2.' using errcode = '28000';
  end if;
  if p_connection_id is null or p_accept is null then
    raise exception 'p_connection_id and p_accept are required.' using errcode = '22023';
  end if;

  select * into target
  from public.partner_connections c
  where c.id = p_connection_id and c.receiver_id = caller_user_id
  for update;

  if not found then
    raise exception 'Only the request receiver can respond to a partner request.' using errcode = '42501';
  end if;

  if target.status = 'pending' then
    update public.partner_connections c
    set status = case when p_accept then 'accepted' else 'declined' end,
        accepted_at = case when p_accept then now() else c.accepted_at end,
        updated_at = now()
    where c.id = target.id
    returning c.status into target.status;
  end if;

  if p_accept and target.status = 'accepted' then
    perform public.partner_access_write(
      target.id, caller_user_id, target.requester_id, p_level, p_scopes,
      p_share_from, p_expires_at, 'active'
    );
  end if;

  return jsonb_build_object('connection_id', target.id, 'status', target.status);
end;
$$;

comment on function public.respond_partner_request_v2(uuid, boolean, text, jsonb, date, timestamptz) is
  'Accepts or declines a friend request together with what the receiver lets the requester see. Accepting is the consent for what the requester offered.';

create or replace function public.set_partner_access(
  p_connection_id uuid,
  p_level text,
  p_scopes jsonb,
  p_share_from date,
  p_expires_at timestamptz
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
  v_other uuid;
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for set_partner_access.' using errcode = '28000';
  end if;
  v_other := public.partner_access_other_side(p_connection_id, caller_user_id, true);
  if v_other is null then
    raise exception 'No partner connection found for current user.' using errcode = '42501';
  end if;

  perform public.partner_access_write(
    p_connection_id, caller_user_id, v_other, p_level, p_scopes,
    p_share_from, p_expires_at,
    case when exists (
      select 1 from public.partner_connections c
      where c.id = p_connection_id and c.status = 'accepted'
    ) then 'active' else 'pending' end
  );

  return jsonb_build_object('connection_id', p_connection_id, 'level', lower(btrim(p_level)));
end;
$$;

comment on function public.set_partner_access(uuid, text, jsonb, date, timestamptz) is
  'The caller changes what one friend sees of the caller: summary, full (with scopes, start day, expiry) or none. Works at once.';

--------------------------------------------------------------------------------
-- Reading the access state
--------------------------------------------------------------------------------

create or replace function public.get_my_partner_access()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for get_my_partner_access.' using errcode = '28000';
  end if;

  return jsonb_build_object(
    -- What the caller shows each friend.
    'given', coalesce((
      select jsonb_agg(jsonb_build_object(
        'connection_id', g.connection_id,
        'user_id', g.viewer_id,
        'level', g.level,
        'scopes', to_jsonb(g.scopes),
        'share_from', g.share_from,
        'expires_at', g.expires_at,
        'status', g.status,
        'expired', g.expires_at is not null and g.expires_at <= now(),
        'activated_at', g.activated_at,
        'last_viewed_at', g.last_viewed_at
      ))
      from public.partner_access_grants g
      where g.owner_id = caller_user_id and g.status <> 'revoked'
    ), '[]'::jsonb),
    -- What each friend shows the caller (pending = offered in a request).
    'received', coalesce((
      select jsonb_agg(jsonb_build_object(
        'connection_id', g.connection_id,
        'user_id', g.owner_id,
        'level', g.level,
        'scopes', to_jsonb(g.scopes),
        'share_from', g.share_from,
        'expires_at', g.expires_at,
        'status', g.status,
        'expired', g.expires_at is not null and g.expires_at <= now(),
        'activated_at', g.activated_at
      ))
      from public.partner_access_grants g
      where g.viewer_id = caller_user_id and g.status <> 'revoked'
    ), '[]'::jsonb)
  );
end;
$$;

create or replace function public.get_partner_access_history(p_connection_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
  v_other uuid;
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for get_partner_access_history.' using errcode = '28000';
  end if;
  v_other := public.partner_access_other_side(p_connection_id, caller_user_id, true);
  if v_other is null then
    raise exception 'No partner connection found for current user.' using errcode = '42501';
  end if;

  delete from public.partner_access_log l
  where l.owner_id = caller_user_id and l.at < now() - interval '30 days';

  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'kind', l.kind,
      'day_from', l.day_from,
      'day_to', l.day_to,
      'level', l.level,
      'scopes', to_jsonb(l.scopes),
      'at', l.at
    ) order by l.at desc)
    from (
      select * from public.partner_access_log x
      where x.owner_id = caller_user_id and x.viewer_id = v_other
      order by x.at desc
      limit 200
    ) l
  ), '[]'::jsonb);
end;
$$;

--------------------------------------------------------------------------------
-- The shared days themselves
--------------------------------------------------------------------------------

-- Days p_from..p_to (at most 31) of p_owner_id, as the caller may see them.
-- p_preview = true: the owner looks at their own days through the scopes of
-- their grant to p_viewer_preview (the "friend sees it like this" screen).
create or replace function public.get_shared_days(
  p_owner_id uuid,
  p_from date,
  p_to date,
  p_preview_viewer uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_user_id uuid := auth.uid();
  v_grant public.partner_access_grants%rowtype;
  v_scopes text[];
  v_owner uuid := p_owner_id;
  v_open_from date;
  v_result jsonb;
  v_days jsonb;
  v_last timestamptz;
begin
  if caller_user_id is null then
    raise exception 'Authentication is required for get_shared_days.' using errcode = '28000';
  end if;
  if p_owner_id is null or p_from is null or p_to is null or p_to < p_from then
    raise exception 'p_owner_id, p_from and p_to are required.' using errcode = '22023';
  end if;
  if p_to - p_from > 30 then
    raise exception 'At most 31 days at a time.' using errcode = '22023';
  end if;

  if p_preview_viewer is not null then
    if p_owner_id <> caller_user_id then
      raise exception 'Preview is only for your own days.' using errcode = '42501';
    end if;
    select * into v_grant
    from public.partner_access_grants g
    where g.owner_id = caller_user_id and g.viewer_id = p_preview_viewer
      and g.level = 'full' and g.status <> 'revoked';
    if not found then
      raise exception 'partner_full_access_not_granted' using errcode = '42501';
    end if;
  else
    v_grant := public.partner_access_full_grant(p_owner_id, caller_user_id);
    if v_grant.id is null then
      raise exception 'partner_full_access_not_granted' using errcode = '42501';
    end if;
  end if;

  v_scopes := v_grant.scopes;
  v_open_from := greatest(p_from, coalesce(v_grant.share_from, p_from));

  with
  dd as (
    select d::date as day from generate_series(p_from, p_to, interval '1 day') d
  ),
  pr as (
    select pl.local_date as day,
           jsonb_strip_nulls(jsonb_build_object(
             'key', pl.prayer_key,
             'fard', coalesce(nullif(pl.fard_status, ''), pl.status, 'not_marked'),
             'punctuality', nullif(pl.punctuality_status, ''),
             'is_jumuah', coalesce(pl.is_jumuah, false),
             'jumuah', case when coalesce(pl.is_jumuah, false) then nullif(pl.jumuah_status, '') end,
             'at', coalesce(pl.completed_at, pl.logged_at),
             'jamaat', case when 'jamaat' = any(v_scopes) then
                 coalesce(nullif(pl.jamaat_status, ''),
                          case when coalesce(pl.is_jamaah, false) then 'congregation' end)
               end,
             'sunnah_before', case when 'sunnah' = any(v_scopes) then nullif(pl.sunnah_before_status, '') end,
             'sunnah_after', case when 'sunnah' = any(v_scopes) then nullif(pl.sunnah_after_status, '') end,
             'witr', case when 'sunnah' = any(v_scopes) then nullif(pl.witr_status, '') end,
             'sunnah_before_rakat', case when 'sunnah' = any(v_scopes) then pl.sunnah_before_rakat end,
             'sunnah_after_rakat', case when 'sunnah' = any(v_scopes) then pl.sunnah_after_rakat end,
             'witr_rakat', case when 'sunnah' = any(v_scopes) then pl.witr_rakat end
           )) as row,
           pl.updated_at
    from public.prayer_logs pl
    where 'prayer' = any(v_scopes)
      and pl.user_id = v_owner and pl.deleted_at is null
      and pl.local_date between v_open_from and p_to
  ),
  -- The items that existed that day, done or not. Amal and routine habits
  -- live in tracker_items, dhikr in dhikr_items, reading in reading_items.
  items as (
    select t.id, t.title, t.section, t.target_value, t.unit, t.created_at, t.updated_at,
           coalesce(t.is_archived, false) as archived
    from public.tracker_items t
    where t.user_id = v_owner and t.deleted_at is null
      and t.section in ('daily_amal', 'habit')
    union all
    select d.id, d.title, 'dhikr', coalesce(d.target_value, d.target_count), d.unit,
           d.created_at, d.updated_at, coalesce(d.is_archived, false)
    from public.dhikr_items d
    where d.user_id = v_owner and d.deleted_at is null and 'dhikr' = any(v_scopes)
    union all
    select r.id, r.title, 'reading', coalesce(r.target_value, r.target_amount), r.unit,
           r.created_at, r.updated_at, coalesce(r.is_archived, false)
    from public.reading_items r
    where r.user_id = v_owner and r.deleted_at is null and 'reading' = any(v_scopes)
  ),
  am as (
    select dd.day, i.section,
           jsonb_strip_nulls(jsonb_build_object(
             'id', i.id,
             'title', coalesce(nullif(i.title, ''), l.metadata_json->>'title', '?'),
             'done', coalesce(l.is_completed, false)
                     or coalesce(i.target_value > 0 and coalesce(l.completed_value, 0) >= i.target_value, false),
             'value', l.completed_value,
             'target', i.target_value,
             'unit', nullif(i.unit, '')
           )) as row,
           greatest(i.updated_at, coalesce(l.updated_at, i.updated_at)) as updated_at
    from dd
    join items i on i.section in ('daily_amal', 'habit')
      and i.created_at::date <= dd.day
    left join public.daily_amal_logs l
      on l.user_id = v_owner and l.tracker_item_id = i.id
     and l.local_date = dd.day and l.deleted_at is null
    where dd.day >= v_open_from
      and ((i.section = 'daily_amal' and 'amal' = any(v_scopes))
           or (i.section = 'habit' and 'routine' = any(v_scopes)))
      and (not i.archived or l.id is not null)
  ),
  dh as (
    select dd.day,
           jsonb_strip_nulls(jsonb_build_object(
             'id', i.id,
             'title', coalesce(nullif(i.title, ''), l.metadata_json->>'title', '?'),
             'count', greatest(coalesce(l.count, 0), coalesce(l.completed_count, 0)),
             'target', coalesce(nullif(l.target_count, 0), i.target_value::integer)
           )) as row,
           greatest(i.updated_at, coalesce(l.updated_at, i.updated_at)) as updated_at
    from dd
    join items i on i.section = 'dhikr' and i.created_at::date <= dd.day
    left join public.dhikr_logs l
      on l.user_id = v_owner and l.dhikr_item_id = i.id
     and l.local_date = dd.day and l.deleted_at is null
    where 'dhikr' = any(v_scopes) and dd.day >= v_open_from
      and (not i.archived or l.id is not null)
  ),
  rd as (
    select dd.day,
           jsonb_strip_nulls(jsonb_build_object(
             'id', i.id,
             'title', coalesce(nullif(i.title, ''), nullif(l.source_name, ''), l.metadata_json->>'title', '?'),
             'value', greatest(coalesce(l.completed_value, 0), coalesce(l.amount, 0)),
             'target', coalesce(l.target_value, i.target_value),
             'unit', coalesce(nullif(l.unit, ''), nullif(i.unit, '')),
             'minutes', l.duration_minutes
           )) as row,
           greatest(i.updated_at, coalesce(l.updated_at, i.updated_at)) as updated_at
    from dd
    join items i on i.section = 'reading' and i.created_at::date <= dd.day
    left join public.reading_logs l
      on l.user_id = v_owner and i.id in (l.reading_item_id, l.tracker_item_id)
     and coalesce(l.local_date, l.log_date) = dd.day and l.deleted_at is null
    where 'reading' = any(v_scopes) and dd.day >= v_open_from
      and (not i.archived or l.id is not null)
  ),
  kz as (
    select coalesce(k.local_date, k.log_date) as day,
           jsonb_build_object('key', k.prayer_name, 'count', sum(greatest(coalesce(k.count, 0), 0))) as row,
           max(k.updated_at) as updated_at
    from public.kaza_logs k
    where 'kaza' = any(v_scopes)
      and k.user_id = v_owner and k.deleted_at is null and coalesce(k.count, 0) > 0
      and coalesce(k.local_date, k.log_date) between v_open_from and p_to
    group by 1, k.prayer_name
  ),
  bl as (
    select dd.day,
           jsonb_strip_nulls(jsonb_build_object(
             'id', b.id,
             'title', b.title,
             'category', b.category,
             'start_anchor', b.start_anchor,
             'start_minutes', b.start_minutes,
             'end_anchor', b.end_anchor,
             'end_minutes', b.end_minutes,
             'status', s.status
           )) as row,
           greatest(b.updated_at, coalesce(s.updated_at, b.updated_at)) as updated_at
    from dd
    join public.plan_blocks b
      on b.user_id = v_owner and b.deleted_at is null and not coalesce(b.is_archived, false)
     and b.builtin_key is null
     and (b.on_date = dd.day
          or (b.on_date is null
              and (b.weekdays_mask & (1 << ((extract(isodow from dd.day)::int) - 1))) <> 0))
    left join public.block_day_statuses s
      on s.user_id = v_owner and s.block_id = b.id and s.day = dd.day and s.deleted_at is null
    where 'routine' = any(v_scopes) and dd.day >= v_open_from
  ),
  tk as (
    select t.day,
           jsonb_strip_nulls(jsonb_build_object(
             'id', t.id,
             'title', t.title,
             'goal_id', t.goal_id,
             'done', t.done_at is not null,
             'estimate', t.estimate_minutes
           )) as row,
           t.updated_at
    from public.plan_tasks t
    where 'goals' = any(v_scopes)
      and t.user_id = v_owner and t.deleted_at is null
      and t.day between v_open_from and p_to
  ),
  fo as (
    select f.day,
           jsonb_build_object('category', f.category, 'minutes', round(sum(f.focus_seconds) / 60.0)) as row,
           max(f.updated_at) as updated_at
    from public.focus_sessions f
    where 'goals' = any(v_scopes)
      and f.user_id = v_owner and f.deleted_at is null
      and f.day between v_open_from and p_to
    group by f.day, f.category
  ),
  mo as (
    select distinct on (r.local_date) r.local_date as day,
           jsonb_strip_nulls(jsonb_build_object(
             'mood', nullif(r.mood, ''),
             'intention', nullif(r.tomorrow_intention, '')
           )) as row,
           r.updated_at
    from public.reflection_logs r
    where 'mood' = any(v_scopes)
      and r.user_id = v_owner and r.deleted_at is null
      and coalesce(r.reflection_type, 'daily_reflection') = 'daily_reflection'
      and r.local_date between v_open_from and p_to
      and (nullif(r.mood, '') is not null or nullif(r.tomorrow_intention, '') is not null)
    order by r.local_date, r.updated_at desc
  ),
  stamps as (
    select updated_at from pr union all select updated_at from am
    union all select updated_at from dh union all select updated_at from rd
    union all select updated_at from kz union all select updated_at from bl
    union all select updated_at from tk union all select updated_at from fo
    union all select updated_at from mo
  )
  select
    coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
      'date', dd.day,
      'locked', dd.day < v_open_from,
      'prayers', (select jsonb_agg(pr.row) from pr where pr.day = dd.day),
      'amal', (select jsonb_agg(am.row) from am where am.day = dd.day and am.section = 'daily_amal'),
      'habits', (select jsonb_agg(am.row) from am where am.day = dd.day and am.section = 'habit'),
      'dhikr', (select jsonb_agg(dh.row) from dh where dh.day = dd.day),
      'reading', (select jsonb_agg(rd.row) from rd where rd.day = dd.day),
      'kaza', (select jsonb_agg(kz.row) from kz where kz.day = dd.day),
      'blocks', (select jsonb_agg(bl.row) from bl where bl.day = dd.day),
      'tasks', (select jsonb_agg(tk.row) from tk where tk.day = dd.day),
      'focus', (select jsonb_agg(fo.row) from fo where fo.day = dd.day),
      'mood', (select mo.row from mo where mo.day = dd.day)
    )) order by dd.day), '[]'::jsonb),
    (select max(updated_at) from stamps)
  into v_days, v_last
  from dd;

  v_result := jsonb_strip_nulls(jsonb_build_object(
    'owner_id', v_owner,
    'scopes', to_jsonb(v_scopes),
    'share_from', v_grant.share_from,
    'expires_at', v_grant.expires_at,
    'last_update', v_last,
    -- The owner's own prayer settings decide what "congregation" means.
    'gender', case when 'prayer' = any(v_scopes) then (
      select s.value from public.app_settings s
      where s.user_id = v_owner and s.key = 'profile.gender' and s.deleted_at is null
        and s.value in ('male', 'female')
      order by s.updated_at desc limit 1) end,
    'jamaat_split', case when 'jamaat' = any(v_scopes) then exists (
      select 1 from public.app_settings s
      where s.user_id = v_owner and s.key = 'prayer.jamaat_split'
        and s.value = '1' and s.deleted_at is null) end,
    'kaza_balance', case when 'kaza' = any(v_scopes) then (
      select jsonb_agg(jsonb_build_object('key', k.prayer_name,
                                          'pending', greatest(coalesce(k.pending_count, 0), 0)))
      from public.kaza_trackers k
      where k.user_id = v_owner and k.deleted_at is null and coalesce(k.pending_count, 0) > 0) end,
    'goals', case when 'goals' = any(v_scopes) then (
      select jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
        'id', g.id,
        'title', g.title,
        'target_date', g.target_date,
        'done', g.completed_at is not null,
        'tasks_total', (select count(*) from public.plan_tasks t
                        where t.user_id = v_owner and t.goal_id = g.id and t.deleted_at is null),
        'tasks_done', (select count(*) from public.plan_tasks t
                       where t.user_id = v_owner and t.goal_id = g.id and t.deleted_at is null
                         and t.done_at is not null)
      )) order by g.sort_order)
      from public.goals g
      where g.user_id = v_owner and g.deleted_at is null and not coalesce(g.is_archived, false)) end,
    'days', v_days
  ));

  if p_preview_viewer is null then
    update public.partner_access_grants g
    set last_viewed_at = now()
    where g.id = v_grant.id;

    -- One history line per opened day or range; a second open within 30
    -- minutes only moves its time.
    update public.partner_access_log l
    set at = now()
    where l.id = (
      select x.id from public.partner_access_log x
      where x.owner_id = v_owner and x.viewer_id = caller_user_id and x.kind = 'viewed'
        and x.day_from = p_from and x.day_to = p_to and x.at > now() - interval '30 minutes'
      order by x.at desc limit 1
    );
    if not found then
      insert into public.partner_access_log (owner_id, viewer_id, kind, day_from, day_to)
      values (v_owner, caller_user_id, 'viewed', p_from, p_to);
    end if;
  end if;

  return v_result;
end;
$$;

comment on function public.get_shared_days(uuid, date, date, uuid) is
  'A friend''s days in detail, only the scopes the owner granted, only from the owner''s start day, at most 31 days. Logs the open for the owner''s history.';

--------------------------------------------------------------------------------
-- Summary snapshots respect "none" (the friend sees nothing)
--------------------------------------------------------------------------------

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

  if exists (
    select 1 from public.partner_access_grants g
    where g.owner_id = friend_user_id_input and g.viewer_id = caller_user_id
      and g.level = 'none' and g.status = 'active'
  ) then
    raise exception 'partner_access_blocked' using errcode = '42501';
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
  'Fetches a specific accepted partner''s sanitized summary snapshot, unless that partner set the caller''s access to none.';

--------------------------------------------------------------------------------
-- Grants
--------------------------------------------------------------------------------

revoke all on function public.partner_access_clean_scopes(jsonb) from public, anon, authenticated;
revoke all on function public.partner_access_other_side(uuid, uuid, boolean) from public, anon, authenticated;
revoke all on function public.partner_access_write(uuid, uuid, uuid, text, jsonb, date, timestamptz, text) from public, anon, authenticated;
revoke all on function public.partner_access_full_grant(uuid, uuid) from public, anon, authenticated;
revoke all on function public.partner_access_follow_connection() from public, anon, authenticated;

revoke all on function public.send_partner_request_v2(text, text, jsonb, date, timestamptz) from public, anon;
revoke all on function public.respond_partner_request_v2(uuid, boolean, text, jsonb, date, timestamptz) from public, anon;
revoke all on function public.set_partner_access(uuid, text, jsonb, date, timestamptz) from public, anon;
revoke all on function public.get_my_partner_access() from public, anon;
revoke all on function public.get_partner_access_history(uuid) from public, anon;
revoke all on function public.get_shared_days(uuid, date, date, uuid) from public, anon;
revoke all on function public.get_partner_stats_snapshot_for_user(uuid, text, date) from public, anon;

grant execute on function public.send_partner_request_v2(text, text, jsonb, date, timestamptz) to authenticated;
grant execute on function public.respond_partner_request_v2(uuid, boolean, text, jsonb, date, timestamptz) to authenticated;
grant execute on function public.set_partner_access(uuid, text, jsonb, date, timestamptz) to authenticated;
grant execute on function public.get_my_partner_access() to authenticated;
grant execute on function public.get_partner_access_history(uuid) to authenticated;
grant execute on function public.get_shared_days(uuid, date, date, uuid) to authenticated;
grant execute on function public.get_partner_stats_snapshot_for_user(uuid, text, date) to authenticated;
