-- Phase 4 Part C / SYNC-004
-- Make server conflict metadata independent of client/device clocks.
--
-- The push RPC already calls sync_phase6_row_state after accepted writes and
-- when reporting version conflicts. This helper now stamps those responses
-- with PostgreSQL server time instead of echoing the row's client-provided
-- updated_at value. Conflict responses transport the same authoritative value
-- inside serverPayloadJson so older RPC conflict envelopes do not need a broad
-- contract rewrite.

create or replace function public.sync_phase6_row_state(
  table_name text,
  owner_user_id uuid,
  record_id uuid
)
returns jsonb
language plpgsql
volatile
as $$
declare
  state jsonb;
  authoritative_updated_at timestamptz := clock_timestamp();
begin
  if table_name not in (
    'app_settings',
    'tracker_categories',
    'tracker_items',
    'daily_amal_logs',
    'dhikr_items',
    'dhikr_logs',
    'reading_items',
    'reading_logs',
    'prayer_logs',
    'kaza_trackers',
    'kaza_logs',
    'reminder_categories',
    'reminder_rules',
    'dua_user_states'
  ) then
    return null;
  end if;

  execute format(
    'select jsonb_build_object(
       ''serverVersion'', r.version,
       ''serverUpdatedAt'', $3,
       ''serverPayloadJson'',
         (to_jsonb(r) - ''user_id'') ||
         jsonb_build_object(''serverUpdatedAt'', $3)
     )
     from public.%I r
     where r.id = $1 and r.user_id = $2',
    table_name
  )
  into state
  using record_id, owner_user_id, authoritative_updated_at;

  return state;
end;
$$;

comment on function public.sync_phase6_row_state(text, uuid, uuid) is
  'SYNC-004 row-state helper: serverVersion comes from the persisted row while serverUpdatedAt is authoritative PostgreSQL clock time. The same timestamp is nested in serverPayloadJson for conflict envelopes.';

revoke all on function public.sync_phase6_row_state(text, uuid, uuid) from public;
