-- Tests for Phase 12.5 Payload Validation
begin;

do $$
declare
  test_user_id uuid := '00000000-0000-0000-0000-000000000001';
  test_device_id uuid := '11111111-1111-1111-1111-111111111111';
  res jsonb;
begin
  -- Set up auth context
  perform set_config('request.jwt.claims', format('{"sub": "%s"}', test_user_id), true);
  
  -- Test 1: Unknown request-level key
  begin
    res := public.sync_push_v1(jsonb_build_object(
      'deviceId', test_device_id,
      'operations', '[]'::jsonb,
      'hacked_field', true
    ));
    raise exception 'Test 1 failed: Expected exception for unknown request key';
  exception when others then
    if sqlerrm not like '%unknown field%' then
      raise exception 'Test 1 failed with unexpected error: %', sqlerrm;
    end if;
  end;

  -- Test 2: Unknown operation-level key
  res := public.sync_push_v1(jsonb_build_object(
    'deviceId', test_device_id,
    'operations', jsonb_build_array(
      jsonb_build_object(
        'operationId', '22222222-2222-2222-2222-222222222222',
        'tableName', 'app_settings',
        'recordRemoteId', '33333333-3333-3333-3333-333333333333',
        'operationType', 'upsert',
        'payload', jsonb_build_object('key', 'test_key', 'value', 'test_value'),
        'rogue_operation_field', 'hacked'
      )
    )
  ));
  if res->'rejected'->0->>'reason' <> 'unknown_field' then
    raise exception 'Test 2 failed: Expected unknown_field rejection, got %', res->'rejected';
  end if;

  -- Test 3: Unknown payload-level key
  res := public.sync_push_v1(jsonb_build_object(
    'deviceId', test_device_id,
    'operations', jsonb_build_array(
      jsonb_build_object(
        'operationId', '44444444-4444-4444-4444-444444444444',
        'tableName', 'app_settings',
        'recordRemoteId', '55555555-5555-5555-5555-555555555555',
        'operationType', 'upsert',
        'payload', jsonb_build_object('key', 'test_key', 'value', 'test_value', 'is_admin', true)
      )
    )
  ));
  if res->'rejected'->0->>'reason' <> 'unknown_payload_field' then
    raise exception 'Test 3 failed: Expected unknown_payload_field rejection, got %', res->'rejected';
  end if;

  -- Test 4: Invalid date format
  res := public.sync_push_v1(jsonb_build_object(
    'deviceId', test_device_id,
    'operations', jsonb_build_array(
      jsonb_build_object(
        'operationId', '66666666-6666-6666-6666-666666666666',
        'tableName', 'prayer_logs',
        'recordRemoteId', '77777777-7777-7777-7777-777777777777',
        'operationType', 'upsert',
        'payload', jsonb_build_object(
          'local_date', '2023/01/01', -- invalid format
          'prayer_key', 'fajr',
          'fard_status', 'prayed'
        )
      )
    )
  ));
  if res->'rejected'->0->>'reason' <> 'invalid_local_date' then
    raise exception 'Test 4 failed: Expected invalid_local_date rejection, got %', res->'rejected';
  end if;

  -- Test 5: Valid payload syncs correctly
  res := public.sync_push_v1(jsonb_build_object(
    'deviceId', test_device_id,
    'operations', jsonb_build_array(
      jsonb_build_object(
        'operationId', '88888888-8888-8888-8888-888888888888',
        'tableName', 'app_settings',
        'recordRemoteId', '99999999-9999-9999-9999-999999999999',
        'operationType', 'upsert',
        'payload', jsonb_build_object(
          'key', 'theme',
          'value', 'dark'
        )
      )
    )
  ));
  if jsonb_array_length(res->'accepted') <> 1 then
    raise exception 'Test 5 failed: Expected accepted array to have 1 item, got %', res;
  end if;

  -- Test 6: schemaVersion validation
  begin
    res := public.sync_push_v1(jsonb_build_object(
      'deviceId', test_device_id,
      'schemaVersion', 2,
      'operations', '[]'::jsonb
    ));
    raise exception 'Test 6 failed: Expected exception for unsupported schemaVersion';
  exception when others then
    if sqlerrm not like '%unsupported schemaVersion%' then
      raise exception 'Test 6 failed with unexpected error: %', sqlerrm;
    end if;
  end;

  -- Test 7: User ID spoofing attempt (trying to inject owner_user_id)
  res := public.sync_push_v1(jsonb_build_object(
    'deviceId', test_device_id,
    'operations', jsonb_build_array(
      jsonb_build_object(
        'operationId', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
        'tableName', 'app_settings',
        'recordRemoteId', 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
        'operationType', 'upsert',
        'payload', jsonb_build_object(
          'key', 'spoof',
          'value', 'test',
          'user_id', 'ffffffff-ffff-ffff-ffff-ffffffffffff'
        )
      )
    )
  ));
  if res->'rejected'->0->>'reason' <> 'unknown_payload_field' then
    raise exception 'Test 7 failed: Expected user_id spoofing attempt to be rejected as unknown_payload_field, got %', res->'rejected';
  end if;

  raise notice 'All Payload Validation Tests Passed!';
end $$;
rollback;
