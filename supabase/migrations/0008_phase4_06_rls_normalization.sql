-- Migration 0008: Phase 4.6 RLS Normalization & Comments

-- Note: All existing tables (app_settings, prayer_time_settings, notification_settings,
-- tracker_categories, tracker_items, dhikr_items, reading_items, reminder_categories,
-- reminder_rules, and sync_operation_log) were already strictly normalized with 
-- Row Level Security upon creation in 0005, 0006, and 0007.

-- Add SQL comments to sensitive tables:
COMMENT ON TABLE public.sync_operation_log IS 'sync-internal/idempotency data';
COMMENT ON TABLE public.reminder_rules IS 'stores rules only, not device scheduled alarm IDs';

-- Note: reflection_logs has not been created yet in the migration sequence. 
-- Its SQL comment will be attached during its creation migration.
