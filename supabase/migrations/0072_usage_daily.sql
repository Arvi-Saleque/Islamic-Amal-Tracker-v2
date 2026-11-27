-- Daily usage counts (2026-11-27, user's decision).
--
-- Once a day every phone (signed in or not) sends the counts of each past
-- day: which prayers were marked and how, which amal were done, how many
-- dhikr, how much reading. No name, email or device id: the install is a
-- random id the app keeps. One row per install and day, so a day sent twice
-- is counted once.
--
-- Phones write only through public.report_usage_daily (also without
-- signing in); nobody reads the table through the API. Read it in the SQL
-- editor.

begin;

create table if not exists public.usage_daily (
  install_id uuid not null,
  day date not null,
  app_version text,
  locale text,
  signed_in boolean not null default false,
  prayers jsonb not null default '{}'::jsonb,
  amal jsonb not null default '{}'::jsonb,
  dhikr jsonb not null default '{}'::jsonb,
  reading jsonb not null default '{}'::jsonb,
  received_at timestamptz not null default now(),
  primary key (install_id, day)
);

create index if not exists usage_daily_day_idx on public.usage_daily(day);

alter table public.usage_daily enable row level security;
-- No policies: no direct access through the API.
revoke all on table public.usage_daily from anon, authenticated;

create or replace function public.report_usage_daily(report jsonb)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_install uuid;
  v_day date;
begin
  if report is null or jsonb_typeof(report) <> 'object' then
    raise exception 'report must be an object' using errcode = '22023';
  end if;
  if octet_length(report::text) > 16384 then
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

  insert into public.usage_daily as target (
    install_id, day, app_version, locale, signed_in,
    prayers, amal, dhikr, reading, received_at
  ) values (
    v_install, v_day,
    left(report->>'app_version', 40),
    left(report->>'locale', 10),
    coalesce((report->>'signed_in')::boolean, false),
    case when jsonb_typeof(report->'prayers') = 'object' then report->'prayers' else '{}'::jsonb end,
    case when jsonb_typeof(report->'amal') = 'object' then report->'amal' else '{}'::jsonb end,
    case when jsonb_typeof(report->'dhikr') = 'object' then report->'dhikr' else '{}'::jsonb end,
    case when jsonb_typeof(report->'reading') = 'object' then report->'reading' else '{}'::jsonb end,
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
    received_at = now();
end;
$$;

revoke all on function public.report_usage_daily(jsonb) from public;
grant execute on function public.report_usage_daily(jsonb) to anon, authenticated;

commit;
