-- Migration 0085: content filter, short-video screens.
-- The phone closes YouTube Shorts / Instagram Reels by the screen's view id
-- (accessibility). Apps rename those ids now and then; this table lets the
-- owner add a new one without an app update. The app has its own built-in
-- list and works without this table. Nothing about users is stored here.
-- Read by everyone (also guests) only through the function below; written
-- only by the owner in the SQL Editor.

create table if not exists public.content_filter_selectors (
  id uuid primary key default gen_random_uuid(),
  package_name text not null,
  view_id text not null,
  kind text not null default 'shorts',
  active boolean not null default true,
  note text null,
  created_at timestamptz not null default now(),
  constraint content_filter_selectors_kind_check check (kind in ('shorts')),
  constraint content_filter_selectors_package_check check (package_name ~ '^[A-Za-z0-9_.]{3,120}$'),
  constraint content_filter_selectors_view_id_check check (
    char_length(view_id) <= 200 and view_id like package_name || ':id/%'
  ),
  constraint content_filter_selectors_unique unique (package_name, view_id)
);

comment on table public.content_filter_selectors is
  'Short-video screens (package and view id) the content filter closes or limits. Owner-maintained; no user data.';

alter table public.content_filter_selectors enable row level security;
revoke all on public.content_filter_selectors from anon, authenticated;

create or replace function public.get_content_filter_selectors()
returns table (package_name text, view_id text, kind text)
language sql
stable
security definer
set search_path = ''
as $$
  select s.package_name, s.view_id, s.kind
  from public.content_filter_selectors as s
  where s.active
  order by s.package_name, s.view_id
  limit 200;
$$;

revoke all on function public.get_content_filter_selectors() from public;
grant execute on function public.get_content_filter_selectors() to anon, authenticated;

-- Example (owner, when YouTube renames its Shorts screen):
-- insert into public.content_filter_selectors (package_name, view_id, note)
-- values ('com.google.android.youtube', 'com.google.android.youtube:id/new_reel_id', 'YouTube 20.x')
-- on conflict do nothing;
