-- Migration 0068: Phase 6c-2 hard mode with mentor unlock codes.
-- Each accepted link gets a random seed. The mentor's app shows a
-- 6-digit code made from it that changes every 5 minutes; the student's
-- phone checks the code offline. Both sides read the seed only through
-- this function; it is made on first use.

alter table public.mentor_links
  add column if not exists unlock_seed text null;

comment on column public.mentor_links.unlock_seed is
  'Random seed for offline unlock codes (hard mode). Read only through get_mentor_unlock_seeds.';

create or replace function public.get_mentor_unlock_seeds()
returns table (link_id uuid, role text, seed text)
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

  update public.mentor_links as links
  set unlock_seed = replace(gen_random_uuid()::text, '-', '') || replace(gen_random_uuid()::text, '-', '')
  where (links.mentor_id = caller or links.student_id = caller)
    and links.status = 'accepted'
    and links.unlock_seed is null;

  return query
  select
    links.id,
    case when links.mentor_id = caller then 'mentor' else 'student' end,
    links.unlock_seed
  from public.mentor_links as links
  where (links.mentor_id = caller or links.student_id = caller)
    and links.status = 'accepted'
  order by links.created_at;
end;
$$;

-- A removed or declined link loses its seed, so old codes stop working.
create or replace function public.mentor_links_clear_seed()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.status <> 'accepted' then
    new.unlock_seed := null;
  end if;
  return new;
end;
$$;

drop trigger if exists mentor_links_clear_seed on public.mentor_links;
create trigger mentor_links_clear_seed
before update on public.mentor_links
for each row
execute function public.mentor_links_clear_seed();

revoke all on function public.mentor_links_clear_seed() from public, anon, authenticated;
revoke all on function public.get_mentor_unlock_seeds() from public, anon;
grant execute on function public.get_mentor_unlock_seeds() to authenticated;
