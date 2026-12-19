-- 0088_shared_days_mood_from_metadata.sql
--
-- Fixes get_shared_days (0086): it read reflection_logs.mood,
-- tomorrow_intention and reflection_type as columns, but the live table has
-- none of them (the app sends a muhasabah's fields inside metadata_json, and
-- 0054, which would have added the columns, is not on the live project). So
-- every call failed with "column r.mood does not exist" (42703) and a
-- friend's day page could never load.
--
-- Only the muhasabah part ("mo") changes: it reads metadata_json. Same
-- signature, same result shape, same grants. Safe to run twice.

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
  -- The app keeps a muhasabah's mood, intention and type in metadata_json
  -- (reflection_sync_mapper); the live table has no columns for them.
  mo as (
    select distinct on (r.local_date) r.local_date as day,
           jsonb_strip_nulls(jsonb_build_object(
             'mood', nullif(r.metadata_json->>'mood', ''),
             'intention', nullif(r.metadata_json->>'tomorrow_intention', '')
           )) as row,
           r.updated_at
    from public.reflection_logs r
    where 'mood' = any(v_scopes)
      and r.user_id = v_owner and r.deleted_at is null
      and coalesce(nullif(r.metadata_json->>'reflection_type', ''), 'daily_reflection') = 'daily_reflection'
      and r.local_date between v_open_from and p_to
      and (nullif(r.metadata_json->>'mood', '') is not null
           or nullif(r.metadata_json->>'tomorrow_intention', '') is not null)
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

revoke all on function public.get_shared_days(uuid, date, date, uuid) from public, anon;
grant execute on function public.get_shared_days(uuid, date, date, uuid) to authenticated;
