-- Amal challenge: owner's admin view and fraud checks (the owner, 2026-12-11).
--
-- The Effy Tech admin panel (effytechbd.com/admin/amal-tracker/challenge)
-- reads these functions from its server with the service role key, like
-- 0073's admin_stats. Nobody else can run them.
--
-- What changes:
--   challenge_report_log: one row per report_challenge_day call, kept for
--     good: what the phone sent, what counted after the rules, which keys
--     were cut (above max) or dropped (not a challenge dhikr), whether the
--     day was ignored (before counts_from), and when it arrived. Before
--     this, challenge_days kept only the latest counts of a day, so a cut
--     (three Quls 18 -> 6) or the times of the reports were lost.
--   challenge_participants.excluded_at / excluded_reason: the owner can
--     take a person off the leaderboard. They still report (and are still
--     logged); they see their own row, nobody else sees them, and the
--     ranks of the others close up. Taking it back puts them back.
--   report_challenge_day: 0081's body plus the log insert.
--   challenge_board_rows: 0081's body plus the excluded filter (all board
--     functions read it).
--   admin_challenge_overview(challenge_id), admin_challenge_person(
--     challenge_id, pid), admin_challenge_set_excluded(challenge_id, pid,
--     excluded, reason): service_role only.
--
-- People are named by their leaderboard name (public already) and the
-- account id of 0073 ("A-" + hash). No email. Device ids are random
-- install ids from the sync log.
-- Needs 0073 (admin_stats_pid) and 0081 (counts_from, rules). Nothing is
-- deleted; safe to run again.

begin;

do $$
begin
  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public' and table_name = 'challenges' and column_name = 'rules'
  ) then
    raise exception '0082 needs 0081 (challenges.rules) first';
  end if;
  if to_regprocedure('public.admin_stats_pid(uuid)') is null then
    raise exception '0082 needs 0073 (admin_stats_pid) first';
  end if;
end;
$$;

alter table public.challenge_participants
  add column if not exists excluded_at timestamptz,
  add column if not exists excluded_reason text;

create table if not exists public.challenge_report_log (
  id bigint generated always as identity primary key,
  challenge_id text not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  day date not null,
  sent jsonb not null default '{}'::jsonb,
  sent_complete boolean,
  counted jsonb,
  total bigint,
  complete boolean,
  cut jsonb not null default '{}'::jsonb,
  dropped jsonb not null default '{}'::jsonb,
  ignored boolean not null default false,
  client text,
  received_at timestamptz not null default now()
);

create index if not exists challenge_report_log_user_idx
  on public.challenge_report_log(challenge_id, user_id, received_at);
create index if not exists challenge_report_log_time_idx
  on public.challenge_report_log(challenge_id, received_at);

alter table public.challenge_report_log enable row level security;
-- No policies: no direct access through the API.
revoke all on table public.challenge_report_log from public, anon, authenticated;

-- The app's client header (supabase-flutter version), or null.
create or replace function public.challenge_request_client()
returns text
language plpgsql
stable
as $$
begin
  return left(
    nullif(current_setting('request.headers', true), '')::jsonb ->> 'x-client-info',
    120
  );
exception when others then
  return null;
end;
$$;

-- 0081's body; the log insert is new.
create or replace function public.report_challenge_day(
  p_challenge_id text,
  p_day date,
  p_counts jsonb,
  p_complete boolean
)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_user uuid := auth.uid();
  v_challenge public.challenges%rowtype;
  v_key text;
  v_value jsonb;
  v_ruled record;
  v_cut jsonb;
  v_dropped jsonb;
begin
  if v_user is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  select * into v_challenge from public.challenges where id = p_challenge_id;
  if not found then
    raise exception 'unknown challenge' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.challenge_participants
    where challenge_id = p_challenge_id and user_id = v_user
  ) then
    raise exception 'not joined' using errcode = '22023';
  end if;
  if p_day is null
     or p_day < v_challenge.starts_on
     or p_day > v_challenge.starts_on + v_challenge.days - 1
     or p_day > current_date + 1 then
    raise exception 'day out of range' using errcode = '22023';
  end if;
  -- A day before the counted days (old builds send 10-11 Dec): ignored.
  if p_day < public.challenge_first_day(v_challenge) then
    insert into public.challenge_report_log (
      challenge_id, user_id, day, sent, sent_complete, ignored, client
    ) values (
      p_challenge_id, v_user, p_day,
      case when jsonb_typeof(p_counts) = 'object'
           and (select count(*) from jsonb_object_keys(p_counts)) <= 20
        then p_counts else '{}'::jsonb end,
      p_complete, true, public.challenge_request_client()
    );
    return;
  end if;
  if p_counts is null or jsonb_typeof(p_counts) <> 'object' then
    raise exception 'counts must be an object' using errcode = '22023';
  end if;
  if (select count(*) from jsonb_object_keys(p_counts)) > 20 then
    raise exception 'too many counts' using errcode = '22023';
  end if;
  for v_key, v_value in select key, value from jsonb_each(p_counts) loop
    if jsonb_typeof(v_value) <> 'number' or char_length(v_key) > 40 then
      raise exception 'bad count' using errcode = '22023';
    end if;
  end loop;

  select * into v_ruled from public.challenge_apply_rules(v_challenge.rules, p_counts);

  select
    coalesce(jsonb_object_agg(e.key, e.value) filter (
      where v_challenge.rules ? e.key
        and (e.value #>> '{}')::numeric > (v_challenge.rules -> e.key ->> 'max')::numeric
    ), '{}'::jsonb),
    coalesce(jsonb_object_agg(e.key, e.value) filter (
      where v_challenge.rules is not null and not v_challenge.rules ? e.key
    ), '{}'::jsonb)
  into v_cut, v_dropped
  from jsonb_each(p_counts) e;

  insert into public.challenge_report_log (
    challenge_id, user_id, day, sent, sent_complete, counted, total,
    complete, cut, dropped, client
  ) values (
    p_challenge_id, v_user, p_day, p_counts, p_complete, v_ruled.counts,
    v_ruled.total, coalesce(v_ruled.complete, p_complete, false), v_cut,
    v_dropped, public.challenge_request_client()
  );

  insert into public.challenge_days as target (
    challenge_id, user_id, day, counts, total, complete, updated_at
  ) values (
    p_challenge_id, v_user, p_day, v_ruled.counts, v_ruled.total,
    coalesce(v_ruled.complete, p_complete, false), now()
  )
  on conflict (challenge_id, user_id, day) do update set
    counts = excluded.counts,
    total = excluded.total,
    complete = excluded.complete,
    updated_at = now();
end;
$$;

-- 0081's body; "excluded" people are left out except for themselves.
create or replace function public.challenge_board_rows(p_challenge_id text)
returns table (
  place bigint,
  rank bigint,
  handle text,
  days_complete bigint,
  total bigint,
  day_flags text,
  no_miss boolean,
  is_me boolean
)
language sql
stable
security definer
set search_path to 'public'
as $$
  with c as (
    select
      ch.id,
      ch.starts_on,
      ch.days,
      public.challenge_first_day(ch) as first_day,
      -- Counted days before today (Asia/Dhaka).
      greatest(0, least(
        ch.starts_on + ch.days,
        (now() at time zone 'Asia/Dhaka')::date
      ) - public.challenge_first_day(ch))::int as past_days
    from public.challenges ch
    where ch.id = p_challenge_id
  ),
  board as (
    select
      p.user_id,
      h.handle,
      count(d.day) filter (where d.complete) as days_complete,
      count(d.day) filter (
        where d.complete and d.day < c.first_day + c.past_days
      ) as past_complete,
      coalesce(sum(d.total), 0)::bigint as total,
      -- One character per day from starts_on (old builds expect 7); days
      -- before first_day are '0'.
      (
        select string_agg(
          case when c.starts_on + g.i >= c.first_day and exists (
            select 1 from public.challenge_days x
            where x.challenge_id = p.challenge_id
              and x.user_id = p.user_id
              and x.day = c.starts_on + g.i
              and x.complete
          ) then '1' else '0' end,
          '' order by g.i
        )
        from generate_series(0, c.days - 1) as g(i)
      ) as day_flags,
      c.past_days
    from c
    join public.challenge_participants p on p.challenge_id = c.id
    join public.challenge_handles h on h.user_id = p.user_id
    left join public.challenge_days d
      on d.challenge_id = p.challenge_id and d.user_id = p.user_id
     and d.day >= c.first_day
     and d.day < c.starts_on + c.days
    where auth.uid() is not null
      and (p.excluded_at is null or p.user_id = auth.uid())
    group by p.challenge_id, p.user_id, h.handle, c.starts_on, c.days,
      c.first_day, c.past_days
  )
  select
    row_number() over (order by days_complete desc, total desc, lower(handle)) as place,
    rank() over (order by days_complete desc, total desc) as rank,
    handle,
    days_complete,
    total,
    day_flags,
    past_complete >= past_days as no_miss,
    user_id = auth.uid() as is_me
  from board;
$$;

-- Everything about one challenge for the owner: the challenge, every
-- counted day, and every participant with the raw signals the panel turns
-- into fraud flags (the thresholds live in the panel).
create or replace function public.admin_challenge_overview(p_challenge_id text default null)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public'
as $$
declare
  v_tz constant text := 'Asia/Dhaka';
  v_ch public.challenges%rowtype;
  v_first date;
  v_last date;
  v_result jsonb;
begin
  if p_challenge_id is null then
    select * into v_ch from public.challenges order by starts_on desc, created_at desc limit 1;
  else
    select * into v_ch from public.challenges where id = p_challenge_id;
  end if;
  if not found then
    raise exception 'unknown challenge' using errcode = '22023';
  end if;
  v_first := public.challenge_first_day(v_ch);
  v_last := v_ch.starts_on + v_ch.days - 1;

  with
  part as (
    select p.user_id, p.joined_at, p.excluded_at, p.excluded_reason, h.handle,
      public.admin_stats_pid(p.user_id) as pid
    from public.challenge_participants p
    left join public.challenge_handles h on h.user_id = p.user_id
    where p.challenge_id = v_ch.id
  ),
  dd as (
    select d.* from public.challenge_days d
    where d.challenge_id = v_ch.id and d.day between v_first and v_last
  ),
  per_user_days as (
    select dd.user_id,
      count(*) as days_reported,
      count(*) filter (where dd.complete) as days_complete,
      coalesce(sum(dd.total), 0)::bigint as total,
      max(dd.updated_at) as last_day_update,
      jsonb_object_agg(dd.day::text, jsonb_build_object(
        'total', dd.total, 'complete', dd.complete, 'counts', dd.counts,
        'updated_at', dd.updated_at
      )) as days
    from dd group by dd.user_id
  ),
  per_user_keys as (
    select k.user_id, jsonb_object_agg(k.key, k.sum) as by_key
    from (
      select dd.user_id, e.key, sum((e.value #>> '{}')::numeric)::bigint as sum
      from dd cross join lateral jsonb_each(dd.counts) e
      group by dd.user_id, e.key
    ) k
    group by k.user_id
  ),
  rl as (
    select r.*,
      (r.received_at at time zone v_tz)::date as received_day
    from public.challenge_report_log r
    where r.challenge_id = v_ch.id
  ),
  -- Consecutive reports of the same day: how much each key grew and how
  -- fast (per minute; at least half a minute apart is assumed).
  steps as (
    select rl.user_id, rl.day, rl.received_at, e.key,
      (e.value #>> '{}')::numeric as v,
      lag((e.value #>> '{}')::numeric) over w as prev_v,
      lag(rl.received_at) over w as prev_at
    from rl cross join lateral jsonb_each(coalesce(rl.counted, '{}'::jsonb)) e
    where not rl.ignored
    window w as (partition by rl.user_id, rl.day, e.key order by rl.received_at, rl.id)
  ),
  jumps as (
    select s.user_id, s.key,
      s.v - coalesce(s.prev_v, 0) as jump,
      (s.v - s.prev_v) / greatest(extract(epoch from (s.received_at - s.prev_at)) / 60.0, 0.5) as rate,
      s.received_at, s.day
    from steps s
  ),
  per_user_jumps as (
    select j.user_id,
      (select jsonb_build_object('key', x.key, 'amount', x.jump, 'day', x.day, 'at', x.received_at)
         from jumps x where x.user_id = j.user_id
         order by x.jump desc nulls last limit 1) as max_jump,
      (select jsonb_build_object('key', x.key, 'per_min', round(x.rate, 1), 'day', x.day, 'at', x.received_at)
         from jumps x where x.user_id = j.user_id and x.rate is not null and x.rate > 0
         order by x.rate desc limit 1) as max_rate
    from (select distinct user_id from jumps) j
  ),
  per_user_reports as (
    select rl.user_id,
      count(*) as reports,
      count(*) filter (where rl.ignored) as ignored_reports,
      count(*) filter (where rl.cut <> '{}'::jsonb) as cut_reports,
      count(*) filter (where rl.dropped <> '{}'::jsonb) as dropped_reports,
      max(rl.received_at) as last_report_at,
      min(rl.received_at) as first_report_at,
      (select jsonb_object_agg(c.key, c.mx) from (
         select e.key, max((e.value #>> '{}')::numeric) as mx
         from rl r2 cross join lateral jsonb_each(r2.cut) e
         where r2.user_id = rl.user_id group by e.key) c) as cut_max,
      (select jsonb_object_agg(c.key, c.mx) from (
         select e.key, max((e.value #>> '{}')::numeric) as mx
         from rl r2 cross join lateral jsonb_each(r2.dropped) e
         where r2.user_id = rl.user_id group by e.key) c) as dropped_max,
      -- Reports that raised a day's total after that day had ended (Dhaka).
      count(*) filter (where not rl.ignored and rl.received_day > rl.day
        and rl.total > coalesce((
          select r3.total from rl r3
          where r3.user_id = rl.user_id and r3.day = rl.day and not r3.ignored
            and (r3.received_at, r3.id) < (rl.received_at, rl.id)
          order by r3.received_at desc, r3.id desc limit 1), 0)) as late_raises,
      greatest(0, max(rl.received_day - rl.day) filter (where not rl.ignored)) as max_days_late,
      array_agg(distinct rl.client) filter (where rl.client is not null) as clients
    from rl group by rl.user_id
  ),
  -- Phones (sync device ids) of participants since a month before the start.
  devs as (
    select distinct s.user_id, s.device_id
    from public.sync_operation_log s
    where s.user_id in (select user_id from part)
      and s.device_id is not null
      and s.processed_at >= v_ch.starts_on - 30
  ),
  dev_users as (
    select distinct s.device_id, s.user_id
    from public.sync_operation_log s
    where s.device_id in (select device_id from devs)
      and s.processed_at >= v_ch.starts_on - 30
  ),
  per_user_devs as (
    select d.user_id,
      count(distinct d.device_id) as devices,
      count(distinct du.user_id) filter (where du.user_id <> d.user_id) as other_accounts,
      coalesce(jsonb_agg(distinct coalesce(op.handle, public.admin_stats_pid(du.user_id)))
        filter (where du.user_id <> d.user_id), '[]'::jsonb) as shared_with
    from devs d
    left join dev_users du on du.device_id = d.device_id
    left join part op on op.user_id = du.user_id
    group by d.user_id
  ),
  people as (
    select jsonb_build_object(
      'pid', p.pid,
      'handle', p.handle,
      'joined_at', p.joined_at,
      'excluded_at', p.excluded_at,
      'excluded_reason', p.excluded_reason,
      'days_reported', coalesce(ud.days_reported, 0),
      'days_complete', coalesce(ud.days_complete, 0),
      'total', coalesce(ud.total, 0),
      'by_key', coalesce(uk.by_key, '{}'::jsonb),
      'days', coalesce(ud.days, '{}'::jsonb),
      'last_day_update', ud.last_day_update,
      'reports', coalesce(ur.reports, 0),
      'ignored_reports', coalesce(ur.ignored_reports, 0),
      'cut_reports', coalesce(ur.cut_reports, 0),
      'dropped_reports', coalesce(ur.dropped_reports, 0),
      'cut_max', coalesce(ur.cut_max, '{}'::jsonb),
      'dropped_max', coalesce(ur.dropped_max, '{}'::jsonb),
      'late_raises', coalesce(ur.late_raises, 0),
      'max_days_late', coalesce(ur.max_days_late, 0),
      'first_report_at', ur.first_report_at,
      'last_report_at', ur.last_report_at,
      'clients', coalesce(to_jsonb(ur.clients), '[]'::jsonb),
      'max_jump', uj.max_jump,
      'max_rate', uj.max_rate,
      'devices', coalesce(dv.devices, 0),
      'other_accounts', coalesce(dv.other_accounts, 0),
      'shared_with', coalesce(dv.shared_with, '[]'::jsonb)
    ) as row
    from part p
    left join per_user_days ud on ud.user_id = p.user_id
    left join per_user_keys uk on uk.user_id = p.user_id
    left join per_user_reports ur on ur.user_id = p.user_id
    left join per_user_jumps uj on uj.user_id = p.user_id
    left join per_user_devs dv on dv.user_id = p.user_id
  ),
  day_rows as (
    select jsonb_build_object(
      'day', g.day,
      'joined', (select count(*) from part where (joined_at at time zone v_tz)::date = g.day),
      'reporters', count(dd.user_id),
      'complete', count(dd.user_id) filter (where dd.complete),
      'total', coalesce(sum(dd.total), 0),
      'by_key', coalesce((
        select jsonb_object_agg(k.key, k.sum) from (
          select e.key, sum((e.value #>> '{}')::numeric)::bigint as sum
          from dd d2
          join part p2 on p2.user_id = d2.user_id and p2.excluded_at is null
          cross join lateral jsonb_each(d2.counts) e
          where d2.day = g.day group by e.key) k), '{}'::jsonb),
      'reports', (select count(*) from rl where rl.day = g.day)
    ) as row
    from (
      select ts::date as day
      from generate_series(v_first::timestamp, v_last::timestamp, interval '1 day') as ts
    ) g
    left join dd on dd.day = g.day
      and dd.user_id in (select user_id from part where excluded_at is null)
    group by g.day
    order by g.day
  )
  select jsonb_build_object(
    'challenge', jsonb_build_object(
      'id', v_ch.id,
      'starts_on', v_ch.starts_on,
      'days', v_ch.days,
      'counts_from', v_ch.counts_from,
      'first_day', v_first,
      'last_day', v_last,
      'rules', v_ch.rules
    ),
    'challenges', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'starts_on', c.starts_on)
        order by c.starts_on desc), '[]'::jsonb) from public.challenges c),
    'today', (now() at time zone v_tz)::date,
    'generated_at', now(),
    'log_since', (select min(received_at) from public.challenge_report_log),
    'days', (select coalesce(jsonb_agg(row order by row ->> 'day'), '[]'::jsonb) from day_rows),
    'people', (select coalesce(jsonb_agg(row), '[]'::jsonb) from people)
  ) into v_result;

  return v_result;
end;
$$;

-- One participant in full: saved days (also the ignored ones before
-- counts_from), every report, their dhikr cards and logs of the challenge
-- days, every sync push of those in the challenge days, and their phones.
create or replace function public.admin_challenge_person(p_challenge_id text, p_pid text)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public'
as $$
declare
  v_tz constant text := 'Asia/Dhaka';
  v_ch public.challenges%rowtype;
  v_user uuid;
  v_from date;
  v_last date;
  v_result jsonb;
begin
  select * into v_ch from public.challenges where id = p_challenge_id;
  if not found then
    raise exception 'unknown challenge' using errcode = '22023';
  end if;
  select p.user_id into v_user
  from public.challenge_participants p
  where p.challenge_id = v_ch.id and public.admin_stats_pid(p.user_id) = p_pid;
  if v_user is null then
    return null;
  end if;
  v_from := v_ch.starts_on;
  v_last := v_ch.starts_on + v_ch.days - 1;

  with
  logs as (
    select l.*, to_jsonb(l) as j
    from public.dhikr_logs l
    where l.user_id = v_user
      and l.local_date between v_from - 1 and v_last
  ),
  log_rows as (
    select jsonb_build_object(
      'id', l.id,
      'item_id', coalesce(l.j ->> 'tracker_item_remote_id', l.j ->> 'tracker_item_id',
                          l.j ->> 'dhikr_item_remote_id', l.j ->> 'dhikr_item_id'),
      'day', l.local_date,
      'count', l.count,
      'completed_count', l.j -> 'completed_count',
      'target_count', l.j -> 'target_count',
      'session_count', l.j -> 'session_count',
      'session_counts', l.j -> 'session_counts_json',
      'version', l.version,
      'server_version', l.j -> 'server_version',
      'device', left(l.source_device_id::text, 8),
      'created_at', l.created_at,
      'updated_at', l.updated_at,
      'logged_at', l.logged_at,
      'completed_at', l.j -> 'completed_at',
      'deleted_at', l.deleted_at
    ) as row
    from logs l
    order by l.local_date, l.created_at
  ),
  items as (
    select i.*, to_jsonb(i) as j
    from public.tracker_items i
    where i.user_id = v_user
      and (
        i.id::text in (select coalesce(l.j ->> 'tracker_item_remote_id', l.j ->> 'tracker_item_id',
                                       l.j ->> 'dhikr_item_remote_id', l.j ->> 'dhikr_item_id') from logs l)
        or i.metadata_json::text like '%challenge_key%'
      )
  ),
  item_rows as (
    select jsonb_build_object(
      'id', i.id,
      'title', i.title,
      'challenge_key', coalesce(
        i.metadata_json ->> 'challenge_key',
        substring(i.metadata_json::text from '"challenge_key\\?"\s*:\s*\\?"([a-z_]+)')),
      'target_count', i.target_count,
      'routine_slot', i.j -> 'routine_slot',
      'is_archived', i.j -> 'is_archived',
      'metadata', i.metadata_json,
      'version', i.version,
      'created_at', i.created_at,
      'updated_at', i.updated_at,
      'deleted_at', i.deleted_at
    ) as row
    from items i
    order by i.title
  ),
  push_rows as (
    select jsonb_build_object(
      'at', s.processed_at,
      'table', s.table_name,
      'record_id', s.record_id,
      'op', s.operation_type,
      'device', left(s.device_id::text, 8),
      'server_version', s.metadata_json -> 'serverVersion'
    ) as row
    from public.sync_operation_log s
    where s.user_id = v_user
      and s.table_name in ('dhikr_logs', 'tracker_items')
      and s.processed_at >= (v_from - 1)::timestamp at time zone v_tz
      and s.processed_at < (v_last + 3)::timestamp at time zone v_tz
    order by s.processed_at
    limit 3000
  ),
  my_devs as (
    select s.device_id, min(s.processed_at) as first_at, max(s.processed_at) as last_at,
      count(*) as ops
    from public.sync_operation_log s
    where s.user_id = v_user and s.device_id is not null
      and s.processed_at >= v_ch.starts_on - 30
    group by s.device_id
  ),
  dev_rows as (
    select jsonb_build_object(
      'device', left(d.device_id::text, 8),
      'first_at', d.first_at,
      'last_at', d.last_at,
      'ops', d.ops,
      'other_accounts', coalesce((
        select jsonb_agg(jsonb_build_object(
          'pid', public.admin_stats_pid(o.user_id),
          'handle', h.handle,
          'in_challenge', exists (select 1 from public.challenge_participants cp
            where cp.challenge_id = v_ch.id and cp.user_id = o.user_id)))
        from (select distinct s2.user_id from public.sync_operation_log s2
              where s2.device_id = d.device_id and s2.user_id <> v_user
                and s2.processed_at >= v_ch.starts_on - 30) o
        left join public.challenge_handles h on h.user_id = o.user_id
      ), '[]'::jsonb)
    ) as row
    from my_devs d
    order by d.last_at desc
  )
  select jsonb_build_object(
    'challenge', jsonb_build_object(
      'id', v_ch.id, 'starts_on', v_ch.starts_on, 'days', v_ch.days,
      'counts_from', v_ch.counts_from, 'first_day', public.challenge_first_day(v_ch),
      'last_day', v_last, 'rules', v_ch.rules
    ),
    'person', (
      select jsonb_build_object(
        'pid', p_pid, 'handle', h.handle, 'joined_at', p.joined_at,
        'excluded_at', p.excluded_at, 'excluded_reason', p.excluded_reason,
        'handle_set_at', h.created_at, 'handle_changed_at', h.updated_at
      )
      from public.challenge_participants p
      left join public.challenge_handles h on h.user_id = p.user_id
      where p.challenge_id = v_ch.id and p.user_id = v_user
    ),
    'days', coalesce((
      select jsonb_agg(jsonb_build_object(
        'day', d.day, 'counts', d.counts, 'total', d.total,
        'complete', d.complete, 'updated_at', d.updated_at,
        'counted', d.day between public.challenge_first_day(v_ch) and v_last
      ) order by d.day)
      from public.challenge_days d
      where d.challenge_id = v_ch.id and d.user_id = v_user
    ), '[]'::jsonb),
    'reports', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', r.id, 'day', r.day, 'at', r.received_at, 'sent', r.sent,
        'sent_complete', r.sent_complete, 'counted', r.counted, 'total', r.total,
        'complete', r.complete, 'cut', r.cut, 'dropped', r.dropped,
        'ignored', r.ignored, 'client', r.client
      ) order by r.received_at, r.id)
      from public.challenge_report_log r
      where r.challenge_id = v_ch.id and r.user_id = v_user
    ), '[]'::jsonb),
    'items', (select coalesce(jsonb_agg(row), '[]'::jsonb) from item_rows),
    'logs', (select coalesce(jsonb_agg(row), '[]'::jsonb) from log_rows),
    'pushes', (select coalesce(jsonb_agg(row), '[]'::jsonb) from push_rows),
    'devices', (select coalesce(jsonb_agg(row), '[]'::jsonb) from dev_rows),
    'log_since', (select min(received_at) from public.challenge_report_log)
  ) into v_result;

  return v_result;
end;
$$;

-- Take a person off the leaderboard (p_excluded true) or put them back.
create or replace function public.admin_challenge_set_excluded(
  p_challenge_id text,
  p_pid text,
  p_excluded boolean,
  p_reason text default null
)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_user uuid;
  v_at timestamptz;
begin
  select p.user_id into v_user
  from public.challenge_participants p
  where p.challenge_id = p_challenge_id and public.admin_stats_pid(p.user_id) = p_pid;
  if v_user is null then
    raise exception 'unknown participant' using errcode = '22023';
  end if;
  update public.challenge_participants
  set excluded_at = case when coalesce(p_excluded, false) then coalesce(excluded_at, now()) end,
      excluded_reason = case when coalesce(p_excluded, false)
        then nullif(left(btrim(coalesce(p_reason, '')), 300), '') end
  where challenge_id = p_challenge_id and user_id = v_user
  returning excluded_at into v_at;
  return jsonb_build_object('pid', p_pid, 'excluded_at', v_at);
end;
$$;

revoke all on function public.challenge_request_client() from public, anon, authenticated;
revoke all on function public.challenge_board_rows(text) from public, anon, authenticated;
revoke all on function public.admin_challenge_overview(text) from public, anon, authenticated;
revoke all on function public.admin_challenge_person(text, text) from public, anon, authenticated;
revoke all on function public.admin_challenge_set_excluded(text, text, boolean, text) from public, anon, authenticated;
grant execute on function public.admin_challenge_overview(text) to service_role;
grant execute on function public.admin_challenge_person(text, text) to service_role;
grant execute on function public.admin_challenge_set_excluded(text, text, boolean, text) to service_role;

commit;

-- Check (all true):
-- select to_regclass('public.challenge_report_log') is not null,
--   position('challenge_report_log' in pg_get_functiondef('public.report_challenge_day(text,date,jsonb,boolean)'::regprocedure)) > 0,
--   position('excluded_at' in pg_get_functiondef('public.challenge_board_rows(text)'::regprocedure)) > 0,
--   not has_function_privilege('authenticated', 'public.admin_challenge_overview(text)', 'execute'),
--   has_function_privilege('service_role', 'public.admin_challenge_overview(text)', 'execute');
