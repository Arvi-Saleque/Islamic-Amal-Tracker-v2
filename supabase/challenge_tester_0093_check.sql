-- challenge_tester_0093_check.sql
--
-- Read-only check after migration 0093 (the tester account for Amal
-- Challenge 2). Run it in the SQL Editor; every column should be true.
-- Changes nothing.

select
  to_regprocedure('public.challenge_is_tester(uuid)') is not null as tester_fn,
  to_regprocedure('public.reset_my_challenge(text)') is not null as reset_fn,
  has_function_privilege('authenticated', 'public.join_challenge(text, text)', 'execute') as join_ok,
  has_function_privilege('authenticated', 'public.reset_my_challenge(text)', 'execute') as reset_ok,
  not has_function_privilege('anon', 'public.reset_my_challenge(text)', 'execute') as reset_not_anon,
  not has_function_privilege('authenticated', 'public.challenge_is_tester(uuid)', 'execute') as tester_fn_locked,
  (select count(*) = 1 from auth.users where lower(email) = 'alifsalek.as@gmail.com') as tester_account_found;
