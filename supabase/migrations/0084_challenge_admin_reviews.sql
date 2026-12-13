-- Amal challenge admin view: "looked at" marks, lighter overview (2026-12-13).
--
-- For the Effy Tech admin panel's Challenge page
-- (effytechbd.com/admin/amal-tracker/challenge), after its audit:
--
-- 1. New table public.challenge_admin_reviews: the owner can mark a
--    participant's warnings as looked at (when, which warning codes, a
--    short note). A separate table, not new columns on
--    challenge_participants, because participants can read their own
--    challenge_participants row in the app; nobody but the service key can
--    read this one (row level security on, no policies, no grants).
-- 2. New function public.admin_challenge_set_reviewed(challenge, pid,
--    reviewed, codes, note): sets or clears the mark. service_role only.
-- 3. public.admin_challenge_overview(text), as in 0083 with three changes:
--    each person also has reviewed_at, reviewed_codes and reviewed_note,
--    plus 'reviewed_supported': true at the top; the per-person and per-day
--    "by_key" sums are gone (nothing reads them; less work); 'log_since' is
--    the first report of this challenge, not of any challenge.
--
-- The admin page works before and after this file: without it there is
-- simply no "looked at" button. Needs 0082 and 0083. Nothing is deleted;
-- safe to run again.

begin;

do $$
begin
  if to_regclass('public.challenge_report_log') is null then
    raise exception '0084 needs 0082 (challenge_report_log) first';
  end if;
end;
$$;

create table if not exists public.challenge_admin_reviews (
  challenge_id text not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  reviewed_at timestamptz not null default now(),
  codes text[] not null default '{}',
  note text,
  primary key (challenge_id, user_id)
);

alter table public.challenge_admin_reviews enable row level security;
revoke all on table public.challenge_admin_reviews from public, anon, authenticated;
grant select, insert, update, delete on table public.challenge_admin_reviews to service_role;

create or replace function public.admin_challenge_set_reviewed(
  p_challenge_id text,
  p_pid text,
  p_reviewed boolean,
  p_codes text[] default null,
  p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_user uuid;
  v_at timestamptz;
  v_codes text[];
begin
  select p.user_id into v_user
  from public.challenge_participants p
  where p.challenge_id = p_challenge_id and public.admin_stats_pid(p.user_id) = p_pid;
  if v_user is null then
    raise exception 'unknown participant' using errcode = '22023';
  end if;

  if not coalesce(p_reviewed, false) then
    delete from public.challenge_admin_reviews
    where challenge_id = p_challenge_id and user_id = v_user;
    return jsonb_build_object('pid', p_pid, 'reviewed_at', null);
  end if;

  -- Only short warning codes (too_fast, shared_phone, ...), at most 20.
  select coalesce(array_agg(distinct c), '{}') into v_codes
  from (
    select c from unnest(coalesce(p_codes, '{}')) as c
    where c ~ '^[a-z_]{1,30}$'
    limit 20
  ) s;

  insert into public.challenge_admin_reviews as r (challenge_id, user_id, reviewed_at, codes, note)
  values (p_challenge_id, v_user, now(), v_codes, nullif(left(btrim(coalesce(p_note, '')), 300), ''))
  on conflict (challenge_id, user_id) do update
    set reviewed_at = excluded.reviewed_at, codes = excluded.codes, note = excluded.note
  returning r.reviewed_at into v_at;
  return jsonb_build_object('pid', p_pid, 'reviewed_at', v_at);
end;
$$;

create or replace function public.admin_challenge_overview(p_challenge_id text default null)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public'
set jit to off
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
      public.admin_stats_pid(p.user_id) as pid,
      rv.reviewed_at, rv.codes as reviewed_codes, rv.note as reviewed_note
    from public.challenge_participants p
    left join public.challenge_handles h on h.user_id = p.user_id
    left join public.challenge_admin_reviews rv on rv.challenge_id = p.challenge_id and rv.user_id = p.user_id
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
  -- Each user's biggest jump and fastest rate: the top values by a
  -- grouping, then the matching row by a join (no lookup per user).
  jump_tops as (
    select x.user_id,
      max(coalesce(x.jump, -1e18)) as top_jump,
      max(x.rate) filter (where x.rate > 0) as top_rate
    from jumps x group by x.user_id
  ),
  top_jump_rows as (
    select distinct on (x.user_id) x.user_id,
      jsonb_build_object('key', x.key, 'amount', x.jump, 'day', x.day, 'at', x.received_at) as max_jump
    from jumps x
    join jump_tops t on t.user_id = x.user_id and coalesce(x.jump, -1e18) = t.top_jump
    order by x.user_id
  ),
  top_rate_rows as (
    select distinct on (x.user_id) x.user_id,
      jsonb_build_object('key', x.key, 'per_min', round(x.rate, 1), 'day', x.day, 'at', x.received_at) as max_rate
    from jumps x
    join jump_tops t on t.user_id = x.user_id and x.rate = t.top_rate
    order by x.user_id
  ),
  per_user_jumps as (
    select t.user_id, tj.max_jump, tr.max_rate
    from jump_tops t
    left join top_jump_rows tj on tj.user_id = t.user_id
    left join top_rate_rows tr on tr.user_id = t.user_id
  ),
  -- Highest cut / dropped amount per key, per user (one grouping, no
  -- lookup per user).
  cut_keys as (
    select r.user_id, e.key, max((e.value #>> '{}')::numeric) as mx
    from rl r cross join lateral jsonb_each(r.cut) e
    group by r.user_id, e.key
  ),
  per_user_cut as (
    select user_id, jsonb_object_agg(key, mx) as cut_max from cut_keys group by user_id
  ),
  dropped_keys as (
    select r.user_id, e.key, max((e.value #>> '{}')::numeric) as mx
    from rl r cross join lateral jsonb_each(r.dropped) e
    group by r.user_id, e.key
  ),
  per_user_dropped as (
    select user_id, jsonb_object_agg(key, mx) as dropped_max from dropped_keys group by user_id
  ),
  -- Reports that raised a day's total after that day had ended (Dhaka):
  -- compared with the same user's previous counted report of that day,
  -- found with lag() instead of a search of the whole log per report.
  rl_ok as (
    select rl.user_id, rl.day, rl.received_day, rl.total,
      lag(rl.total) over (partition by rl.user_id, rl.day order by rl.received_at, rl.id) as prev_total
    from rl
    where not rl.ignored
  ),
  per_user_late as (
    select rl_ok.user_id,
      count(*) filter (where rl_ok.received_day > rl_ok.day
        and rl_ok.total > coalesce(rl_ok.prev_total, 0)) as late_raises
    from rl_ok group by rl_ok.user_id
  ),
  per_user_reports as (
    select rl.user_id,
      count(*) as reports,
      count(*) filter (where rl.ignored) as ignored_reports,
      count(*) filter (where rl.cut <> '{}'::jsonb) as cut_reports,
      count(*) filter (where rl.dropped <> '{}'::jsonb) as dropped_reports,
      max(rl.received_at) as last_report_at,
      min(rl.received_at) as first_report_at,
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
      'days', coalesce(ud.days, '{}'::jsonb),
      'last_day_update', ud.last_day_update,
      'reports', coalesce(ur.reports, 0),
      'ignored_reports', coalesce(ur.ignored_reports, 0),
      'cut_reports', coalesce(ur.cut_reports, 0),
      'dropped_reports', coalesce(ur.dropped_reports, 0),
      'cut_max', coalesce(uc.cut_max, '{}'::jsonb),
      'dropped_max', coalesce(udr.dropped_max, '{}'::jsonb),
      'late_raises', coalesce(ul.late_raises, 0),
      'max_days_late', coalesce(ur.max_days_late, 0),
      'first_report_at', ur.first_report_at,
      'last_report_at', ur.last_report_at,
      'clients', coalesce(to_jsonb(ur.clients), '[]'::jsonb),
      'max_jump', uj.max_jump,
      'max_rate', uj.max_rate,
      'devices', coalesce(dv.devices, 0),
      'other_accounts', coalesce(dv.other_accounts, 0),
      'shared_with', coalesce(dv.shared_with, '[]'::jsonb),
      'reviewed_at', p.reviewed_at,
      'reviewed_codes', coalesce(to_jsonb(p.reviewed_codes), '[]'::jsonb),
      'reviewed_note', p.reviewed_note
    ) as row
    from part p
    left join per_user_days ud on ud.user_id = p.user_id
    left join per_user_reports ur on ur.user_id = p.user_id
    left join per_user_jumps uj on uj.user_id = p.user_id
    left join per_user_cut uc on uc.user_id = p.user_id
    left join per_user_dropped udr on udr.user_id = p.user_id
    left join per_user_late ul on ul.user_id = p.user_id
    left join per_user_devs dv on dv.user_id = p.user_id
  ),
  day_rows as (
    select jsonb_build_object(
      'day', g.day,
      'joined', (select count(*) from part where (joined_at at time zone v_tz)::date = g.day),
      'reporters', count(dd.user_id),
      'complete', count(dd.user_id) filter (where dd.complete),
      'total', coalesce(sum(dd.total), 0),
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
    'log_since', (select min(received_at) from public.challenge_report_log where challenge_id = v_ch.id),
    'reviewed_supported', true,
    'days', (select coalesce(jsonb_agg(row order by row ->> 'day'), '[]'::jsonb) from day_rows),
    'people', (select coalesce(jsonb_agg(row), '[]'::jsonb) from people)
  ) into v_result;

  return v_result;
end;
$$;

revoke all on function public.admin_challenge_overview(text) from public, anon, authenticated;
revoke all on function public.admin_challenge_set_reviewed(text, text, boolean, text[], text) from public, anon, authenticated;
grant execute on function public.admin_challenge_overview(text) to service_role;
grant execute on function public.admin_challenge_set_reviewed(text, text, boolean, text[], text) to service_role;

commit;

-- Check (all true):
-- select to_regclass('public.challenge_admin_reviews') is not null,
--   (select relrowsecurity from pg_class where oid = 'public.challenge_admin_reviews'::regclass),
--   not has_table_privilege('authenticated', 'public.challenge_admin_reviews', 'select'),
--   position('reviewed_supported' in pg_get_functiondef('public.admin_challenge_overview(text)'::regprocedure)) > 0,
--   not has_function_privilege('authenticated', 'public.admin_challenge_set_reviewed(text,text,boolean,text[],text)', 'execute'),
--   has_function_privilege('service_role', 'public.admin_challenge_set_reviewed(text,text,boolean,text[],text)', 'execute');
