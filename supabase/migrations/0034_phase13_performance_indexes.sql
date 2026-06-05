-- Phase 13: Performance and scalability indexes

-- 1. app_settings
create index if not exists app_settings_user_id_idx on public.app_settings(user_id);
create index if not exists app_settings_user_id_updated_at_idx on public.app_settings(user_id, updated_at);
create index if not exists app_settings_user_id_deleted_at_idx on public.app_settings(user_id, deleted_at);

-- 2. tracker_categories
create index if not exists tracker_categories_user_id_idx on public.tracker_categories(user_id);
create index if not exists tracker_categories_user_id_updated_at_idx on public.tracker_categories(user_id, updated_at);
create index if not exists tracker_categories_user_id_deleted_at_idx on public.tracker_categories(user_id, deleted_at);

-- 3. tracker_items
create index if not exists tracker_items_user_id_idx on public.tracker_items(user_id);
create index if not exists tracker_items_user_id_updated_at_idx on public.tracker_items(user_id, updated_at);
create index if not exists tracker_items_user_id_deleted_at_idx on public.tracker_items(user_id, deleted_at);

-- 4. daily_amal_logs
create index if not exists daily_amal_logs_user_id_idx on public.daily_amal_logs(user_id);
create index if not exists daily_amal_logs_user_id_updated_at_idx on public.daily_amal_logs(user_id, updated_at);
create index if not exists daily_amal_logs_user_id_deleted_at_idx on public.daily_amal_logs(user_id, deleted_at);
create index if not exists daily_amal_logs_user_id_local_date_idx on public.daily_amal_logs(user_id, local_date);

-- 5. dhikr_items
create index if not exists dhikr_items_user_id_idx on public.dhikr_items(user_id);
create index if not exists dhikr_items_user_id_updated_at_idx on public.dhikr_items(user_id, updated_at);
create index if not exists dhikr_items_user_id_deleted_at_idx on public.dhikr_items(user_id, deleted_at);

-- 6. dhikr_logs
create index if not exists dhikr_logs_user_id_idx on public.dhikr_logs(user_id);
create index if not exists dhikr_logs_user_id_updated_at_idx on public.dhikr_logs(user_id, updated_at);
create index if not exists dhikr_logs_user_id_deleted_at_idx on public.dhikr_logs(user_id, deleted_at);
create index if not exists dhikr_logs_user_id_local_date_idx on public.dhikr_logs(user_id, local_date);

-- 7. reading_items
create index if not exists reading_items_user_id_idx on public.reading_items(user_id);
create index if not exists reading_items_user_id_updated_at_idx on public.reading_items(user_id, updated_at);
create index if not exists reading_items_user_id_deleted_at_idx on public.reading_items(user_id, deleted_at);

-- 8. reading_logs
create index if not exists reading_logs_user_id_idx on public.reading_logs(user_id);
create index if not exists reading_logs_user_id_updated_at_idx on public.reading_logs(user_id, updated_at);
create index if not exists reading_logs_user_id_deleted_at_idx on public.reading_logs(user_id, deleted_at);
create index if not exists reading_logs_user_id_local_date_idx on public.reading_logs(user_id, local_date);

-- 9. reflection_logs
create index if not exists reflection_logs_user_id_idx on public.reflection_logs(user_id);
create index if not exists reflection_logs_user_id_updated_at_idx on public.reflection_logs(user_id, updated_at);
create index if not exists reflection_logs_user_id_deleted_at_idx on public.reflection_logs(user_id, deleted_at);
create index if not exists reflection_logs_user_id_local_date_idx on public.reflection_logs(user_id, local_date);

-- 10. prayer_logs
create index if not exists prayer_logs_user_id_idx on public.prayer_logs(user_id);
create index if not exists prayer_logs_user_id_updated_at_idx on public.prayer_logs(user_id, updated_at);
create index if not exists prayer_logs_user_id_deleted_at_idx on public.prayer_logs(user_id, deleted_at);
create index if not exists prayer_logs_user_id_local_date_idx on public.prayer_logs(user_id, local_date);

-- 11. kaza_trackers
create index if not exists kaza_trackers_user_id_idx on public.kaza_trackers(user_id);
create index if not exists kaza_trackers_user_id_updated_at_idx on public.kaza_trackers(user_id, updated_at);
create index if not exists kaza_trackers_user_id_deleted_at_idx on public.kaza_trackers(user_id, deleted_at);

-- 12. kaza_logs
create index if not exists kaza_logs_user_id_idx on public.kaza_logs(user_id);
create index if not exists kaza_logs_user_id_updated_at_idx on public.kaza_logs(user_id, updated_at);
create index if not exists kaza_logs_user_id_deleted_at_idx on public.kaza_logs(user_id, deleted_at);
create index if not exists kaza_logs_user_id_local_date_idx on public.kaza_logs(user_id, local_date);

-- 13. reminder_categories
create index if not exists reminder_categories_user_id_idx on public.reminder_categories(user_id);
create index if not exists reminder_categories_user_id_updated_at_idx on public.reminder_categories(user_id, updated_at);
create index if not exists reminder_categories_user_id_deleted_at_idx on public.reminder_categories(user_id, deleted_at);

-- 14. reminder_rules
create index if not exists reminder_rules_user_id_idx on public.reminder_rules(user_id);
create index if not exists reminder_rules_user_id_updated_at_idx on public.reminder_rules(user_id, updated_at);
create index if not exists reminder_rules_user_id_deleted_at_idx on public.reminder_rules(user_id, deleted_at);

-- 15. dua_user_states
create index if not exists dua_user_states_user_id_idx on public.dua_user_states(user_id);
create index if not exists dua_user_states_user_id_updated_at_idx on public.dua_user_states(user_id, updated_at);
create index if not exists dua_user_states_user_id_deleted_at_idx on public.dua_user_states(user_id, deleted_at);

-- 16. prayer_time_settings
create index if not exists prayer_time_settings_user_id_idx on public.prayer_time_settings(user_id);
create index if not exists prayer_time_settings_user_id_updated_at_idx on public.prayer_time_settings(user_id, updated_at);
create index if not exists prayer_time_settings_user_id_deleted_at_idx on public.prayer_time_settings(user_id, deleted_at);

-- 17. notification_settings
create index if not exists notification_settings_user_id_idx on public.notification_settings(user_id);
create index if not exists notification_settings_user_id_updated_at_idx on public.notification_settings(user_id, updated_at);
create index if not exists notification_settings_user_id_deleted_at_idx on public.notification_settings(user_id, deleted_at);
