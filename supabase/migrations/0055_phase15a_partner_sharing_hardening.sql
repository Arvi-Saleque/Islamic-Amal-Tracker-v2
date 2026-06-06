-- Migration 0055: Phase 15A Partner Sharing Hardening
-- Locks partner stats snapshots and partner connections behind RPC-only writes.

create or replace function public.partner_stats_payload_contains_sensitive_key(payload jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  with recursive walk(value) as (
    select payload
    union all
    select child.value
    from walk
    cross join lateral (
      select entry.value
      from jsonb_each(
        case when jsonb_typeof(walk.value) = 'object' then walk.value else '{}'::jsonb end
      ) as entry(key, value)
      union all
      select item.value
      from jsonb_array_elements(
        case when jsonb_typeof(walk.value) = 'array' then walk.value else '[]'::jsonb end
      ) as item(value)
    ) as child(value)
  )
  select exists (
    select 1
    from walk
    cross join lateral jsonb_object_keys(
      case when jsonb_typeof(walk.value) = 'object' then walk.value else '{}'::jsonb end
    ) as key_name(key)
    where lower(key_name.key) in (
      'note',
      'notes',
      'private_note',
      'private_notes',
      'raw_logs',
      'logs',
      'reflection',
      'gunah',
      'auth',
      'token',
      'device_id',
      'sync_metadata',
      'location',
      'settings',
      'reminder',
      'latitude',
      'longitude',
      'address'
    )
  );
$$;

comment on function public.partner_stats_payload_contains_sensitive_key(jsonb) is
  'Internal validation helper for partner stats snapshots. Rejects sensitive keys anywhere in a JSON payload before sharing.';

revoke insert, update, delete on public.partner_stats_snapshots from authenticated;
grant select on public.partner_stats_snapshots to authenticated;

drop policy if exists "Users can insert own partner stats snapshots" on public.partner_stats_snapshots;
drop policy if exists "Users can update own partner stats snapshots" on public.partner_stats_snapshots;
drop policy if exists "Users can delete own partner stats snapshots" on public.partner_stats_snapshots;

alter table public.partner_stats_snapshots
drop constraint if exists partner_stats_snapshots_no_sensitive_payload_check;

alter table public.partner_stats_snapshots
add constraint partner_stats_snapshots_no_sensitive_payload_check
check (not public.partner_stats_payload_contains_sensitive_key(payload_json))
not valid;

revoke insert on public.partner_connections from authenticated;
grant select on public.partner_connections to authenticated;

drop policy if exists "Users can insert outgoing partner requests" on public.partner_connections;

revoke all on function public.partner_stats_payload_contains_sensitive_key(jsonb) from public;
grant execute on function public.search_user_for_partner(text) to authenticated;
grant execute on function public.send_partner_request(text) to authenticated;
grant execute on function public.respond_partner_request(uuid, boolean) to authenticated;
grant execute on function public.remove_partner_connection(uuid) to authenticated;
grant execute on function public.get_partner_status() to authenticated;
grant execute on function public.upsert_my_partner_stats_snapshot(text, date, jsonb) to authenticated;
grant execute on function public.get_partner_stats_snapshot(text, date) to authenticated;
