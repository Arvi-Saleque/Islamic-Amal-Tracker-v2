-- Migration 0069: the built-in routine time "duha" (routine times plan,
-- 2026-11-19). Apply before releasing an app version that has it.
--
-- 1. sync_routine_slot_valid accepts "duha" (tracker_items.routine_slot,
--    plan_tasks.time_key and focus_sessions.time_key all use it). Without
--    it an item in Duha is rejected (invalid_enum), as tahajjud was in June.
-- 2. plan_blocks.builtin_key accepts "duha" (the check constraint).
-- 3. The live public.sync_push_planner_v1 (0064 version) lists "duha" in
--    builtin_keys. Patched by text replacement like 0060-0064: CRLF is
--    normalized first, the anchor must be found exactly once (else the
--    script stops and nothing changes), and a re-run is a no-op.
--
-- Nothing else changes. Older app versions never send "duha"; they show an
-- item in Duha under "any time".

begin;

--------------------------------------------------------------------------------
-- 1. routine_slot validation
--------------------------------------------------------------------------------

create or replace function public.sync_routine_slot_valid(val text)
returns boolean
language sql
immutable parallel safe
as $$
  select val is null
    or btrim(val) = ''
    or (
      char_length(val) <= 2000
      and not exists (
        select 1
        from unnest(string_to_array(val, ',')) as part(p)
        where not (
          btrim(p) = any (array['tahajjud', 'after_fajr', 'duha', 'morning', 'after_dhuhr', 'after_asr', 'after_maghrib', 'after_isha', 'before_sleep', 'friday'])
          or btrim(p) ~ '^time:[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
        )
      )
    );
$$;

--------------------------------------------------------------------------------
-- 2. plan_blocks.builtin_key
--------------------------------------------------------------------------------

alter table public.plan_blocks drop constraint if exists plan_blocks_builtin_key_check;
alter table public.plan_blocks add constraint plan_blocks_builtin_key_check check (
  builtin_key is null
  or builtin_key in ('tahajjud', 'after_fajr', 'duha', 'after_dhuhr', 'after_asr', 'after_maghrib', 'after_isha', 'before_sleep', 'friday')
);

--------------------------------------------------------------------------------
-- 3. Planner push: builtin_keys
--------------------------------------------------------------------------------

do $$
declare
  definition text;
  anchor constant text :=
    'builtin_keys constant text[] := array[''tahajjud'', ''after_fajr'', ''after_dhuhr''';
  replacement constant text :=
    'builtin_keys constant text[] := array[''tahajjud'', ''after_fajr'', ''duha'', ''after_dhuhr''';
  occurrences integer;
begin
  definition := pg_get_functiondef('public.sync_push_planner_v1(jsonb)'::regprocedure);
  if position(replacement in definition) > 0 then
    return;
  end if;
  definition := replace(definition, E'\r\n', E'\n');
  occurrences := (length(definition) - length(replace(definition, anchor, ''))) / length(anchor);
  if occurrences <> 1 then
    raise exception 'sync_push_planner_v1: builtin_keys anchor found % times', occurrences;
  end if;
  execute replace(definition, anchor, replacement);
end;
$$;

commit;

-- Check afterwards (all should be true):
--   select public.sync_routine_slot_valid('duha') and public.sync_routine_slot_valid('after_fajr,duha') and not public.sync_routine_slot_valid('noon');
--   select position('''duha''' in pg_get_functiondef('public.sync_push_planner_v1(jsonb)'::regprocedure)) > 0;
--   select position('duha' in pg_get_constraintdef((select oid from pg_constraint where conname = 'plan_blocks_builtin_key_check'))) > 0;
