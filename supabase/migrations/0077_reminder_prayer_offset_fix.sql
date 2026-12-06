-- Sign-out and sync stuck for an old account (the owner, 2026-12-06).
--
-- Six reminder_rules rows from June 2026 (one user) still have the very old
-- schedule_type 'prayer_offset', which no current app writes and the push
-- function rejects ('invalid_enum: Invalid schedule_type.'). A phone that
-- signs in pulls them, cannot push them back, and sign-out waits for them
-- ("[sign-out] blocked: reminder_rules failed=5").
--
-- 'prayer_offset' meant minutes from the prayer start: a negative offset is
-- before it, a positive one after it. Today's app stores that as
-- before_prayer_start / after_prayer_start with a positive offset
-- (core_reminders_seed.dart: Morning Azkar = before_prayer_start, 30).
-- So: -15 -> before_prayer_start 15, +20 -> after_prayer_start 20.
-- version + 1 and updated_at = now() so phones pull the fixed rows again.
-- Re-running changes nothing (no 'prayer_offset' rows are left).

begin;

update public.reminder_rules
set
  schedule_type = case
    when coalesce(offset_minutes, anchor_offset, 0) < 0 then 'before_prayer_start'
    else 'after_prayer_start'
  end,
  offset_minutes = abs(coalesce(offset_minutes, anchor_offset, 0)),
  anchor_offset = abs(coalesce(anchor_offset, offset_minutes, 0)),
  version = version + 1,
  updated_at = now()
where schedule_type = 'prayer_offset';

commit;

-- Check (should be 0):
--   select count(*) from public.reminder_rules where schedule_type = 'prayer_offset';
