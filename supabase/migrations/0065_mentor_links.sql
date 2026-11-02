-- Migration 0065: Phase 6a mentor links.
-- A student shares a summary of their own progress with a mentor (teacher,
-- ustadh, parent). Nobody watches anyone's phone: the student links by the
-- mentor's code, picks what is shared, and can stop at any time. Only a
-- daily summary is stored (no app names, notes, logs or locations).
-- Tables are reached only through the functions below (RLS on, no grants).

create table if not exists public.mentor_codes (
  user_id uuid primary key references auth.users(id) on delete cascade,
  code text not null unique,
  created_at timestamptz not null default now(),
  constraint mentor_codes_code_check check (code ~ '^[A-HJ-NP-Z2-9]{8}$')
);

comment on table public.mentor_codes is
  'Each mentor''s code that students enter to share their progress with them.';

create table if not exists public.mentor_links (
  id uuid primary key default gen_random_uuid(),
  mentor_id uuid not null references auth.users(id) on delete cascade,
  student_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'pending',
  scopes jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  accepted_at timestamptz null,
  updated_at timestamptz not null default now(),
  constraint mentor_links_status_check check (status in ('pending', 'accepted', 'declined', 'removed')),
  constraint mentor_links_not_self_check check (mentor_id <> student_id),
  constraint mentor_links_scopes_array_check check (jsonb_typeof(scopes) = 'array'),
  constraint mentor_links_pair_unique unique (mentor_id, student_id)
);

comment on table public.mentor_links is
  'A student sharing their own progress summary with a mentor. scopes lists what the student shares: routine, time, waste, locks, ibadah.';

create index if not exists mentor_links_student_idx on public.mentor_links(student_id, status);
create index if not exists mentor_links_mentor_idx on public.mentor_links(mentor_id, status);

drop trigger if exists set_mentor_links_updated_at on public.mentor_links;
create trigger set_mentor_links_updated_at
before update on public.mentor_links
for each row
execute function public.set_updated_at();

create table if not exists public.mentor_snapshots (
  student_id uuid not null references auth.users(id) on delete cascade,
  summary_date date not null,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (student_id, summary_date),
  constraint mentor_snapshots_payload_object_check check (jsonb_typeof(payload) = 'object'),
  constraint mentor_snapshots_payload_size_check check (pg_column_size(payload) < 16384)
);

comment on table public.mentor_snapshots is
  'A student''s daily progress summary for their mentors. Top-level keys are scopes; a mentor only ever receives the scopes their link allows.';

alter table public.mentor_codes enable row level security;
alter table public.mentor_links enable row level security;
alter table public.mentor_snapshots enable row level security;
revoke all on public.mentor_codes from anon, authenticated;
revoke all on public.mentor_links from anon, authenticated;
revoke all on public.mentor_snapshots from anon, authenticated;

-- The scopes a link can carry, in a fixed order.
create or replace function public.mentor_clean_scopes(p_scopes jsonb)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select coalesce(jsonb_agg(allowed.scope order by allowed.ord), '[]'::jsonb)
  from unnest(array['routine', 'time', 'waste', 'locks', 'ibadah']) with ordinality as allowed(scope, ord)
  where jsonb_typeof(p_scopes) = 'array'
    and p_scopes ? allowed.scope;
$$;

-- The caller's mentor code, made on first use.
create or replace function public.get_my_mentor_code()
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  new_code text;
  existing text;
  attempt int := 0;
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;

  select codes.code into existing from public.mentor_codes as codes where codes.user_id = caller;
  if existing is not null then
    return existing;
  end if;

  loop
    attempt := attempt + 1;
    new_code := '';
    for i in 1..8 loop
      new_code := new_code || substr(alphabet, 1 + floor(random() * length(alphabet))::int, 1);
    end loop;
    begin
      insert into public.mentor_codes (user_id, code) values (caller, new_code);
      return new_code;
    exception
      when unique_violation then
        select codes.code into existing from public.mentor_codes as codes where codes.user_id = caller;
        if existing is not null then
          return existing;
        end if;
        if attempt >= 10 then
          raise;
        end if;
    end;
  end loop;
end;
$$;

-- Student: share with the mentor who owns p_code (pending until the mentor
-- accepts). Asking again updates the scopes; a declined or removed link
-- starts over as pending.
create or replace function public.request_mentor_link(p_code text, p_scopes jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  mentor uuid;
  clean jsonb := public.mentor_clean_scopes(p_scopes);
  link public.mentor_links%rowtype;
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;

  select codes.user_id into mentor
  from public.mentor_codes as codes
  where codes.code = upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g'));

  if mentor is null then
    raise exception 'No mentor found for this code.' using errcode = 'P0002';
  end if;
  if mentor = caller then
    raise exception 'You cannot be your own mentor.' using errcode = '22023';
  end if;

  insert into public.mentor_links as links (mentor_id, student_id, status, scopes)
  values (mentor, caller, 'pending', clean)
  on conflict (mentor_id, student_id) do update
  set scopes = excluded.scopes,
      status = case when links.status in ('declined', 'removed') then 'pending' else links.status end,
      accepted_at = case when links.status in ('declined', 'removed') then null else links.accepted_at end
  returning * into link;

  return jsonb_build_object('link_id', link.id, 'status', link.status);
end;
$$;

-- Mentor: accept or decline a pending request.
create or replace function public.respond_mentor_link(p_link_id uuid, p_accept boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  link public.mentor_links%rowtype;
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;

  update public.mentor_links as links
  set status = case when p_accept then 'accepted' else 'declined' end,
      accepted_at = case when p_accept then now() else null end
  where links.id = p_link_id
    and links.mentor_id = caller
    and links.status = 'pending'
  returning * into link;

  if not found then
    raise exception 'No pending request found.' using errcode = 'P0002';
  end if;

  return jsonb_build_object('link_id', link.id, 'status', link.status);
end;
$$;

-- Student: change what a link shares.
create or replace function public.update_mentor_link_scopes(p_link_id uuid, p_scopes jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  link public.mentor_links%rowtype;
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;

  update public.mentor_links as links
  set scopes = public.mentor_clean_scopes(p_scopes)
  where links.id = p_link_id
    and links.student_id = caller
    and links.status in ('pending', 'accepted')
  returning * into link;

  if not found then
    raise exception 'No link found.' using errcode = 'P0002';
  end if;

  return jsonb_build_object('link_id', link.id, 'status', link.status, 'scopes', link.scopes);
end;
$$;

-- Either side: end a link. A student with no link left has their summaries
-- deleted.
create or replace function public.remove_mentor_link(p_link_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  link public.mentor_links%rowtype;
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;

  update public.mentor_links as links
  set status = 'removed',
      accepted_at = null
  where links.id = p_link_id
    and (links.mentor_id = caller or links.student_id = caller)
    and links.status in ('pending', 'accepted')
  returning * into link;

  if not found then
    raise exception 'No link found.' using errcode = 'P0002';
  end if;

  if not exists (
    select 1 from public.mentor_links as links
    where links.student_id = link.student_id and links.status in ('pending', 'accepted')
  ) then
    delete from public.mentor_snapshots as snaps where snaps.student_id = link.student_id;
  end if;

  return jsonb_build_object('link_id', link.id, 'status', link.status);
end;
$$;

-- The caller's links on both sides (pending and accepted).
create or replace function public.get_my_mentor_links()
returns table (
  link_id uuid,
  role text,
  other_id uuid,
  other_email text,
  other_name text,
  status text,
  scopes jsonb,
  created_at timestamptz,
  accepted_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;

  return query
  select
    links.id,
    case when links.mentor_id = caller then 'mentor' else 'student' end,
    others.id,
    others.email::text,
    profiles.display_name::text,
    links.status,
    links.scopes,
    links.created_at,
    links.accepted_at
  from public.mentor_links as links
  join auth.users as others
    on others.id = case when links.mentor_id = caller then links.student_id else links.mentor_id end
  left join public.user_profiles as profiles
    on profiles.id = others.id
  where (links.mentor_id = caller or links.student_id = caller)
    and links.status in ('pending', 'accepted')
  order by links.created_at;
end;
$$;

-- Student: save a day's summary. Only scopes some active link shares are
-- kept; nothing is stored without a link. Summaries older than 35 days go.
create or replace function public.upsert_my_mentor_snapshot(p_date date, p_payload jsonb)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  shared text[];
  kept jsonb;
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;
  if p_date is null or p_date < current_date - 3 or p_date > current_date + 1 then
    raise exception 'The date is out of range.' using errcode = '22023';
  end if;
  if p_payload is null or jsonb_typeof(p_payload) <> 'object' then
    raise exception 'The payload must be an object.' using errcode = '22023';
  end if;

  select coalesce(array_agg(distinct scope.value), '{}')
  into shared
  from public.mentor_links as links,
       jsonb_array_elements_text(links.scopes) as scope(value)
  where links.student_id = caller
    and links.status in ('pending', 'accepted');

  if cardinality(shared) = 0 then
    return false;
  end if;

  select coalesce(jsonb_object_agg(entry.key, entry.value), '{}'::jsonb)
  into kept
  from jsonb_each(p_payload) as entry(key, value)
  where entry.key = any(shared);

  insert into public.mentor_snapshots as snaps (student_id, summary_date, payload, updated_at)
  values (caller, p_date, kept, now())
  on conflict (student_id, summary_date) do update
  set payload = excluded.payload,
      updated_at = now();

  delete from public.mentor_snapshots as snaps
  where snaps.student_id = caller
    and snaps.summary_date < current_date - 35;

  return true;
end;
$$;

-- Mentor: an accepted student's summaries for at most 31 days, only the
-- scopes that link shares.
create or replace function public.get_mentor_student_snapshots(
  p_student_id uuid,
  p_from date,
  p_to date
)
returns table (
  summary_date date,
  payload jsonb,
  updated_at timestamptz
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  allowed jsonb;
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 31 then
    raise exception 'The date range is not valid.' using errcode = '22023';
  end if;

  select links.scopes into allowed
  from public.mentor_links as links
  where links.mentor_id = caller
    and links.student_id = p_student_id
    and links.status = 'accepted';

  if allowed is null then
    raise exception 'No accepted link with this student.' using errcode = '42501';
  end if;

  return query
  select
    snaps.summary_date,
    coalesce(
      (select jsonb_object_agg(entry.key, entry.value)
       from jsonb_each(snaps.payload) as entry(key, value)
       where allowed ? entry.key),
      '{}'::jsonb
    ),
    snaps.updated_at
  from public.mentor_snapshots as snaps
  where snaps.student_id = p_student_id
    and snaps.summary_date between p_from and p_to
  order by snaps.summary_date;
end;
$$;

revoke all on function public.mentor_clean_scopes(jsonb) from public, anon, authenticated;
revoke all on function public.get_my_mentor_code() from public, anon;
revoke all on function public.request_mentor_link(text, jsonb) from public, anon;
revoke all on function public.respond_mentor_link(uuid, boolean) from public, anon;
revoke all on function public.update_mentor_link_scopes(uuid, jsonb) from public, anon;
revoke all on function public.remove_mentor_link(uuid) from public, anon;
revoke all on function public.get_my_mentor_links() from public, anon;
revoke all on function public.upsert_my_mentor_snapshot(date, jsonb) from public, anon;
revoke all on function public.get_mentor_student_snapshots(uuid, date, date) from public, anon;

grant execute on function public.get_my_mentor_code() to authenticated;
grant execute on function public.request_mentor_link(text, jsonb) to authenticated;
grant execute on function public.respond_mentor_link(uuid, boolean) to authenticated;
grant execute on function public.update_mentor_link_scopes(uuid, jsonb) to authenticated;
grant execute on function public.remove_mentor_link(uuid) to authenticated;
grant execute on function public.get_my_mentor_links() to authenticated;
grant execute on function public.upsert_my_mentor_snapshot(date, jsonb) to authenticated;
grant execute on function public.get_mentor_student_snapshots(uuid, date, date) to authenticated;
