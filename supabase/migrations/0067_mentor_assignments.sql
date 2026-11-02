-- Migration 0067: Phase 6c-1 mentor assignments and comments.
-- A mentor sends a task, a daily time target or a routine time; it joins
-- the student's plan only when the student accepts it. Both sides write
-- short comments (kept 30 days). Only through the functions below.

create table if not exists public.mentor_assignments (
  id uuid primary key default gen_random_uuid(),
  link_id uuid not null references public.mentor_links(id) on delete cascade,
  kind text not null,
  payload jsonb not null default '{}'::jsonb,
  status text not null default 'sent',
  created_at timestamptz not null default now(),
  responded_at timestamptz null,
  done_at timestamptz null,
  updated_at timestamptz not null default now(),
  constraint mentor_assignments_kind_check check (kind in ('task', 'daily_target', 'block')),
  constraint mentor_assignments_status_check check (status in ('sent', 'accepted', 'declined', 'done', 'cancelled')),
  constraint mentor_assignments_payload_check check (
    jsonb_typeof(payload) = 'object' and pg_column_size(payload) < 4096
  )
);

comment on table public.mentor_assignments is
  'What a mentor sends a student (task, daily time target, routine time). It joins the student''s plan only when accepted.';

create index if not exists mentor_assignments_link_idx on public.mentor_assignments(link_id, status);

drop trigger if exists set_mentor_assignments_updated_at on public.mentor_assignments;
create trigger set_mentor_assignments_updated_at
before update on public.mentor_assignments
for each row
execute function public.set_updated_at();

create table if not exists public.mentor_comments (
  id uuid primary key default gen_random_uuid(),
  link_id uuid not null references public.mentor_links(id) on delete cascade,
  author_id uuid not null references auth.users(id) on delete cascade,
  body text not null,
  created_at timestamptz not null default now(),
  constraint mentor_comments_body_check check (char_length(btrim(body)) between 1 and 300)
);

create index if not exists mentor_comments_link_idx on public.mentor_comments(link_id, created_at);

alter table public.mentor_assignments enable row level security;
alter table public.mentor_comments enable row level security;
revoke all on public.mentor_assignments from anon, authenticated;
revoke all on public.mentor_comments from anon, authenticated;

-- Mentor: send something to an accepted student (at most 20 open).
create or replace function public.send_mentor_assignment(p_link_id uuid, p_kind text, p_payload jsonb)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  saved uuid;
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;
  if not exists (
    select 1 from public.mentor_links as links
    where links.id = p_link_id and links.mentor_id = caller and links.status = 'accepted'
  ) then
    raise exception 'No accepted link found.' using errcode = 'P0002';
  end if;
  if p_kind not in ('task', 'daily_target', 'block')
     or p_payload is null or jsonb_typeof(p_payload) <> 'object'
     or pg_column_size(p_payload) >= 4096 then
    raise exception 'The assignment is not valid.' using errcode = '22023';
  end if;
  if (select count(*) from public.mentor_assignments as a
      where a.link_id = p_link_id and a.status in ('sent', 'accepted')) >= 20 then
    raise exception 'Too many open assignments.' using errcode = '22023';
  end if;

  insert into public.mentor_assignments (link_id, kind, payload)
  values (p_link_id, p_kind, p_payload)
  returning id into saved;
  return saved;
end;
$$;

-- Either side moves an assignment on: the mentor cancels (sent/accepted
-- -> cancelled); the student accepts or declines (sent -> accepted /
-- declined) and marks it done (accepted -> done).
create or replace function public.update_mentor_assignment(p_id uuid, p_status text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  row_status text;
  is_mentor boolean;
  is_student boolean;
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;

  select a.status, links.mentor_id = caller, links.student_id = caller
  into row_status, is_mentor, is_student
  from public.mentor_assignments as a
  join public.mentor_links as links on links.id = a.link_id
  where a.id = p_id and links.status = 'accepted'
  for update of a;

  if row_status is null or not (is_mentor or is_student) then
    raise exception 'No assignment found.' using errcode = 'P0002';
  end if;

  if not (
    (is_mentor and p_status = 'cancelled' and row_status in ('sent', 'accepted'))
    or (is_student and p_status in ('accepted', 'declined') and row_status = 'sent')
    or (is_student and p_status = 'done' and row_status = 'accepted')
  ) then
    raise exception 'This change is not allowed.' using errcode = '22023';
  end if;

  update public.mentor_assignments as a
  set status = p_status,
      responded_at = case when p_status in ('accepted', 'declined') then now() else a.responded_at end,
      done_at = case when p_status = 'done' then now() else a.done_at end
  where a.id = p_id;

  return p_status;
end;
$$;

-- The caller's assignments on both sides: open ones and the last 60 days.
create or replace function public.get_my_mentor_assignments()
returns table (
  assignment_id uuid,
  link_id uuid,
  role text,
  kind text,
  payload jsonb,
  status text,
  created_at timestamptz,
  done_at timestamptz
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
    a.id,
    a.link_id,
    case when links.mentor_id = caller then 'mentor' else 'student' end,
    a.kind,
    a.payload,
    a.status,
    a.created_at,
    a.done_at
  from public.mentor_assignments as a
  join public.mentor_links as links on links.id = a.link_id
  where (links.mentor_id = caller or links.student_id = caller)
    and links.status = 'accepted'
    and (a.status in ('sent', 'accepted') or a.updated_at > now() - interval '60 days')
  order by a.created_at desc;
end;
$$;

-- Either side: a short comment on an accepted link. Older than 30 days go.
create or replace function public.add_mentor_comment(p_link_id uuid, p_body text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller uuid := auth.uid();
  clean text := btrim(coalesce(p_body, ''));
  saved uuid;
begin
  if caller is null then
    raise exception 'Authentication is required.' using errcode = '28000';
  end if;
  if char_length(clean) not between 1 and 300 then
    raise exception 'A comment has 1 to 300 characters.' using errcode = '22023';
  end if;
  if not exists (
    select 1 from public.mentor_links as links
    where links.id = p_link_id and links.status = 'accepted'
      and (links.mentor_id = caller or links.student_id = caller)
  ) then
    raise exception 'No accepted link found.' using errcode = 'P0002';
  end if;

  insert into public.mentor_comments (link_id, author_id, body)
  values (p_link_id, caller, clean)
  returning id into saved;

  delete from public.mentor_comments as c
  where c.link_id = p_link_id and c.created_at < now() - interval '30 days';

  return saved;
end;
$$;

-- Either side: a link's comments of the last 30 days, oldest first.
create or replace function public.get_mentor_comments(p_link_id uuid)
returns table (comment_id uuid, mine boolean, body text, created_at timestamptz)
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
  if not exists (
    select 1 from public.mentor_links as links
    where links.id = p_link_id and links.status = 'accepted'
      and (links.mentor_id = caller or links.student_id = caller)
  ) then
    raise exception 'No accepted link found.' using errcode = 'P0002';
  end if;

  return query
  select c.id, c.author_id = caller, c.body, c.created_at
  from public.mentor_comments as c
  where c.link_id = p_link_id and c.created_at > now() - interval '30 days'
  order by c.created_at;
end;
$$;

revoke all on function public.send_mentor_assignment(uuid, text, jsonb) from public, anon;
revoke all on function public.update_mentor_assignment(uuid, text) from public, anon;
revoke all on function public.get_my_mentor_assignments() from public, anon;
revoke all on function public.add_mentor_comment(uuid, text) from public, anon;
revoke all on function public.get_mentor_comments(uuid) from public, anon;

grant execute on function public.send_mentor_assignment(uuid, text, jsonb) to authenticated;
grant execute on function public.update_mentor_assignment(uuid, text) to authenticated;
grant execute on function public.get_my_mentor_assignments() to authenticated;
grant execute on function public.add_mentor_comment(uuid, text) to authenticated;
grant execute on function public.get_mentor_comments(uuid) to authenticated;
