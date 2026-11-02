-- Migration 0066: Phase 6b mentor dashboard.
-- Mentor-owned groups (a class, a halaqa) for their students, and one call
-- that returns every accepted student's recent summaries (each filtered to
-- that link's scopes). Students never see group names.

create table if not exists public.mentor_groups (
  id uuid primary key default gen_random_uuid(),
  mentor_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint mentor_groups_name_check check (char_length(btrim(name)) between 1 and 40)
);

comment on table public.mentor_groups is
  'A mentor''s own grouping of students (class, halaqa). Only the mentor sees it.';

create index if not exists mentor_groups_mentor_idx on public.mentor_groups(mentor_id);

drop trigger if exists set_mentor_groups_updated_at on public.mentor_groups;
create trigger set_mentor_groups_updated_at
before update on public.mentor_groups
for each row
execute function public.set_updated_at();

alter table public.mentor_groups enable row level security;
revoke all on public.mentor_groups from anon, authenticated;

alter table public.mentor_links
  add column if not exists group_id uuid null references public.mentor_groups(id) on delete set null;

-- The caller's links, now with the mentor-side group (null on the student
-- side). The return type changes, so the function is replaced.
drop function if exists public.get_my_mentor_links();

create function public.get_my_mentor_links()
returns table (
  link_id uuid,
  role text,
  other_id uuid,
  other_email text,
  other_name text,
  status text,
  scopes jsonb,
  created_at timestamptz,
  accepted_at timestamptz,
  group_id uuid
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
    links.accepted_at,
    case when links.mentor_id = caller then links.group_id else null end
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

create or replace function public.get_my_mentor_groups()
returns table (group_id uuid, name text)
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
  select groups.id, groups.name
  from public.mentor_groups as groups
  where groups.mentor_id = caller
  order by lower(groups.name), groups.created_at;
end;
$$;

-- Mentor: create a group (p_group_id null) or rename one; returns its id.
create or replace function public.save_mentor_group(p_group_id uuid, p_name text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  clean text := btrim(coalesce(p_name, ''));
  saved uuid;
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;
  if char_length(clean) not between 1 and 40 then
    raise exception 'A group name has 1 to 40 characters.' using errcode = '22023';
  end if;

  if p_group_id is null then
    if (select count(*) from public.mentor_groups as groups where groups.mentor_id = caller) >= 50 then
      raise exception 'Too many groups.' using errcode = '22023';
    end if;
    insert into public.mentor_groups (mentor_id, name) values (caller, clean)
    returning id into saved;
  else
    update public.mentor_groups as groups
    set name = clean
    where groups.id = p_group_id and groups.mentor_id = caller
    returning groups.id into saved;
    if saved is null then
      raise exception 'No group found.' using errcode = 'P0002';
    end if;
  end if;

  return saved;
end;
$$;

-- Mentor: delete a group; its students stay, without a group.
create or replace function public.delete_mentor_group(p_group_id uuid)
returns boolean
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

  delete from public.mentor_groups as groups
  where groups.id = p_group_id and groups.mentor_id = caller;

  return found;
end;
$$;

-- Mentor: put a student in one of the mentor's groups (null: no group).
create or replace function public.set_mentor_link_group(p_link_id uuid, p_group_id uuid)
returns boolean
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
  if p_group_id is not null and not exists (
    select 1 from public.mentor_groups as groups
    where groups.id = p_group_id and groups.mentor_id = caller
  ) then
    raise exception 'No group found.' using errcode = 'P0002';
  end if;

  update public.mentor_links as links
  set group_id = p_group_id
  where links.id = p_link_id
    and links.mentor_id = caller
    and links.status in ('pending', 'accepted');

  if not found then
    raise exception 'No link found.' using errcode = 'P0002';
  end if;

  return true;
end;
$$;

-- Mentor: every accepted student's summaries from p_from to p_to (at most
-- 14 days), each filtered to that link's scopes.
create or replace function public.get_mentor_dashboard(p_from date, p_to date)
returns table (
  student_id uuid,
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
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;
  if p_from is null or p_to is null or p_to < p_from or p_to - p_from > 14 then
    raise exception 'The date range is not valid.' using errcode = '22023';
  end if;

  return query
  select
    snaps.student_id,
    snaps.summary_date,
    coalesce(
      (select jsonb_object_agg(entry.key, entry.value)
       from jsonb_each(snaps.payload) as entry(key, value)
       where links.scopes ? entry.key),
      '{}'::jsonb
    ),
    snaps.updated_at
  from public.mentor_links as links
  join public.mentor_snapshots as snaps
    on snaps.student_id = links.student_id
  where links.mentor_id = caller
    and links.status = 'accepted'
    and snaps.summary_date between p_from and p_to
  order by snaps.student_id, snaps.summary_date;
end;
$$;

revoke all on function public.get_my_mentor_links() from public, anon;
revoke all on function public.get_my_mentor_groups() from public, anon;
revoke all on function public.save_mentor_group(uuid, text) from public, anon;
revoke all on function public.delete_mentor_group(uuid) from public, anon;
revoke all on function public.set_mentor_link_group(uuid, uuid) from public, anon;
revoke all on function public.get_mentor_dashboard(date, date) from public, anon;

grant execute on function public.get_my_mentor_links() to authenticated;
grant execute on function public.get_my_mentor_groups() to authenticated;
grant execute on function public.save_mentor_group(uuid, text) to authenticated;
grant execute on function public.delete_mentor_group(uuid) to authenticated;
grant execute on function public.set_mentor_link_group(uuid, uuid) to authenticated;
grant execute on function public.get_mentor_dashboard(date, date) to authenticated;
