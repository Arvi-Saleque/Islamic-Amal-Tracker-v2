# Backend Phase 9E Dhikr Logs Manual Verification Checklist

Date: 2026-06-03

Scope: verify v1 final-state sync for `dhikr_logs`. Do not expect event-based `dhikr_count_events` behavior in this phase.

## Setup

- Sign in with a test user on a clean or disposable account.
- Confirm the device can go offline and back online.
- Confirm tracker/dhikr definitions sync is available before testing dhikr logs.

## Offline Create And Count

- Turn network off.
- Create a custom dhikr item.
- Increment the dhikr count several times for today.
- Optionally decrement once, then set/reset/increment again if the UI supports it.
- Confirm the local dhikr screen shows the final count while offline.

## Push Verification

- Turn network on.
- Force push/sync.
- In Supabase, verify the dhikr item exists in the synced definition table.
- In Supabase, verify one `dhikr_logs` row exists for the same user/item/date.
- Confirm the row uses the item remote UUID in `dhikr_item_remote_id`.
- Confirm `completed_count`/`current_count` matches the final local count.
- Force push/sync again or retry the same pending operation if possible.
- Confirm the cloud count does not double.
- Confirm there is still only one active row for the user/item/date.

## Restore Verification

- Clear the local database, uninstall/reinstall, or use a fresh test device.
- Sign in as the same user.
- Run bootstrap restore.
- Confirm the custom dhikr item appears.
- Confirm today's dhikr count appears with the restored final count.
- Confirm calendar/day detail shows the restored dhikr result.

## Expected Results

- Screens read restored Drift rows only.
- `dhikr_logs` payloads/cloud rows use stable remote UUID relationships, not local IDs.
- Sync retry is idempotent because the backend upserts final state.
- Duplicate same-user/item/date rows are prevented.
