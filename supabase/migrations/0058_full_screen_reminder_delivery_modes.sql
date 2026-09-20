-- Allow canonical Silent/Gentle full-screen reminder delivery modes.

update public.reminder_rules
set delivery_mode = 'silent_full_screen'
where delivery_mode = 'muted_alarm';

update public.reminder_rules
set delivery_mode = 'gentle_full_screen'
where delivery_mode = 'gentle_beep_full_screen';

do $$
declare
  function_definition text;
  old_allowlist constant text :=
    'array[''silent_notification'', ''gentle_beep'', ''strong_alarm'']';
  new_allowlist constant text :=
    'array[''silent_notification'', ''gentle_beep'', ''silent_full_screen'', ''gentle_full_screen'', ''strong_alarm'']';
begin
  select pg_get_functiondef(p.oid)
  into function_definition
  from pg_proc p
  join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public'
    and p.proname = 'sync_push_v1'
    and pg_get_function_identity_arguments(p.oid) = 'jsonb';

  if function_definition is null then
    raise exception 'public.sync_push_v1(jsonb) was not found';
  end if;

  if position(new_allowlist in function_definition) > 0 then
    return;
  end if;

  if position(old_allowlist in function_definition) = 0 then
    raise exception 'sync_push_v1 delivery_mode allowlist contract changed';
  end if;

  function_definition := replace(
    function_definition,
    old_allowlist,
    new_allowlist
  );
  execute function_definition;
end;
$$;
