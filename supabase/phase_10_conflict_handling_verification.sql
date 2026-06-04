-- Verification SQL for Phase 10 Conflict Handling
-- Run this in your Supabase SQL Editor to confirm alignment.

-- NOTE: The following queries are a smoke verification of source presence, 
-- NOT a full behavioral test. They confirm the migration script successfully 
-- injected the required baseVersion checks into the RPC functions.

-- 1. Confirm function sync_push_v1 has conflict handling logic
select
  proname as function_name,
  prosrc like '%baseVersion%' as checks_base_version,
  prosrc like '%''resolutionHint'', ''version_mismatch''%' as returns_version_mismatch,
  prosrc like '%existing_version%' as has_existing_version_check,
  prosrc like '%conflicts := conflicts || jsonb_build_array%' as builds_conflicts_array
from pg_proc
where proname = 'sync_push_v1';

-- Expected output:
-- function_name | checks_base_version | returns_version_mismatch | has_existing_version_check | builds_conflicts_array
-- --------------+---------------------+--------------------------+----------------------------+-----------------------
-- sync_push_v1  | t                   | t                        | t                          | t

-- 2. Confirm function sync_push_v1_phase9h_base has conflict handling logic
select
  proname as function_name,
  prosrc like '%baseVersion%' as checks_base_version,
  prosrc like '%''resolutionHint'', ''version_mismatch''%' as returns_version_mismatch,
  prosrc like '%existing_version%' as has_existing_version_check,
  prosrc like '%conflicts := conflicts || jsonb_build_array%' as builds_conflicts_array
from pg_proc
where proname = 'sync_push_v1_phase9h_base';

-- Expected output:
-- function_name             | checks_base_version | returns_version_mismatch | has_existing_version_check | builds_conflicts_array
-- --------------------------+---------------------+--------------------------+----------------------------+-----------------------
-- sync_push_v1_phase9h_base | t                   | t                        | t                          | t

/*
========================================================================
Manual Behavioral Verification Steps
========================================================================
To fully verify the correctness of the RPC, use Postman or curl to call 
`rpc/sync_push_v1` using a test user's JWT. 

1. baseVersion match accepts update:
   Push an operation where `baseVersion` matches the current `version` of the 
   record in the DB. Result should appear in the `accepted` array and the 
   database `version` should increment by 1.

2. stale baseVersion returns conflict:
   Push an operation where `baseVersion` is lower than the current `version`.
   Result should appear in the `conflicts` array with `resolutionHint: "version_mismatch"` 
   and contain both `localPayload` and `serverPayload`. The DB `version` remains unchanged.

3. accepted update increments version:
   Verified in step 1. Check the DB to ensure `version` = `version` + 1.

4. accepted delete increments version:
   Push a `delete` operation. Check the DB to ensure `deleted_at` is set, and 
   `version` = `version` + 1.

5. idempotent operation retry:
   Resend a previously accepted operation. It should either be accepted gracefully 
   or return a conflict that the client can auto-resolve. 

6. wrong user isolation:
   Attempt to push an operation for a record that belongs to another user.
   The RPC should ignore or reject it, preserving the target user's data integrity.
*/
