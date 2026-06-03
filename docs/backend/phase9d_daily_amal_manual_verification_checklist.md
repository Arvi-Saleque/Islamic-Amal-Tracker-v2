# Backend Phase 9D Daily Amal Sync Manual Verification Checklist

Use this after applying the Phase 9D migration and running the app with an authenticated user.

## Setup

- Confirm tracker definitions sync is enabled and a signed-in user has a valid `currentUserId` and `deviceId`.
- Clear any stale failed outbox rows from earlier unsupported `daily_amal_logs` pushes if needed.

## Create And Push

- Create a custom Daily Amal category or use an existing synced category.
- Create a custom Daily Amal item.
- Mark the item done for today from the Daily Amal screen.
- Force a push sync.
- In Supabase, verify the custom tracker item exists in `tracker_items`.
- In Supabase, verify the daily log exists in `daily_amal_logs`.
- Confirm `daily_amal_logs.tracker_item_remote_id` equals the parent `tracker_items.id`.
- Confirm `daily_amal_logs.tracker_item_remote_id` is not a local Drift row ID.
- Confirm there is only one active row for the same `user_id`, `tracker_item_remote_id`, and `local_date`.

## Restore

- Uninstall/reinstall the app or clear the local Drift database.
- Log in with the same user.
- Run bootstrap restore.
- Confirm the custom Daily Amal item appears locally.
- Confirm today's completion appears on the Daily Amal screen.
- Confirm the calendar/day detail view shows the restored completion.

## Soft Delete Or Reset

- If the app exposes reset/delete for a daily completion, reset the same completion.
- Force push sync.
- Confirm Supabase updates the same `daily_amal_logs` row rather than creating a duplicate.
- Restore again and confirm the reset/deleted state is reflected locally.
