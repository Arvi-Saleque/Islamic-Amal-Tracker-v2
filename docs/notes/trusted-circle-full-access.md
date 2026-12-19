# Trusted Circle: full access for friends (2026-12-18)

Plan (Claude Doc, the owner's account): https://claude.ai/artifact/Q6rJkU7kawbxYE693vvDeH
Screen flow canvas: https://claude.ai/artifact/3MbdvobkEK9T5L4aXaVC59

## What the owner decided
- Several friends may have full access. The level is picked when adding a
  friend and again when accepting a request; accepting is the consent.
  Each side only ever grants its own data.
- Levels: summary (as before: %, streak, calendar), full (day by day, the
  parts picked), none ("অ্যাক্সেস বন্ধ করুন": still connected, sees
  nothing, not even the summary). Disconnect stays in the ⋮ menu.
- Parts (all unticked at first, "সব বেছে নিন"): prayer, jamaat +
  takbir-e-ula, sunnah + witr, amal, dhikr, Quran/reading, kaza, planner +
  routine (+ habits), goals + focus. Private, opt-in with its own confirm:
  muhasabah mood + tomorrow's niyyah.
- Never shared: gunah logs, muhasabah notes, every note field, location,
  settings, lock codes. A sister's excused prayer shows only "হিসাবে নেই".
- Earlier days: "আজ থেকে" (default) or "আগের সবও". Length: 7 days, 30 days,
  until stopped. An expired full access falls back to summary.
- The owner sees when the friend last looked and a 30-day history (only
  times and which days); a preview shows the owner's own day as the friend
  sees it.

## Server (migration 0086, NOT applied live yet)
- `partner_access_grants` (one row per owner -> viewer: level, scopes,
  share_from, expires_at, status pending/active/revoked, last_viewed_at)
  and `partner_access_log` (granted/changed/summary/blocked/viewed, 30
  days). RLS on, no table grants: only security-definer RPCs.
- RPCs: `send_partner_request_v2`, `respond_partner_request_v2`,
  `set_partner_access`, `get_my_partner_access`,
  `get_partner_access_history`, `get_shared_days(owner, from, to,
  preview_viewer)` (at most 31 days, explicit field allowlist, raises
  `partner_full_access_not_granted`). `get_partner_stats_snapshot_for_user`
  is redefined to raise `partner_access_blocked` for level none.
- A trigger on `partner_connections` activates offered grants on accept and
  revokes them when the connection ends.
- Reads the tables the app already syncs: nothing new is uploaded.
- Tested on a local Postgres 16 with stubs (pending blocked, accept,
  summary blocked, stranger blocked, notes never returned, locked days,
  widen + preview, none blocks the snapshot, past expiry rejected, expiry
  blocks, history, disconnect revokes, tables and helpers locked, re-run is
  a no-op). After applying: `supabase/partner_full_access_0086_check.sql`
  (every column true).

## App
- Off behind `FeatureFlags.partnerFullAccess` (false). Turn it on only
  after 0086 is live; with it off the friend page is unchanged.
- Code: `lib/src/features/partner_sharing/`: `data/partner_access_models.dart`,
  repository methods (`sendRequestWithAccess`, `respondRequestWithAccess`,
  `setAccess`, `getMyAccess`, `getAccessHistory`, `getSharedDays`),
  `domain/shared_day_report.dart` (a shared day as a Stats
  `DayDetailReport`, same % rules), `presentation/partner_access_flows.dart`
  (parts sheet + confirm step, the friend's access sheet),
  `shared_day_screen.dart` (দিন / সপ্তাহ ও মাস), `access_history_screen.dart`,
  `widgets/access_choice_editor.dart`, `widgets/friend_access_panels.dart`
  (search result, incoming request, connected friend line).
- Colours only from theme tokens; a test draws the friend's day in all 12
  theme presets.
- Tests: `test/features/partner_sharing/partner_access_test.dart`, three
  new cases in `partner_sharing_repository_test.dart`.

## Before release
1. The owner runs 0086 in the SQL Editor (with consent), then the check file.
2. Set `FeatureFlags.partnerFullAccess = true`, build, test on two phones:
   send full, accept with summary, see the friend's day, change parts,
   preview, history, to summary, stop access (summary stats blocked too),
   disconnect.
3. Older builds keep using the old RPCs and see summaries only.
