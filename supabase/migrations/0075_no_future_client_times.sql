-- Items added after 6 pm (Bangladesh) vanished until midnight (2026-11-28,
-- user report: "an amal shows for a second and is gone").
--
-- The app sends created_at / updated_at as the phone's local time with no
-- offset ("2026-11-28T18:04:07.000"). The server reads that as UTC, so in
-- Bangladesh every time lands 6 hours in the future. The server row then
-- comes back to the phone on sync, and the item lists show only items made
-- before the end of the chosen day (tracker_repository_items.dart): an item
-- added at 18:04 now looks made at 00:04 tomorrow and is hidden until then.
--
-- This migration, until the app sends UTC itself:
--   1. patches the live public.sync_push_v1_phase9h_base so a client time in
--      the future is taken as now (whatever the phone's time zone; a time in
--      the past is left as it is);
--   2. moves the creation time of items and categories that are already in
--      the future to now, so phones pull them again and show them today.
--
-- The function is patched by text replacement of its live definition, like
-- 0058 and 0071, because the live definition differs from older migration
-- files. Re-running the script changes nothing.

begin;

do $$
declare
  def text := pg_get_functiondef('public.sync_push_v1_phase9h_base(jsonb)'::regprocedure);
  anchor constant text :=
    '      deleted_at_value := coalesce(public.sync_phase6_try_timestamptz(payload->>''deleted_at''), public.sync_phase6_try_timestamptz(payload->>''deletedAt''));';
  marker constant text := '-- 0075: a client time in the future is taken as now';
  found integer;
begin
  if position(marker in def) > 0 then
    raise notice '0075: sync_push_v1_phase9h_base already patched';
    return;
  end if;

  found := (length(def) - length(replace(def, anchor, ''))) / length(anchor);
  if found <> 1 then
    raise exception '0075: expected the deleted_at line once in sync_push_v1_phase9h_base, found %', found;
  end if;

  def := replace(
    def,
    anchor,
    anchor || E'\n' ||
    '      ' || marker || E'\n' ||
    '      if created_at_value > now() then created_at_value := now(); end if;' || E'\n' ||
    '      if updated_at_value > now() then updated_at_value := now(); end if;'
  );
  execute def;
end $$;

-- Items and categories made "in the future": made now. The update bumps
-- server_version (trigger), so every phone pulls them again.
update public.tracker_items set created_at = now()
where created_at > now() + interval '1 minute';

update public.dhikr_items set created_at = now()
where created_at > now() + interval '1 minute';

update public.reading_items set created_at = now()
where created_at > now() + interval '1 minute';

update public.tracker_categories set created_at = now()
where created_at > now() + interval '1 minute';

commit;

-- Check (should be true, and 0 rows in the future):
--   select position('0075: a client time in the future' in
--     pg_get_functiondef('public.sync_push_v1_phase9h_base(jsonb)'::regprocedure)) > 0;
--   select count(*) from public.tracker_items where created_at > now() + interval '1 minute';
