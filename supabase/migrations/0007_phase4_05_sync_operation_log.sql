-- Migration 0007: Phase 4.5 Sync Operation Log

create table if not exists public.sync_operation_log (
  operation_id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  device_id uuid,
  table_name text not null check (char_length(table_name) > 0),
  record_id uuid not null,
  operation_type text not null check (operation_type in ('upsert', 'delete')),
  processed_at timestamptz not null default now(),
  metadata_json jsonb not null default '{}'::jsonb
);

create index if not exists sync_operation_log_user_id_idx on public.sync_operation_log(user_id);
create index if not exists sync_operation_log_user_id_processed_at_idx on public.sync_operation_log(user_id, processed_at);
create index if not exists sync_operation_log_user_id_table_name_idx on public.sync_operation_log(user_id, table_name);
create index if not exists sync_operation_log_user_id_record_id_idx on public.sync_operation_log(user_id, record_id);
create index if not exists sync_operation_log_device_id_idx on public.sync_operation_log(device_id);

alter table public.sync_operation_log enable row level security;

-- Option A: Conservative RLS
-- This table is backend/sync-internal. The mobile user should not mutate it directly 
-- via standard authenticated PostgREST calls. Mutations will be owned by Supabase 
-- RPC or Edge Functions.
-- We only grant SELECT access for potential future client-side diagnostics.
drop policy if exists "Users can view own sync operation logs" on public.sync_operation_log;
create policy "Users can view own sync operation logs" 
on public.sync_operation_log 
for select 
using (user_id = auth.uid());
