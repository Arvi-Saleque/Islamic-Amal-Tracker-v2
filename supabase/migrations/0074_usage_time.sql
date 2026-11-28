-- Time in the app and brother/sister on the daily report (2.3.4,
-- user's decision 2026-11-28).
--
-- usage_daily gets two columns the 2.3.4 app sends with each day:
--   usage  {"opens": n, "seconds": n, "screens": {page: seconds},
--           "duas": {dua_id: {"t": title, "s": seconds, "n": opens}}}
--   gender "male" / "female" from the app's brother/sister question.
-- Still nothing personal: the install's random id, as before.
--
-- report_usage_daily keeps the same checks, takes the two new fields and a
-- bigger report (32 KB, for the dua list). admin_stats and
-- admin_stats_person (0073) are replaced with versions that also return the
-- time, pages and duas read; everything else they return is unchanged.

begin;

alter table public.usage_daily
  add column if not exists usage jsonb not null default '{}'::jsonb,
  add column if not exists gender text;

alter table public.usage_daily drop constraint if exists usage_daily_gender_check;
alter table public.usage_daily
  add constraint usage_daily_gender_check check (gender is null or gender in ('male', 'female'));

create or replace function public.report_usage_daily(report jsonb)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_install uuid;
  v_day date;
  v_gender text;
begin
  if report is null or jsonb_typeof(report) <> 'object' then
    raise exception 'report must be an object' using errcode = '22023';
  end if;
  if octet_length(report::text) > 32768 then
    raise exception 'report too large' using errcode = '22023';
  end if;

  begin
    v_install := (report->>'install_id')::uuid;
    v_day := (report->>'day')::date;
  exception when others then
    raise exception 'install_id and day are required' using errcode = '22023';
  end;
  if v_install is null or v_day is null then
    raise exception 'install_id and day are required' using errcode = '22023';
  end if;
  -- Past days only, a week back at most (with a day of time zone slack).
  if v_day > current_date or v_day < current_date - 9 then
    raise exception 'day out of range' using errcode = '22023';
  end if;

  v_gender := case when report->>'gender' in ('male', 'female') then report->>'gender' end;

  insert into public.usage_daily as target (
    install_id, day, app_version, locale, signed_in,
    prayers, amal, dhikr, reading, usage, gender, received_at
  ) values (
    v_install, v_day,
    left(report->>'app_version', 40),
    left(report->>'locale', 10),
    coalesce((report->>'signed_in')::boolean, false),
    case when jsonb_typeof(report->'prayers') = 'object' then report->'prayers' else '{}'::jsonb end,
    case when jsonb_typeof(report->'amal') = 'object' then report->'amal' else '{}'::jsonb end,
    case when jsonb_typeof(report->'dhikr') = 'object' then report->'dhikr' else '{}'::jsonb end,
    case when jsonb_typeof(report->'reading') = 'object' then report->'reading' else '{}'::jsonb end,
    case when jsonb_typeof(report->'usage') = 'object' then report->'usage' else '{}'::jsonb end,
    v_gender,
    now()
  )
  on conflict (install_id, day) do update set
    app_version = excluded.app_version,
    locale = excluded.locale,
    signed_in = excluded.signed_in,
    prayers = excluded.prayers,
    amal = excluded.amal,
    dhikr = excluded.dhikr,
    reading = excluded.reading,
    usage = excluded.usage,
    gender = excluded.gender,
    received_at = now();
end;
$$;

revoke all on function public.report_usage_daily(jsonb) from public;
grant execute on function public.report_usage_daily(jsonb) to anon, authenticated;

-- Everything for one period, grouped by day, week or month.
create or replace function public.admin_stats(
  p_from date,
  p_to date,
  p_bucket text default 'day'
)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public'
as $$
declare
  v_bucket text := case when p_bucket in ('day', 'week', 'month') then p_bucket else 'day' end;
  v_tz constant text := 'Asia/Dhaka';
  v_result jsonb;
begin
  if p_from is null or p_to is null or p_to < p_from then
    raise exception 'from and to are required, from <= to' using errcode = '22023';
  end if;
  if p_to - p_from > 800 then
    raise exception 'period too long' using errcode = '22023';
  end if;

  with
  gd as (
    select distinct on (user_id) user_id, value as gender
    from public.app_settings
    where key = 'profile.gender' and deleted_at is null
      and value in ('male', 'female')
    order by user_id, updated_at desc
  ),
  sp as (
    select distinct user_id
    from public.app_settings
    where key = 'prayer.jamaat_split' and value = '1' and deleted_at is null
  ),
  pr as (
    select pl.user_id, pl.local_date, pl.prayer_key,
           coalesce(gd.gender, 'unknown') as gender,
           coalesce(pl.jamaat_status, '') as jamaat,
           coalesce(pl.punctuality_status, '') as punct,
           coalesce(pl.sunnah_before_status, '') as sb,
           coalesce(pl.sunnah_after_status, '') as sa,
           coalesce(pl.witr_status, '') as wt,
           coalesce(pl.is_jumuah, false) as is_jumuah,
           coalesce(pl.jumuah_status, '') as js,
           (sp.user_id is not null) as split,
           coalesce(nullif(fard_status, ''), status) as status,
           (coalesce(jamaat_status, '') like 'congregation%' or coalesce(is_jamaah, false)) as is_jamaah,
           coalesce(completed_at, logged_at) as logged_at
    from public.prayer_logs pl
    left join gd on gd.user_id = pl.user_id
    left join sp on sp.user_id = pl.user_id
    where pl.deleted_at is null and pl.local_date between p_from and p_to
      and (coalesce(nullif(pl.fard_status, ''), pl.status, 'not_marked') <> 'not_marked'
           or (coalesce(pl.is_jumuah, false) and coalesce(pl.jumuah_status, 'not_marked') <> 'not_marked'))
  ),
  kt as (
    select user_id, prayer_name, greatest(coalesce(pending_count, 0), 0) as pending,
           greatest(coalesce(completed_count, 0), 0) as completed
    from public.kaza_trackers
    where deleted_at is null
  ),
  kl as (
    select user_id, prayer_name, coalesce(local_date, log_date) as local_date,
           greatest(coalesce(count, 0), 0) as n
    from public.kaza_logs
    where deleted_at is null and coalesce(count, 0) > 0
      and coalesce(local_date, log_date) between p_from and p_to
  ),
  am as (
    select l.user_id, l.local_date, coalesce(l.completed_at, l.logged_at) as logged_at,
           coalesce(nullif(i.title, ''), l.metadata_json->>'title', '?') as title
    from public.daily_amal_logs l
    left join public.tracker_items i on i.id = l.tracker_item_id
    where l.deleted_at is null and l.is_completed
      and l.local_date between p_from and p_to
  ),
  dh as (
    select l.user_id, l.local_date, coalesce(l.completed_at, l.logged_at) as logged_at,
           greatest(coalesce(l.count, 0), coalesce(l.completed_count, 0)) as n,
           coalesce(nullif(i.title, ''), nullif(t.title, ''), l.metadata_json->>'title', '?') as title
    from public.dhikr_logs l
    left join public.dhikr_items i on i.id = l.dhikr_item_id
    left join public.tracker_items t on t.id = l.tracker_item_id
    where l.deleted_at is null
      and greatest(coalesce(l.count, 0), coalesce(l.completed_count, 0)) > 0
      and l.local_date between p_from and p_to
  ),
  rd as (
    select l.user_id, l.local_date, coalesce(l.completed_at, l.logged_at) as logged_at,
           greatest(coalesce(l.completed_value, 0), coalesce(l.amount, 0))::numeric as n,
           coalesce(nullif(l.unit, ''), i.unit, t.unit) as unit,
           coalesce(nullif(i.title, ''), nullif(t.title, ''), nullif(l.source_name, ''), l.metadata_json->>'title', '?') as title
    from public.reading_logs l
    left join public.reading_items i on i.id = l.reading_item_id
    left join public.tracker_items t on t.id = l.tracker_item_id
    where l.deleted_at is null
      and greatest(coalesce(l.completed_value, 0), coalesce(l.amount, 0)) > 0
      and l.local_date between p_from and p_to
  ),
  rf as (
    select user_id, local_date
    from public.reflection_logs
    where deleted_at is null and local_date between p_from and p_to
  ),
  act as (
    select user_id, local_date from pr
    union select user_id, local_date from am
    union select user_id, local_date from dh
    union select user_id, local_date from rd
    union select user_id, local_date from rf
  ),
  ud as (
    select u.*,
           case when jsonb_typeof(u.usage->'seconds') = 'number' then (u.usage->>'seconds')::numeric else 0 end as seconds,
           case when jsonb_typeof(u.usage->'opens') = 'number' then (u.usage->>'opens')::numeric else 0 end as opens
    from public.usage_daily u where u.day between p_from and p_to
  ),
  acc as (
    select id, (created_at at time zone v_tz)::date as joined
    from auth.users
  ),
  buckets as (
    select distinct date_trunc(v_bucket, d)::date as b
    from generate_series(p_from::timestamp, p_to::timestamp, interval '1 day') d
  ),
  hr as (
    select 'prayer' as k, extract(hour from logged_at at time zone v_tz)::int as h
      from pr where status = 'prayed' and logged_at is not null
    union all
    select 'amal', extract(hour from logged_at at time zone v_tz)::int
      from am where logged_at is not null
    union all
    select 'dhikr', extract(hour from logged_at at time zone v_tz)::int
      from dh where logged_at is not null
    union all
    select 'reading', extract(hour from logged_at at time zone v_tz)::int
      from rd where logged_at is not null
  ),
  last_ud as (
    select distinct on (install_id) install_id, app_version, locale
    from ud
    order by install_id, day desc
  ),
  pp as (
    select user_id, count(distinct local_date) as days,
           min(local_date) as first_day, max(local_date) as last_day
    from act group by user_id
  ),
  pc as (select user_id, count(*) as n, count(*) filter (where is_jamaah) as j
         from pr where status = 'prayed' group by user_id),
  ac as (select user_id, count(*) as n from am group by user_id),
  dc as (select user_id, sum(n) as n from dh group by user_id),
  rc as (select user_id, sum(n) as n from rd group by user_id),
  fc as (select user_id, count(*) as n from rf group by user_id),
  ui as (
    select install_id,
           count(*) as days,
           max(day) as last_day,
           bool_or(signed_in) as signed_in,
           max(gender) as gender,
           sum(seconds) as seconds,
           sum(opens) as opens,
           sum(p) as prayers,
           sum(a) as amal,
           sum(z) as dhikr
    from (
      select install_id, day, signed_in, gender, seconds, opens,
             (select count(*) from jsonb_each(prayers) e
              where e.value->>'fard' = 'prayed') as p,
             (select coalesce(sum((e.value)::text::numeric), 0)
              from jsonb_each(amal) e where jsonb_typeof(e.value) = 'number') as a,
             (select coalesce(sum((e.value)::text::numeric), 0)
              from jsonb_each(dhikr) e where jsonb_typeof(e.value) = 'number') as z
      from ud
    ) x
    group by install_id
  )
  select jsonb_build_object(
    'range', jsonb_build_object('from', p_from, 'to', p_to, 'bucket', v_bucket),
    'summary', jsonb_build_object(
      'accounts_total', (select count(*) from acc),
      'accounts_new', (select count(*) from acc where joined between p_from and p_to),
      'accounts_active', (select count(distinct user_id) from act),
      'installs_total', (select count(distinct install_id) from public.usage_daily),
      'installs_active', (select count(distinct install_id) from ud),
      'installs_guest', (select count(*) from ui where not signed_in),
      'installs_male', (select count(*) from ui where gender = 'male'),
      'installs_female', (select count(*) from ui where gender = 'female'),
      'time_installs', (select count(distinct install_id) from ud where seconds > 0),
      'time_install_days', (select count(*) from ud where seconds > 0),
      'time_seconds', (select coalesce(sum(seconds), 0) from ud),
      'time_opens', (select coalesce(sum(opens), 0) from ud),
      'prayers_prayed', (select count(*) from pr where status = 'prayed'),
      'prayers_jamaah', (select count(*) from pr where status = 'prayed' and is_jamaah),
      'prayers_prayed_male', (select count(*) from pr where status = 'prayed' and gender = 'male'),
      'prayers_jamaah_male', (select count(*) from pr where status = 'prayed' and is_jamaah and gender = 'male'),
      'prayers_prayed_female', (select count(*) from pr where status = 'prayed' and gender = 'female'),
      'prayers_prayed_unknown', (select count(*) from pr where status = 'prayed' and gender = 'unknown'),
      'takbir_ula', (select count(*) from pr where status = 'prayed' and jamaat = 'congregation' and split),
      'masbuq', (select count(*) from pr where status = 'prayed' and jamaat = 'congregation_masbuq'),
      'jamaah_unsplit', (select count(*) from pr where status = 'prayed' and is_jamaah and not split and jamaat <> 'congregation_masbuq'),
      'alone_male', (select count(*) from pr where status = 'prayed' and gender = 'male' and not is_jamaah),
      'split_users', (select count(distinct user_id) from pr where split and gender = 'male'),
      'on_time', (select count(*) from pr where status = 'prayed' and punct = 'on_time'),
      'late', (select count(*) from pr where status = 'prayed' and punct = 'late_within_time'),
      'prayers_excused', (select count(*) from pr where status = 'excused'),
      'jumuah', (select count(*) from pr where is_jumuah and js = 'prayed_jumuah'),
      'kaza_users', (select count(distinct user_id) from kt where pending > 0 or completed > 0),
      'kaza_owing_users', (select count(distinct user_id) from kt where pending > 0),
      'kaza_pending', (select coalesce(sum(pending), 0) from kt),
      'kaza_completed', (select coalesce(sum(completed), 0) from kt),
      'kaza_made_up', (select coalesce(sum(n), 0) from kl),
      'kaza_made_up_users', (select count(distinct user_id) from kl),
      'accounts_male', (select count(*) from gd where gender = 'male'),
      'accounts_female', (select count(*) from gd where gender = 'female'),
      'active_male', (select count(distinct a.user_id) from act a join gd on gd.user_id = a.user_id and gd.gender = 'male'),
      'active_female', (select count(distinct a.user_id) from act a join gd on gd.user_id = a.user_id and gd.gender = 'female'),
      'prayers_kaza', (select count(*) from pr where status = 'kaza'),
      'prayers_missed', (select count(*) from pr where status = 'missed'),
      'amal_done', (select count(*) from am),
      'dhikr_total', (select coalesce(sum(n), 0) from dh),
      'reading_total', (select coalesce(sum(n), 0) from rd),
      'reflections', (select count(*) from rf)
    ),
    'series', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'bucket', bk.b,
        'accounts_new', (select count(*) from acc where date_trunc(v_bucket, joined::timestamp)::date = bk.b and joined between p_from and p_to),
        'accounts_active', (select count(distinct user_id) from act where date_trunc(v_bucket, local_date::timestamp)::date = bk.b),
        'installs_active', (select count(distinct install_id) from ud where date_trunc(v_bucket, day::timestamp)::date = bk.b),
        'prayers', (select count(*) from pr where status = 'prayed' and date_trunc(v_bucket, local_date::timestamp)::date = bk.b),
        'amal', (select count(*) from am where date_trunc(v_bucket, local_date::timestamp)::date = bk.b),
        'dhikr', (select coalesce(sum(n), 0) from dh where date_trunc(v_bucket, local_date::timestamp)::date = bk.b),
        'reading', (select coalesce(sum(n), 0) from rd where date_trunc(v_bucket, local_date::timestamp)::date = bk.b)
      ) order by bk.b), '[]'::jsonb)
      from buckets bk
    ),
    'time_series', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'bucket', bk.b,
        'installs', (select count(distinct install_id) from ud where seconds > 0 and date_trunc(v_bucket, day::timestamp)::date = bk.b),
        'avg_minutes', (select round(coalesce(avg(seconds), 0) / 60.0, 1) from ud where seconds > 0 and date_trunc(v_bucket, day::timestamp)::date = bk.b),
        'avg_opens', (select round(coalesce(avg(opens), 0), 1) from ud where seconds > 0 and date_trunc(v_bucket, day::timestamp)::date = bk.b)
      ) order by bk.b), '[]'::jsonb)
      from buckets bk
    ),
    'screens', (
      select coalesce(jsonb_agg(jsonb_build_object('name', name, 'seconds', total, 'installs', installs)
             order by total desc), '[]'::jsonb)
      from (
        select e.key as name, sum((e.value)::text::numeric) as total, count(distinct ud.install_id) as installs
        from ud, jsonb_each(case when jsonb_typeof(ud.usage->'screens') = 'object' then ud.usage->'screens' else '{}'::jsonb end) e
        where jsonb_typeof(e.value) = 'number'
        group by e.key
      ) t
    ),
    'duas_read', (
      select coalesce(jsonb_agg(jsonb_build_object('id', id, 'title', title, 'seconds', total, 'opens', opens, 'installs', installs)
             order by total desc), '[]'::jsonb)
      from (
        select e.key as id,
               max(e.value->>'t') as title,
               sum(case when jsonb_typeof(e.value->'s') = 'number' then (e.value->>'s')::numeric else 0 end) as total,
               sum(case when jsonb_typeof(e.value->'n') = 'number' then (e.value->>'n')::numeric else 0 end) as opens,
               count(distinct ud.install_id) as installs
        from ud, jsonb_each(case when jsonb_typeof(ud.usage->'duas') = 'object' then ud.usage->'duas' else '{}'::jsonb end) e
        where jsonb_typeof(e.value) = 'object'
        group by e.key
        order by 3 desc
        limit 60
      ) t
    ),
    'prayers', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'key', prayer_key, 'prayed', prayed, 'jamaah', jamaah,
        'prayed_male', prayed_male, 'jamaah_male', jamaah_male,
        'users_male', users_male, 'users_female', users_female,
        'prayed_female', prayed_female, 'prayed_unknown', prayed_unknown,
        'takbir_ula', takbir_ula, 'masbuq', masbuq, 'jamaah_unsplit', jamaah_unsplit,
        'alone_male', alone_male, 'on_time', on_time, 'late', late, 'excused', excused,
        'sunnah_before', sunnah_before, 'sunnah_before_missed', sunnah_before_missed,
        'sunnah_after', sunnah_after, 'sunnah_after_missed', sunnah_after_missed,
        'witr', witr, 'witr_missed', witr_missed,
        'jumuah', jumuah, 'jumuah_dhuhr', jumuah_dhuhr, 'jumuah_missed', jumuah_missed,
        'kaza', kaza, 'missed', missed, 'users', users
      ) order by ord nulls last, prayer_key), '[]'::jsonb)
      from (
        select prayer_key,
               count(*) filter (where status = 'prayed') as prayed,
               count(*) filter (where status = 'prayed' and is_jamaah) as jamaah,
               count(*) filter (where status = 'prayed' and gender = 'male') as prayed_male,
               count(*) filter (where status = 'prayed' and is_jamaah and gender = 'male') as jamaah_male,
               count(distinct user_id) filter (where status = 'prayed' and gender = 'male') as users_male,
               count(distinct user_id) filter (where status = 'prayed' and gender = 'female') as users_female,
               count(*) filter (where status = 'prayed' and gender = 'female') as prayed_female,
               count(*) filter (where status = 'prayed' and gender = 'unknown') as prayed_unknown,
               count(*) filter (where status = 'prayed' and jamaat = 'congregation' and split) as takbir_ula,
               count(*) filter (where status = 'prayed' and jamaat = 'congregation_masbuq') as masbuq,
               count(*) filter (where status = 'prayed' and is_jamaah and not split and jamaat <> 'congregation_masbuq') as jamaah_unsplit,
               count(*) filter (where status = 'prayed' and gender = 'male' and not is_jamaah) as alone_male,
               count(*) filter (where status = 'prayed' and punct = 'on_time') as on_time,
               count(*) filter (where status = 'prayed' and punct = 'late_within_time') as late,
               count(*) filter (where status = 'excused') as excused,
               count(*) filter (where sb = 'prayed') as sunnah_before,
               count(*) filter (where sb = 'missed') as sunnah_before_missed,
               count(*) filter (where sa = 'prayed') as sunnah_after,
               count(*) filter (where sa = 'missed') as sunnah_after_missed,
               count(*) filter (where wt = 'prayed') as witr,
               count(*) filter (where wt = 'missed') as witr_missed,
               count(*) filter (where is_jumuah and js = 'prayed_jumuah') as jumuah,
               count(*) filter (where is_jumuah and js = 'prayed_dhuhr_instead') as jumuah_dhuhr,
               count(*) filter (where is_jumuah and js = 'missed') as jumuah_missed,
               count(*) filter (where status = 'kaza') as kaza,
               count(*) filter (where status = 'missed') as missed,
               count(distinct user_id) filter (where status = 'prayed') as users,
               array_position(array['fajr','dhuhr','asr','maghrib','isha'], prayer_key) as ord
        from pr group by prayer_key
      ) p
    ),
    'kaza', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'key', k.prayer_name,
        'owing_users', coalesce(t.owing_users, 0),
        'pending', coalesce(t.pending, 0),
        'completed', coalesce(t.completed, 0),
        'made_up', coalesce(l.made_up, 0),
        'made_up_users', coalesce(l.users, 0)
      ) order by array_position(array['fajr','dhuhr','asr','maghrib','isha','witr'], k.prayer_name) nulls last, k.prayer_name), '[]'::jsonb)
      from (select prayer_name from kt union select prayer_name from kl) k
      left join (
        select prayer_name, count(distinct user_id) filter (where pending > 0) as owing_users,
               sum(pending) as pending, sum(completed) as completed
        from kt group by prayer_name
      ) t on t.prayer_name = k.prayer_name
      left join (
        select prayer_name, sum(n) as made_up, count(distinct user_id) as users
        from kl group by prayer_name
      ) l on l.prayer_name = k.prayer_name
    ),
    'kaza_series', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'bucket', bk.b,
        'made_up', (select coalesce(sum(n), 0) from kl where date_trunc(v_bucket, local_date::timestamp)::date = bk.b),
        'users', (select count(distinct user_id) from kl where date_trunc(v_bucket, local_date::timestamp)::date = bk.b)
      ) order by bk.b), '[]'::jsonb)
      from buckets bk
    ),
    'kaza_people', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'pid', public.admin_stats_pid(z.user_id),
        'gender', gd.gender,
        'pending', z.pending,
        'completed', z.completed,
        'made_up', z.made_up
      ) order by z.made_up desc, z.pending desc), '[]'::jsonb)
      from (
        select u.user_id,
               coalesce((select sum(pending) from kt where kt.user_id = u.user_id), 0) as pending,
               coalesce((select sum(completed) from kt where kt.user_id = u.user_id), 0) as completed,
               coalesce((select sum(n) from kl where kl.user_id = u.user_id), 0) as made_up
        from (select user_id from kt where pending > 0 or completed > 0 union select user_id from kl) u
        order by 4 desc, 2 desc
        limit 300
      ) z
      left join gd on gd.user_id = z.user_id
    ),
    'amal', (
      select coalesce(jsonb_agg(jsonb_build_object('title', title, 'times', times, 'users', users)
             order by users desc, times desc), '[]'::jsonb)
      from (select title, count(*) as times, count(distinct user_id) as users
            from am group by title order by 3 desc, 2 desc limit 40) t
    ),
    'dhikr', (
      select coalesce(jsonb_agg(jsonb_build_object('title', title, 'total', total, 'users', users)
             order by total desc), '[]'::jsonb)
      from (select title, sum(n) as total, count(distinct user_id) as users
            from dh group by title order by 2 desc limit 40) t
    ),
    'reading', (
      select coalesce(jsonb_agg(jsonb_build_object('title', title, 'total', total, 'unit', unit, 'users', users)
             order by users desc, total desc), '[]'::jsonb)
      from (select title, max(unit) as unit, sum(n) as total, count(distinct user_id) as users
            from rd group by title order by 4 desc, 3 desc limit 40) t
    ),
    'hours', (
      select jsonb_agg(jsonb_build_object(
        'hour', h.h,
        'prayer', (select count(*) from hr where hr.h = h.h and k = 'prayer'),
        'amal', (select count(*) from hr where hr.h = h.h and k = 'amal'),
        'dhikr', (select count(*) from hr where hr.h = h.h and k = 'dhikr'),
        'reading', (select count(*) from hr where hr.h = h.h and k = 'reading')
      ) order by h.h)
      from generate_series(0, 23) as h(h)
    ),
    'versions', (
      select coalesce(jsonb_agg(jsonb_build_object('name', v, 'installs', n) order by n desc), '[]'::jsonb)
      from (select coalesce(app_version, '?') as v, count(*) as n from last_ud group by 1) t
    ),
    'locales', (
      select coalesce(jsonb_agg(jsonb_build_object('name', v, 'installs', n) order by n desc), '[]'::jsonb)
      from (select coalesce(locale, '?') as v, count(*) as n from last_ud group by 1) t
    ),
    'accounts', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'pid', public.admin_stats_pid(p.user_id),
        'gender', gd.gender,
        'joined', a.joined,
        'days', p.days,
        'first_day', p.first_day,
        'last_day', p.last_day,
        'prayers', coalesce(pc.n, 0),
        'jamaah', coalesce(pc.j, 0),
        'amal', coalesce(ac.n, 0),
        'dhikr', coalesce(dc.n, 0),
        'reading', coalesce(rc.n, 0),
        'reflections', coalesce(fc.n, 0)
      ) order by p.days desc, p.last_day desc), '[]'::jsonb)
      from (select * from pp order by days desc, last_day desc limit 500) p
      left join acc a on a.id = p.user_id
      left join pc on pc.user_id = p.user_id
      left join ac on ac.user_id = p.user_id
      left join dc on dc.user_id = p.user_id
      left join rc on rc.user_id = p.user_id
      left join fc on fc.user_id = p.user_id
      left join gd on gd.user_id = p.user_id
    ),
    'installs', (
      select coalesce(jsonb_agg(jsonb_build_object(
        'pid', ui.install_id,
        'days', ui.days,
        'last_day', ui.last_day,
        'signed_in', ui.signed_in,
        'gender', ui.gender,
        'minutes', round(coalesce(ui.seconds, 0) / 60.0, 1),
        'opens', ui.opens,
        'version', lu.app_version,
        'locale', lu.locale,
        'prayers', ui.prayers,
        'amal', ui.amal,
        'dhikr', ui.dhikr
      ) order by ui.days desc, ui.last_day desc), '[]'::jsonb)
      from (select * from ui order by days desc, last_day desc limit 500) ui
      left join last_ud lu on lu.install_id = ui.install_id
    )
  ) into v_result;

  return v_result;
end;
$$;

-- One person's days: what they marked and at what time.
-- p_pid is an account id from admin_stats_pid ("A-...") or an install id.
create or replace function public.admin_stats_person(
  p_pid text,
  p_from date,
  p_to date
)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'public'
as $$
declare
  v_tz constant text := 'Asia/Dhaka';
  v_user uuid;
  v_install uuid;
  v_result jsonb;
begin
  if p_pid is null or p_from is null or p_to is null or p_to < p_from then
    raise exception 'pid, from and to are required' using errcode = '22023';
  end if;
  if p_to - p_from > 800 then
    raise exception 'period too long' using errcode = '22023';
  end if;

  if p_pid like 'A-%' then
    select id into v_user from auth.users
    where public.admin_stats_pid(id) = p_pid
    limit 1;
    if v_user is null then
      return null;
    end if;

    with
    pr as (
      select local_date, prayer_key,
             nullif(jamaat_status, '') as jamaat,
             nullif(punctuality_status, '') as punct,
             nullif(sunnah_before_status, '') as sb,
             nullif(sunnah_after_status, '') as sa,
             nullif(witr_status, '') as wt,
             case when coalesce(is_jumuah, false) then nullif(jumuah_status, '') end as js,
             coalesce(nullif(fard_status, ''), status) as status,
             (coalesce(jamaat_status, '') like 'congregation%' or coalesce(is_jamaah, false)) as is_jamaah,
             to_char(coalesce(completed_at, logged_at) at time zone v_tz, 'HH24:MI') as tm,
             array_position(array['fajr','dhuhr','asr','maghrib','isha'], prayer_key) as ord
      from public.prayer_logs
      where user_id = v_user and deleted_at is null
        and (coalesce(nullif(fard_status, ''), status, 'not_marked') <> 'not_marked'
             or (coalesce(is_jumuah, false) and coalesce(jumuah_status, 'not_marked') <> 'not_marked'))
        and local_date between p_from and p_to
    ),
    am as (
      select l.local_date, to_char(coalesce(l.completed_at, l.logged_at) at time zone v_tz, 'HH24:MI') as tm,
             coalesce(nullif(i.title, ''), l.metadata_json->>'title', '?') as title
      from public.daily_amal_logs l
      left join public.tracker_items i on i.id = l.tracker_item_id
      where l.user_id = v_user and l.deleted_at is null and l.is_completed
        and l.local_date between p_from and p_to
    ),
    dh as (
      select l.local_date,
             greatest(coalesce(l.count, 0), coalesce(l.completed_count, 0)) as n,
             to_char(coalesce(l.completed_at, l.logged_at) at time zone v_tz, 'HH24:MI') as tm,
             coalesce(nullif(i.title, ''), nullif(t.title, ''), l.metadata_json->>'title', '?') as title
      from public.dhikr_logs l
      left join public.dhikr_items i on i.id = l.dhikr_item_id
      left join public.tracker_items t on t.id = l.tracker_item_id
      where l.user_id = v_user and l.deleted_at is null
        and greatest(coalesce(l.count, 0), coalesce(l.completed_count, 0)) > 0
        and l.local_date between p_from and p_to
    ),
    rd as (
      select l.local_date,
             greatest(coalesce(l.completed_value, 0), coalesce(l.amount, 0))::numeric as n,
             coalesce(nullif(l.unit, ''), i.unit, t.unit) as unit,
             to_char(coalesce(l.completed_at, l.logged_at) at time zone v_tz, 'HH24:MI') as tm,
             coalesce(nullif(i.title, ''), nullif(t.title, ''), nullif(l.source_name, ''), l.metadata_json->>'title', '?') as title
      from public.reading_logs l
      left join public.reading_items i on i.id = l.reading_item_id
      left join public.tracker_items t on t.id = l.tracker_item_id
      where l.user_id = v_user and l.deleted_at is null
        and greatest(coalesce(l.completed_value, 0), coalesce(l.amount, 0)) > 0
        and l.local_date between p_from and p_to
    ),
    rf as (
      select local_date, count(*) as n
      from public.reflection_logs
      where user_id = v_user and deleted_at is null
        and local_date between p_from and p_to
      group by local_date
    ),
    kl as (
      select coalesce(local_date, log_date) as local_date, prayer_name, sum(greatest(coalesce(count, 0), 0)) as n
      from public.kaza_logs
      where user_id = v_user and deleted_at is null and coalesce(count, 0) > 0
        and coalesce(local_date, log_date) between p_from and p_to
      group by 1, 2
    ),
    days as (
      select local_date from pr union select local_date from am
      union select local_date from dh union select local_date from rd
      union select local_date from rf
      union select local_date from kl
    )
    select jsonb_build_object(
      'kind', 'account',
      'pid', p_pid,
      'gender', (select value from public.app_settings
                 where user_id = v_user and key = 'profile.gender' and deleted_at is null
                   and value in ('male', 'female')
                 order by updated_at desc limit 1),
      'joined', (select (created_at at time zone v_tz)::date from auth.users where id = v_user),
      'jamaat_split', exists (select 1 from public.app_settings
                              where user_id = v_user and key = 'prayer.jamaat_split'
                                and value = '1' and deleted_at is null),
      'kaza_owed', coalesce((
        select jsonb_agg(jsonb_build_object('key', prayer_name, 'pending', pending_count, 'completed', completed_count)
               order by array_position(array['fajr','dhuhr','asr','maghrib','isha','witr'], prayer_name) nulls last)
        from public.kaza_trackers
        where user_id = v_user and deleted_at is null
          and (coalesce(pending_count, 0) > 0 or coalesce(completed_count, 0) > 0)
      ), '[]'::jsonb),
      'days', coalesce((
        select jsonb_agg(jsonb_build_object(
          'date', d.local_date,
          'prayers', coalesce((select jsonb_agg(jsonb_build_object(
              'key', prayer_key, 'status', status, 'jamaah', is_jamaah, 'at', tm,
              'jamaat', jamaat, 'punct', punct, 'sunnah_before', sb, 'sunnah_after', sa,
              'witr', wt, 'jumuah', js)
              order by ord nulls last, prayer_key) from pr where pr.local_date = d.local_date), '[]'::jsonb),
          'amal', coalesce((select jsonb_agg(jsonb_build_object('title', title, 'at', tm) order by tm nulls last)
              from am where am.local_date = d.local_date), '[]'::jsonb),
          'dhikr', coalesce((select jsonb_agg(jsonb_build_object('title', title, 'count', n, 'at', tm) order by tm nulls last)
              from dh where dh.local_date = d.local_date), '[]'::jsonb),
          'reading', coalesce((select jsonb_agg(jsonb_build_object('title', title, 'amount', n, 'unit', unit, 'at', tm) order by tm nulls last)
              from rd where rd.local_date = d.local_date), '[]'::jsonb),
          'reflections', coalesce((select n from rf where rf.local_date = d.local_date), 0),
          'kaza', coalesce((select jsonb_agg(jsonb_build_object('key', prayer_name, 'count', n)
              order by array_position(array['fajr','dhuhr','asr','maghrib','isha','witr'], prayer_name) nulls last)
              from kl where kl.local_date = d.local_date), '[]'::jsonb)
        ) order by d.local_date desc)
        from days d
      ), '[]'::jsonb)
    ) into v_result;
    return v_result;
  end if;

  begin
    v_install := p_pid::uuid;
  exception when others then
    return null;
  end;

  select jsonb_build_object(
    'kind', 'install',
    'pid', p_pid,
    'days', coalesce(jsonb_agg(jsonb_build_object(
      'date', day,
      'version', app_version,
      'locale', locale,
      'signed_in', signed_in,
      'gender', gender,
      'usage', usage,
      'prayers', prayers,
      'amal', amal,
      'dhikr', dhikr,
      'reading', reading
    ) order by day desc), '[]'::jsonb)
  ) into v_result
  from public.usage_daily
  where install_id = v_install and day between p_from and p_to;

  return v_result;
end;
$$;

-- Only the server of the admin panel (service role) may run these.
revoke all on function public.admin_stats(date, date, text) from public, anon, authenticated;
revoke all on function public.admin_stats_person(text, date, date) from public, anon, authenticated;
grant execute on function public.admin_stats(date, date, text) to service_role;
grant execute on function public.admin_stats_person(text, date, date) to service_role;

commit;
