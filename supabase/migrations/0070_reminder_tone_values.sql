-- Migration 0070: reminder_rules.tone accepts the app's tone values
-- (2026-11-22).
--
-- The app has stored the reminder sound as tone = 'default' | 'beep' |
-- 'azan' since June 2026 (ReminderTone), but the push validation in
-- public.sync_push_v1 (0040 version) still allowed only 'gentle', 'normal'
-- and 'strong'. Every reminder rule with a new tone was rejected
-- ("invalid_enum: Invalid tone."), stayed in the outbox, never synced and
-- blocked sign-out. This adds the three values and keeps the old ones
-- (older rows and older app versions). (delivery_mode's full-screen values
-- came in 0058.)
--
-- Patched by text replacement like 0059 and 0069: CRLF is normalized first,
-- the anchor must be found exactly once (else the script stops and nothing
-- changes), and a re-run is a no-op. The column has no check constraint.

begin;

do $$
declare
  definition text;
  anchors constant text[] := array[
    'public.sync_phase12_validate_enum(payload->>''tone'', array[''gentle'', ''normal'', ''strong''])'
  ];
  replacements constant text[] := array[
    'public.sync_phase12_validate_enum(payload->>''tone'', array[''gentle'', ''normal'', ''strong'', ''default'', ''beep'', ''azan''])'
  ];
  occurrences integer;
  changed boolean := false;
begin
  definition := replace(
    pg_get_functiondef('public.sync_push_v1(jsonb)'::regprocedure),
    E'\r\n',
    E'\n'
  );
  for i in 1 .. array_length(anchors, 1) loop
    if position(replacements[i] in definition) > 0 then
      continue;
    end if;
    occurrences :=
      (length(definition) - length(replace(definition, anchors[i], ''))) / length(anchors[i]);
    if occurrences <> 1 then
      raise exception 'sync_push_v1: anchor % found % times', i, occurrences;
    end if;
    definition := replace(definition, anchors[i], replacements[i]);
    changed := true;
  end loop;
  if changed then
    execute definition;
  end if;
end;
$$;

commit;

-- Check afterwards (should be true):
--   select position('''azan''' in pg_get_functiondef('public.sync_push_v1(jsonb)'::regprocedure)) > 0;
