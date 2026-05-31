create table public.user_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  avatar_url text,
  locale text not null default 'en',
  timezone text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.user_profiles enable row level security;

create policy "Users can read only their own profile"
on public.user_profiles
for select
using (id = auth.uid());

create policy "Users can insert only their own profile"
on public.user_profiles
for insert
with check (id = auth.uid());

create policy "Users can update only their own profile"
on public.user_profiles
for update
using (id = auth.uid())
with check (id = auth.uid());

create trigger set_user_profiles_updated_at
before update on public.user_profiles
for each row
execute function public.set_updated_at();
