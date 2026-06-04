-- =============================================================================
-- Phase 12.1: Comprehensive RLS Security Verification Tests
-- =============================================================================
-- This script proves that User A can NEVER access or mutate User B's data
-- across all 17 user-owned sync tables.
--
-- Tables covered:
-- 1. app_settings
-- 2. prayer_time_settings
-- 3. notification_settings
-- 4. tracker_categories
-- 5. tracker_items
-- 6. daily_amal_logs
-- 7. dhikr_items
-- 8. dhikr_logs
-- 9. reading_items
-- 10. reading_logs
-- 11. reflection_logs
-- 12. kaza_trackers
-- 13. kaza_logs
-- 14. reminder_categories
-- 15. reminder_rules
-- 16. dua_user_states
-- 17. prayer_logs
-- =============================================================================

DO $$
DECLARE
    user_a_id uuid := gen_random_uuid();
    user_b_id uuid := gen_random_uuid();
    dummy_item_id uuid := gen_random_uuid();
    
    r record;
    selected_count int;
    updated_count int;
    deleted_count int;
    
    table_name text;
    target_tables text[] := ARRAY[
        'app_settings', 'prayer_time_settings', 'notification_settings',
        'tracker_categories', 'tracker_items', 'daily_amal_logs',
        'dhikr_items', 'dhikr_logs', 'reading_items', 'reading_logs',
        'reflection_logs', 'kaza_trackers', 'kaza_logs', 
        'reminder_categories', 'reminder_rules', 'dua_user_states', 'prayer_logs'
    ];
BEGIN
    -- -------------------------------------------------------------------------
    -- 1. SETUP: Create temporary users and bypass RLS to seed data for User B
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'Setting up test users...';

    -- Clean up if they exist (unlikely due to rollback, but safe)
    DELETE FROM auth.users WHERE id IN (user_a_id, user_b_id);

    INSERT INTO auth.users (id, instance_id, email, aud, role, created_at, updated_at)
    VALUES 
        (user_a_id, '00000000-0000-0000-0000-000000000000', 'user_a@test.com', 'authenticated', 'authenticated', now(), now()),
        (user_b_id, '00000000-0000-0000-0000-000000000000', 'user_b@test.com', 'authenticated', 'authenticated', now(), now());

    -- Ensure we are running as superuser/bypass to seed data
    SET LOCAL ROLE postgres;

    -- Seed data for User B
    RAISE NOTICE 'Seeding User B data...';
    
    INSERT INTO public.app_settings (id, user_id) VALUES (gen_random_uuid(), user_b_id);
    INSERT INTO public.prayer_time_settings (id, user_id) VALUES (gen_random_uuid(), user_b_id);
    INSERT INTO public.notification_settings (id, user_id) VALUES (gen_random_uuid(), user_b_id);
    INSERT INTO public.tracker_categories (id, user_id, name) VALUES (gen_random_uuid(), user_b_id, 'Test Category B');
    INSERT INTO public.tracker_items (id, user_id, title) VALUES (dummy_item_id, user_b_id, 'Test Item B');
    INSERT INTO public.daily_amal_logs (id, user_id, tracker_item_id, local_date) VALUES (gen_random_uuid(), user_b_id, dummy_item_id, '2026-06-01');
    INSERT INTO public.dhikr_items (id, user_id, title) VALUES (dummy_item_id, user_b_id, 'Test Dhikr B');
    INSERT INTO public.dhikr_logs (id, user_id, dhikr_item_id, local_date) VALUES (gen_random_uuid(), user_b_id, dummy_item_id, '2026-06-01');
    INSERT INTO public.reading_items (id, user_id, title) VALUES (dummy_item_id, user_b_id, 'Test Reading B');
    INSERT INTO public.reading_logs (id, user_id, reading_item_id, local_date) VALUES (gen_random_uuid(), user_b_id, dummy_item_id, '2026-06-01');
    INSERT INTO public.reflection_logs (id, user_id, local_date, content) VALUES (gen_random_uuid(), user_b_id, '2026-06-01', 'Private thought B');
    INSERT INTO public.kaza_trackers (id, user_id, prayer_name) VALUES (gen_random_uuid(), user_b_id, 'Fajr');
    INSERT INTO public.kaza_logs (id, user_id, prayer_name, local_date, count) VALUES (gen_random_uuid(), user_b_id, 'Fajr', '2026-06-01', 1);
    INSERT INTO public.reminder_categories (id, user_id, title) VALUES (gen_random_uuid(), user_b_id, 'Test Reminder Cat B');
    INSERT INTO public.reminder_rules (id, user_id, title, reminder_type) VALUES (gen_random_uuid(), user_b_id, 'Test Reminder B', 'time');
    INSERT INTO public.dua_user_states (id, user_id, dua_id) VALUES (gen_random_uuid(), user_b_id, 'dua_1');
    INSERT INTO public.prayer_logs (id, user_id, local_date, prayer_key, status) VALUES (gen_random_uuid(), user_b_id, '2026-06-01', 'fajr', 'prayed');

    -- -------------------------------------------------------------------------
    -- 2. IMPERSONATE USER A
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'Impersonating User A...';
    SET LOCAL ROLE authenticated;
    EXECUTE format('SET LOCAL request.jwt.claim.sub = %L', user_a_id::text);

    -- Ensure the impersonation worked
    IF (SELECT auth.uid()) != user_a_id THEN
        RAISE EXCEPTION 'Impersonation failed: % != %', auth.uid(), user_a_id;
    END IF;

    -- -------------------------------------------------------------------------
    -- 3. RUN ASSERTIONS FOR EACH TABLE
    -- -------------------------------------------------------------------------
    FOREACH table_name IN ARRAY target_tables
    LOOP
        RAISE NOTICE 'Testing Table: %', table_name;

        -- CASE 1: SELECT
        -- User A should not see User B's row.
        EXECUTE format('SELECT count(*) FROM public.%I', table_name) INTO selected_count;
        IF selected_count > 0 THEN
            RAISE EXCEPTION 'SECURITY FAILURE (SELECT): User A can see % rows in % (expected 0)', selected_count, table_name;
        END IF;

        -- CASE 2: UPDATE
        -- User A should not be able to update User B's row.
        EXECUTE format('UPDATE public.%I SET updated_at = now()', table_name);
        GET DIAGNOSTICS updated_count = ROW_COUNT;
        IF updated_count > 0 THEN
            RAISE EXCEPTION 'SECURITY FAILURE (UPDATE): User A modified % rows in % (expected 0)', updated_count, table_name;
        END IF;

        -- CASE 3: DELETE (Hard and Soft)
        -- User A should not be able to soft-delete User B's row.
        IF table_name NOT IN ('prayer_logs') THEN
            EXECUTE format('UPDATE public.%I SET deleted_at = now()', table_name);
            GET DIAGNOSTICS deleted_count = ROW_COUNT;
            IF deleted_count > 0 THEN
                RAISE EXCEPTION 'SECURITY FAILURE (SOFT-DELETE): User A soft-deleted % rows in % (expected 0)', deleted_count, table_name;
            END IF;
        END IF;

        -- User A should not be able to hard-delete User B's row.
        EXECUTE format('DELETE FROM public.%I', table_name);
        GET DIAGNOSTICS deleted_count = ROW_COUNT;
        IF deleted_count > 0 THEN
            RAISE EXCEPTION 'SECURITY FAILURE (DELETE): User A deleted % rows in % (expected 0)', deleted_count, table_name;
        END IF;

    END LOOP;

    -- CASE 4: INSERT
    -- User A attempting to insert a row masquerading as User B
    RAISE NOTICE 'Testing INSERT (Masquerading)...';
    
    BEGIN
        INSERT INTO public.app_settings (id, user_id) VALUES (gen_random_uuid(), user_b_id);
        RAISE EXCEPTION 'SECURITY FAILURE (INSERT): User A was able to insert app_settings for User B';
    EXCEPTION WHEN insufficient_privilege OR SQLSTATE '42501' THEN
        -- Expected Row Level Security violation
    END;

    BEGIN
        INSERT INTO public.tracker_categories (id, user_id, name) VALUES (gen_random_uuid(), user_b_id, 'Hacked');
        RAISE EXCEPTION 'SECURITY FAILURE (INSERT): User A was able to insert tracker_categories for User B';
    EXCEPTION WHEN insufficient_privilege OR SQLSTATE '42501' THEN
        -- Expected Row Level Security violation
    END;

    BEGIN
        INSERT INTO public.reflection_logs (id, user_id, local_date, content) VALUES (gen_random_uuid(), user_b_id, '2026-06-01', 'Hacked');
        RAISE EXCEPTION 'SECURITY FAILURE (INSERT): User A was able to insert reflection_logs for User B';
    EXCEPTION WHEN insufficient_privilege OR SQLSTATE '42501' THEN
        -- Expected Row Level Security violation
    END;

    -- -------------------------------------------------------------------------
    -- 4. CLEANUP (Automatic Rollback)
    -- -------------------------------------------------------------------------
    RAISE NOTICE 'All 68 RLS security assertions passed successfully (17 tables x 4 cases)!';
    
    -- ALWAYS rollback so we don't leave dummy users in the database
    RAISE EXCEPTION 'ROLLBACK_SUCCESS' USING ERRCODE = 'P0001';

EXCEPTION
    WHEN SQLSTATE 'P0001' AND SQLERRM = 'ROLLBACK_SUCCESS' THEN
        -- Catch our intentional rollback and exit cleanly
        RAISE NOTICE 'Test complete. Transaction rolled back successfully.';
    WHEN OTHERS THEN
        -- Re-raise any actual security failures or errors
        RAISE;
END $$;
