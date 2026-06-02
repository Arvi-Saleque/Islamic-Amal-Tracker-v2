-- Migration 0006: Phase 4.3 Definition Tables

--------------------------------------------------------------------------------
-- 1. tracker_categories
--------------------------------------------------------------------------------
create table if not exists public.tracker_categories (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  name text not null check (char_length(name) > 0),
  description text,
  icon_key text,
  color_key text,
  sort_order integer not null default 0,
  is_default boolean not null default false,
  is_archived boolean not null default false,
  metadata_json jsonb not null default '{}'::jsonb
);

create index if not exists tracker_categories_user_id_idx on public.tracker_categories(user_id);
create index if not exists tracker_categories_user_id_updated_at_idx on public.tracker_categories(user_id, updated_at);
create index if not exists tracker_categories_user_id_deleted_at_idx on public.tracker_categories(user_id, deleted_at);
create index if not exists tracker_categories_user_id_sort_order_idx on public.tracker_categories(user_id, sort_order);

alter table public.tracker_categories enable row level security;

drop policy if exists "Users can select own tracker_categories" on public.tracker_categories;
create policy "Users can select own tracker_categories" on public.tracker_categories for select using (user_id = auth.uid());
drop policy if exists "Users can insert own tracker_categories" on public.tracker_categories;
create policy "Users can insert own tracker_categories" on public.tracker_categories for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own tracker_categories" on public.tracker_categories;
create policy "Users can update own tracker_categories" on public.tracker_categories for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own tracker_categories" on public.tracker_categories;
create policy "Users can delete own tracker_categories" on public.tracker_categories for delete using (user_id = auth.uid());

drop trigger if exists set_tracker_categories_updated_at on public.tracker_categories;
create trigger set_tracker_categories_updated_at
  before update on public.tracker_categories
  for each row execute function public.set_updated_at();


--------------------------------------------------------------------------------
-- 2. tracker_items
--------------------------------------------------------------------------------
create table if not exists public.tracker_items (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  category_id uuid references public.tracker_categories(id) on delete set null,
  title text not null check (char_length(title) > 0),
  description text,
  tracking_type text,
  target_count integer check (target_count is null or target_count >= 0),
  unit text,
  schedule_json jsonb not null default '{}'::jsonb,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  is_default boolean not null default false,
  metadata_json jsonb not null default '{}'::jsonb
);

create index if not exists tracker_items_user_id_idx on public.tracker_items(user_id);
create index if not exists tracker_items_user_id_updated_at_idx on public.tracker_items(user_id, updated_at);
create index if not exists tracker_items_user_id_deleted_at_idx on public.tracker_items(user_id, deleted_at);
create index if not exists tracker_items_user_id_category_id_idx on public.tracker_items(user_id, category_id);
create index if not exists tracker_items_user_id_sort_order_idx on public.tracker_items(user_id, sort_order);

alter table public.tracker_items enable row level security;

drop policy if exists "Users can select own tracker_items" on public.tracker_items;
create policy "Users can select own tracker_items" on public.tracker_items for select using (user_id = auth.uid());
drop policy if exists "Users can insert own tracker_items" on public.tracker_items;
create policy "Users can insert own tracker_items" on public.tracker_items for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own tracker_items" on public.tracker_items;
create policy "Users can update own tracker_items" on public.tracker_items for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own tracker_items" on public.tracker_items;
create policy "Users can delete own tracker_items" on public.tracker_items for delete using (user_id = auth.uid());

drop trigger if exists set_tracker_items_updated_at on public.tracker_items;
create trigger set_tracker_items_updated_at
  before update on public.tracker_items
  for each row execute function public.set_updated_at();


--------------------------------------------------------------------------------
-- 3. dhikr_items
--------------------------------------------------------------------------------
create table if not exists public.dhikr_items (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  title text not null check (char_length(title) > 0),
  arabic_text text,
  transliteration text,
  translation text,
  target_count integer check (target_count is null or target_count >= 0),
  schedule_json jsonb not null default '{}'::jsonb,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  is_default boolean not null default false,
  metadata_json jsonb not null default '{}'::jsonb
);

create index if not exists dhikr_items_user_id_idx on public.dhikr_items(user_id);
create index if not exists dhikr_items_user_id_updated_at_idx on public.dhikr_items(user_id, updated_at);
create index if not exists dhikr_items_user_id_deleted_at_idx on public.dhikr_items(user_id, deleted_at);
create index if not exists dhikr_items_user_id_sort_order_idx on public.dhikr_items(user_id, sort_order);

alter table public.dhikr_items enable row level security;

drop policy if exists "Users can select own dhikr_items" on public.dhikr_items;
create policy "Users can select own dhikr_items" on public.dhikr_items for select using (user_id = auth.uid());
drop policy if exists "Users can insert own dhikr_items" on public.dhikr_items;
create policy "Users can insert own dhikr_items" on public.dhikr_items for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own dhikr_items" on public.dhikr_items;
create policy "Users can update own dhikr_items" on public.dhikr_items for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own dhikr_items" on public.dhikr_items;
create policy "Users can delete own dhikr_items" on public.dhikr_items for delete using (user_id = auth.uid());

drop trigger if exists set_dhikr_items_updated_at on public.dhikr_items;
create trigger set_dhikr_items_updated_at
  before update on public.dhikr_items
  for each row execute function public.set_updated_at();


--------------------------------------------------------------------------------
-- 4. reading_items
--------------------------------------------------------------------------------
create table if not exists public.reading_items (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  title text not null check (char_length(title) > 0),
  source_type text,
  target_amount integer check (target_amount is null or target_amount >= 0),
  unit text,
  schedule_json jsonb not null default '{}'::jsonb,
  sort_order integer not null default 0,
  is_active boolean not null default true,
  is_default boolean not null default false,
  metadata_json jsonb not null default '{}'::jsonb
);

create index if not exists reading_items_user_id_idx on public.reading_items(user_id);
create index if not exists reading_items_user_id_updated_at_idx on public.reading_items(user_id, updated_at);
create index if not exists reading_items_user_id_deleted_at_idx on public.reading_items(user_id, deleted_at);
create index if not exists reading_items_user_id_sort_order_idx on public.reading_items(user_id, sort_order);

alter table public.reading_items enable row level security;

drop policy if exists "Users can select own reading_items" on public.reading_items;
create policy "Users can select own reading_items" on public.reading_items for select using (user_id = auth.uid());
drop policy if exists "Users can insert own reading_items" on public.reading_items;
create policy "Users can insert own reading_items" on public.reading_items for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own reading_items" on public.reading_items;
create policy "Users can update own reading_items" on public.reading_items for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own reading_items" on public.reading_items;
create policy "Users can delete own reading_items" on public.reading_items for delete using (user_id = auth.uid());

drop trigger if exists set_reading_items_updated_at on public.reading_items;
create trigger set_reading_items_updated_at
  before update on public.reading_items
  for each row execute function public.set_updated_at();


--------------------------------------------------------------------------------
-- 5. reminder_categories
--------------------------------------------------------------------------------
create table if not exists public.reminder_categories (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  title text not null check (char_length(title) > 0),
  type text,
  sort_order integer not null default 0,
  is_system boolean not null default false,
  metadata_json jsonb not null default '{}'::jsonb
);

create index if not exists reminder_categories_user_id_idx on public.reminder_categories(user_id);
create index if not exists reminder_categories_user_id_updated_at_idx on public.reminder_categories(user_id, updated_at);
create index if not exists reminder_categories_user_id_deleted_at_idx on public.reminder_categories(user_id, deleted_at);
create index if not exists reminder_categories_user_id_sort_order_idx on public.reminder_categories(user_id, sort_order);

alter table public.reminder_categories enable row level security;

drop policy if exists "Users can select own reminder_categories" on public.reminder_categories;
create policy "Users can select own reminder_categories" on public.reminder_categories for select using (user_id = auth.uid());
drop policy if exists "Users can insert own reminder_categories" on public.reminder_categories;
create policy "Users can insert own reminder_categories" on public.reminder_categories for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own reminder_categories" on public.reminder_categories;
create policy "Users can update own reminder_categories" on public.reminder_categories for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own reminder_categories" on public.reminder_categories;
create policy "Users can delete own reminder_categories" on public.reminder_categories for delete using (user_id = auth.uid());

drop trigger if exists set_reminder_categories_updated_at on public.reminder_categories;
create trigger set_reminder_categories_updated_at
  before update on public.reminder_categories
  for each row execute function public.set_updated_at();


--------------------------------------------------------------------------------
-- 6. reminder_rules
--------------------------------------------------------------------------------
create table if not exists public.reminder_rules (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  version integer not null default 1 check (version >= 1),
  source_device_id uuid,
  
  category_id uuid references public.reminder_categories(id) on delete set null,
  title text not null check (char_length(title) > 0),
  reminder_type text not null,
  anchor_type text,
  anchor_key text,
  offset_minutes integer,
  fixed_time text,
  days_of_week_json jsonb not null default '[]'::jsonb,
  enabled boolean not null default true,
  sound_profile text,
  vibration_enabled boolean not null default true,
  full_screen_enabled boolean not null default false,
  snooze_enabled boolean not null default true,
  metadata_json jsonb not null default '{}'::jsonb
);

create index if not exists reminder_rules_user_id_idx on public.reminder_rules(user_id);
create index if not exists reminder_rules_user_id_updated_at_idx on public.reminder_rules(user_id, updated_at);
create index if not exists reminder_rules_user_id_deleted_at_idx on public.reminder_rules(user_id, deleted_at);
create index if not exists reminder_rules_user_id_category_id_idx on public.reminder_rules(user_id, category_id);

alter table public.reminder_rules enable row level security;

drop policy if exists "Users can select own reminder_rules" on public.reminder_rules;
create policy "Users can select own reminder_rules" on public.reminder_rules for select using (user_id = auth.uid());
drop policy if exists "Users can insert own reminder_rules" on public.reminder_rules;
create policy "Users can insert own reminder_rules" on public.reminder_rules for insert with check (user_id = auth.uid());
drop policy if exists "Users can update own reminder_rules" on public.reminder_rules;
create policy "Users can update own reminder_rules" on public.reminder_rules for update using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "Users can delete own reminder_rules" on public.reminder_rules;
create policy "Users can delete own reminder_rules" on public.reminder_rules for delete using (user_id = auth.uid());

drop trigger if exists set_reminder_rules_updated_at on public.reminder_rules;
create trigger set_reminder_rules_updated_at
  before update on public.reminder_rules
  for each row execute function public.set_updated_at();
