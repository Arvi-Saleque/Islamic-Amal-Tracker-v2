create table if not exists public.user_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  avatar_url text,
  locale text not null default 'en',
  timezone text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.user_profiles enable row level security;

drop policy if exists "Users can read only their own profile" on public.user_profiles;
create policy "Users can read only their own profile"
on public.user_profiles
for select
using (id = auth.uid());

drop policy if exists "Users can insert only their own profile" on public.user_profiles;
create policy "Users can insert only their own profile"
on public.user_profiles
for insert
with check (id = auth.uid());

drop policy if exists "Users can update only their own profile" on public.user_profiles;
create policy "Users can update only their own profile"
on public.user_profiles
for update
using (id = auth.uid())
with check (id = auth.uid());

drop trigger if exists set_user_profiles_updated_at on public.user_profiles;
create trigger set_user_profiles_updated_at
before update on public.user_profiles
for each row
execute function public.set_updated_at();
