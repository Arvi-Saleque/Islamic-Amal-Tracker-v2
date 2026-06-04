-- =============================================================================
-- Phase 12.2: Comprehensive RPC Validation Tests
-- =============================================================================
-- Tests the hardening rules implemented in Migration 0029
-- =============================================================================

DO $$
DECLARE
    test_user_id uuid := gen_random_uuid();
    device_id uuid := gen_random_uuid();
    operation_id uuid := gen_random_uuid();
    record_id uuid := gen_random_uuid();
    
    result jsonb;
    rejected jsonb;
BEGIN
    RAISE NOTICE 'Setting up test user...';
    DELETE FROM auth.users WHERE id = test_user_id;
    INSERT INTO auth.users (id, instance_id, email, aud, role, created_at, updated_at)
    VALUES (test_user_id, '00000000-0000-0000-0000-000000000000', 'rpc_test@test.com', 'authenticated', 'authenticated', now(), now());

    SET LOCAL ROLE authenticated;
    EXECUTE format('SET LOCAL request.jwt.claim.sub = %L', test_user_id::text);

    -- -------------------------------------------------------------------------
    -- TEST 1: Unsupported Schema Version
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'TEST 1: Unsupported Schema Version';
    BEGIN
        PERFORM public.sync_push_v1(jsonb_build_object(
            'deviceId', device_id,
            'schemaVersion', 99,
            'operations', '[]'::jsonb
        ));
        RAISE EXCEPTION 'TEST 1 FAILED: Allowed unsupported schema version';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM NOT LIKE '%unsupported schemaVersion%' THEN
            RAISE EXCEPTION 'TEST 1 FAILED: Unexpected error: %', SQLERRM;
        END IF;
    END;

    -- -------------------------------------------------------------------------
    -- TEST 2: Oversized Payload Batch
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'TEST 2: Oversized Payload Batch';
    BEGIN
        -- Generate 51 operations
        PERFORM public.sync_push_v1(jsonb_build_object(
            'deviceId', device_id,
            'schemaVersion', 1,
            'operations', (SELECT jsonb_agg(jsonb_build_object('operationId', gen_random_uuid(), 'tableName', 'app_settings', 'operationType', 'upsert', 'recordRemoteId', gen_random_uuid(), 'payload', '{}'::jsonb)) FROM generate_series(1, 51))
        ));
        RAISE EXCEPTION 'TEST 2 FAILED: Allowed > 50 operations';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM NOT LIKE '%batch exceeds limit%' THEN
            RAISE EXCEPTION 'TEST 2 FAILED: Unexpected error: %', SQLERRM;
        END IF;
    END;

    -- -------------------------------------------------------------------------
    -- TEST 3: Invalid Table
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'TEST 3: Invalid Table Name';
    result := public.sync_push_v1(jsonb_build_object(
        'deviceId', device_id,
        'schemaVersion', 1,
        'operations', jsonb_build_array(
            jsonb_build_object(
                'operationId', operation_id,
                'tableName', 'auth.users', -- Disallowed
                'operationType', 'upsert',
                'recordRemoteId', record_id,
                'payload', '{}'::jsonb
            )
        )
    ));
    rejected := result->'rejected';
    IF jsonb_array_length(rejected) = 0 OR rejected->0->>'code' != 'table_not_allowed' THEN
        RAISE EXCEPTION 'TEST 3 FAILED: Did not reject invalid table';
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 4: Invalid Enum (prayer_logs status)
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'TEST 4: Invalid Enum';
    result := public.sync_push_v1(jsonb_build_object(
        'deviceId', device_id,
        'schemaVersion', 1,
        'operations', jsonb_build_array(
            jsonb_build_object(
                'operationId', gen_random_uuid(),
                'tableName', 'prayer_logs',
                'operationType', 'upsert',
                'recordRemoteId', record_id,
                'payload', jsonb_build_object('local_date', '2026-06-01', 'prayer_key', 'fajr', 'status', 'HACKED')
            )
        )
    ));
    rejected := result->'rejected';
    IF jsonb_array_length(rejected) = 0 OR rejected->0->>'code' != 'invalid_enum' THEN
        RAISE EXCEPTION 'TEST 4 FAILED: Did not reject invalid enum: %', rejected;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 5: Oversized Payload (32KB Limit)
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'TEST 5: Oversized Payload';
    result := public.sync_push_v1(jsonb_build_object(
        'deviceId', device_id,
        'schemaVersion', 1,
        'operations', jsonb_build_array(
            jsonb_build_object(
                'operationId', gen_random_uuid(),
                'tableName', 'app_settings',
                'operationType', 'upsert',
                'recordRemoteId', record_id,
                'payload', jsonb_build_object('key', 'test', 'value', repeat('A', 40000))
            )
        )
    ));
    rejected := result->'rejected';
    IF jsonb_array_length(rejected) = 0 OR rejected->0->>'code' != 'payload_too_large' THEN
        RAISE EXCEPTION 'TEST 5 FAILED: Did not reject oversized payload: %', rejected;
    END IF;

    -- -------------------------------------------------------------------------
    -- TEST 6: Valid Enum accepted
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'TEST 6: Valid Enum Accepted';
    result := public.sync_push_v1(jsonb_build_object(
        'deviceId', device_id,
        'schemaVersion', 1,
        'operations', jsonb_build_array(
            jsonb_build_object(
                'operationId', gen_random_uuid(),
                'tableName', 'prayer_logs',
                'operationType', 'upsert',
                'recordRemoteId', record_id,
                'payload', jsonb_build_object('local_date', '2026-06-01', 'prayer_key', 'fajr', 'status', 'prayed')
            )
        )
    ));
    rejected := result->'rejected';
    IF jsonb_array_length(rejected) > 0 THEN
        RAISE EXCEPTION 'TEST 6 FAILED: Rejected valid payload: %', rejected;
    END IF;
    IF jsonb_array_length(result->'accepted') = 0 THEN
        RAISE EXCEPTION 'TEST 6 FAILED: Did not accept valid payload';
    END IF;

    RAISE NOTICE 'All Phase 12.2 RPC validation assertions passed!';
    
    RAISE EXCEPTION 'ROLLBACK_SUCCESS' USING ERRCODE = 'P0001';

EXCEPTION
    WHEN SQLSTATE 'P0001' AND SQLERRM = 'ROLLBACK_SUCCESS' THEN
        RAISE NOTICE 'Test complete. Transaction rolled back successfully.';
    WHEN OTHERS THEN
        RAISE;
END $$;
