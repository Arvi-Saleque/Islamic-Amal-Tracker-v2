-- Migration 0035: Phase 13 Sync Operation Log Retention

-- 1. Add standalone index on processed_at for global retention queries (filtering without user_id)
create index if not exists sync_operation_log_processed_at_idx
on public.sync_operation_log(processed_at);

-- 2. Add cleanup SQL function
-- This is a SECURITY DEFINER function because sync_operation_log has SELECT-only RLS
-- for standard authenticated users, meaning they cannot directly delete logs.
-- Prunes logs older than retention_days (defaults to 90 days).
create or replace function public.cleanup_sync_operation_log(retention_days integer default 90)
returns integer
language plpgsql
security definer
as $$
declare
  deleted_count integer;
begin
  delete from public.sync_operation_log
  where processed_at < now() - (retention_days || ' days')::interval;
  
  get diagnostics deleted_count = row_count;
  return deleted_count;
end;
$$;

comment on function public.cleanup_sync_operation_log(integer) is 'Prunes sync_operation_log entries older than retention_days. Default is 90 days.';
