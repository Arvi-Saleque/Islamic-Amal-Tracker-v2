-- =============================================================================
-- Phase 12.3: Pull and Restore Validation Tests
-- =============================================================================

DO $$
DECLARE
    user_a uuid := gen_random_uuid();
    user_b uuid := gen_random_uuid();
    device_a uuid := gen_random_uuid();
    device_b uuid := gen_random_uuid();
    
    result jsonb;
    changes jsonb;
    tables jsonb;
    item jsonb;
BEGIN
    RAISE NOTICE 'Setting up test users...';
    
    -- Setup User A
    DELETE FROM auth.users WHERE id = user_a;
    INSERT INTO auth.users (id, instance_id, email, aud, role, created_at, updated_at)
    VALUES (user_a, '00000000-0000-0000-0000-000000000000', 'usera@test.com', 'authenticated', 'authenticated', now(), now());

    -- Setup User B
    DELETE FROM auth.users WHERE id = user_b;
    INSERT INTO auth.users (id, instance_id, email, aud, role, created_at, updated_at)
    VALUES (user_b, '00000000-0000-0000-0000-000000000000', 'userb@test.com', 'authenticated', 'authenticated', now(), now());

    -- Insert seed data for User A and User B using elevated privileges to bypass RLS
    INSERT INTO public.prayer_logs (id, user_id, prayer_key, status, local_date, created_at, updated_at, server_version)
    VALUES 
        (gen_random_uuid(), user_a, 'fajr', 'prayed', '2026-06-01', now(), now(), 1),
        (gen_random_uuid(), user_b, 'fajr', 'missed', '2026-06-01', now(), now(), 1);

    INSERT INTO public.reflection_logs (id, user_id, content, local_date, created_at, updated_at, server_version)
    VALUES 
        (gen_random_uuid(), user_a, 'User A Secret', '2026-06-01', now(), now(), 1),
        (gen_random_uuid(), user_b, 'User B Secret', '2026-06-01', now(), now(), 1);

    -- Switch context to User A
    SET LOCAL ROLE authenticated;
    EXECUTE format('SET LOCAL request.jwt.claim.sub = %L', user_a::text);

    -- -------------------------------------------------------------------------
    -- TEST 1: Unsupported Schema Version (sync_pull_v1)
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'TEST 1: Unsupported Schema Version';
    BEGIN
        PERFORM public.sync_pull_v1(jsonb_build_object(
            'deviceId', device_a,
            'schemaVersion', 99,
            'sinceCursor', '0'
        ));
        RAISE EXCEPTION 'TEST 1 FAILED: Allowed unsupported schema version';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM NOT LIKE '%unsupported schemaVersion%' THEN
            RAISE EXCEPTION 'TEST 1 FAILED: Unexpected error: %', SQLERRM;
        END IF;
    END;

    -- -------------------------------------------------------------------------
    -- TEST 2: Invalid Device ID (sync_pull_v1)
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'TEST 2: Invalid Device ID';
    BEGIN
        PERFORM public.sync_pull_v1(jsonb_build_object(
            'deviceId', 'not-a-uuid',
            'schemaVersion', 1,
            'sinceCursor', '0'
        ));
        RAISE EXCEPTION 'TEST 2 FAILED: Allowed invalid device ID';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM NOT LIKE '%requires a valid deviceId UUID%' THEN
            RAISE EXCEPTION 'TEST 2 FAILED: Unexpected error: %', SQLERRM;
        END IF;
    END;

    -- -------------------------------------------------------------------------
    -- TEST 3: User A pulls changes, should ONLY see User A data
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'TEST 3: Cross-User Isolation (Pull)';
    result := public.sync_pull_v1(jsonb_build_object(
        'deviceId', device_a,
        'schemaVersion', 1,
        'sinceCursor', '0'
    ));
    
    changes := result->'changes';
    IF jsonb_array_length(changes) = 0 THEN
        RAISE EXCEPTION 'TEST 3 FAILED: Received no data for User A';
    END IF;

    FOR item IN SELECT * FROM jsonb_array_elements(changes)
    LOOP
        IF (item->'payload'->>'user_id') != user_a::text THEN
            RAISE EXCEPTION 'TEST 3 FAILED: User A received data belonging to %', item->'payload'->>'user_id';
        END IF;
        IF (item->'payload'->>'content') = 'User B Secret' THEN
            RAISE EXCEPTION 'TEST 3 FAILED: User A received User B Secret reflection';
        END IF;
    END LOOP;

    -- -------------------------------------------------------------------------
    -- TEST 4: User B runs bootstrap restore, should ONLY see User B data
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'TEST 4: Cross-User Isolation (Bootstrap)';
    
    -- Switch context to User B
    EXECUTE format('SET LOCAL request.jwt.claim.sub = %L', user_b::text);

    result := public.sync_bootstrap_restore_v1(device_b::text, 1);
    tables := result->'tables';
    
    -- Check prayer logs
    FOR item IN SELECT * FROM jsonb_array_elements(tables->'prayer_logs')
    LOOP
        IF (item->>'user_id') != user_b::text THEN
            RAISE EXCEPTION 'TEST 4 FAILED: User B received prayer_logs data belonging to %', item->>'user_id';
        END IF;
    END LOOP;

    -- Check reflection logs
    FOR item IN SELECT * FROM jsonb_array_elements(tables->'reflection_logs')
    LOOP
        IF (item->>'user_id') != user_b::text THEN
            RAISE EXCEPTION 'TEST 4 FAILED: User B received reflection_logs data belonging to %', item->>'user_id';
        END IF;
        IF (item->>'content') = 'User A Secret' THEN
            RAISE EXCEPTION 'TEST 4 FAILED: User B received User A Secret reflection';
        END IF;
    END LOOP;

    RAISE NOTICE 'All Phase 12.3 pull/restore assertions passed!';
    
    RAISE EXCEPTION 'ROLLBACK_SUCCESS' USING ERRCODE = 'P0001';

EXCEPTION
    WHEN SQLSTATE 'P0001' AND SQLERRM = 'ROLLBACK_SUCCESS' THEN
        RAISE NOTICE 'Test complete. Transaction rolled back successfully.';
    WHEN OTHERS THEN
        RAISE;
END $$;
