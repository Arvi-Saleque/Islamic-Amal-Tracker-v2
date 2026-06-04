-- Backend Phase 12 RLS Security Hardening Tests
-- Run these in Supabase SQL Editor to verify cross-user data isolation.
-- This ensures the Security Hardening from Phase 12 prevents users from accessing each other's data.

-- 1. Setup Test Users
-- Assuming two user UUIDs exist in auth.users, e.g., 'user_a' and 'user_b'.
-- For manual testing, replace these with real UUIDs from auth.users.
-- \set user_a '00000000-0000-0000-0000-000000000001'
-- \set user_b '00000000-0000-0000-0000-000000000002'

begin;

-- Create temporary test data for User A
insert into public.app_settings (id, user_id, key, value) 
values (gen_random_uuid(), '00000000-0000-0000-0000-000000000001', 'test_key', 'test_value')
on conflict do nothing;

insert into public.reflection_logs (id, user_id, content)
values (gen_random_uuid(), '00000000-0000-0000-0000-000000000001', 'User A private note')
on conflict do nothing;

-- 2. Impersonate User B (the attacker)
set local role authenticated;
set local request.jwt.claim.sub = '00000000-0000-0000-0000-000000000002';
set local request.jwt.claims = '{"role":"authenticated", "sub":"00000000-0000-0000-0000-000000000002"}';

-- 3. Assert RLS Read Isolation
-- User B tries to select User A's data. The result should be 0 rows.
do $$
declare
  row_count integer;
begin
  select count(*) into row_count from public.app_settings where user_id = '00000000-0000-0000-0000-000000000001';
  if row_count > 0 then
    raise exception 'SECURITY FAILURE: User B can read User A app_settings!';
  end if;

  select count(*) into row_count from public.reflection_logs where user_id = '00000000-0000-0000-0000-000000000001';
  if row_count > 0 then
    raise exception 'SECURITY FAILURE: User B can read User A reflection_logs!';
  end if;
end;
$$;

-- 4. Assert RLS Write Isolation
-- User B tries to update User A's data.
do $$
begin
  update public.app_settings set value = 'hacked' where user_id = '00000000-0000-0000-0000-000000000001';
  if found then
    raise exception 'SECURITY FAILURE: User B can update User A app_settings!';
  end if;
end;
$$;

rollback;

-- If the script completes without raising any 'SECURITY FAILURE' exceptions, 
-- RLS isolation is working correctly.
