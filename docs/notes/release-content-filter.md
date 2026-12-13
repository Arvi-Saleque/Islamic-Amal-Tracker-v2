# Content filter release: what to do (section 124 of CLAUDE.md)

Ship the content filter in its own release, so a Play rejection does not
hold other work. Phone-tested 2026-12-13 on the OnePlus 9RT: pages load,
adult sites blocked, SafeSearch forced, YouTube Shorts, Instagram Reels and
Facebook Reels (tab and feed) closed, browser keyword search blocked.

## 1. Supabase migration 0085 (optional for the app, needed for remote selectors)

The app works without it (built-in list). With it, a renamed Shorts/Reels
screen can be added without an app update. It stores no user data.

1. Copy the file: `Get-Content -Raw "<repo>\supabase\migrations\0085_content_filter_selectors.sql" | Set-Clipboard`
2. Supabase Dashboard -> SQL Editor -> New query -> paste -> Run.
3. History row (the CLI answers "login role 403"):

```sql
insert into supabase_migrations.schema_migrations (version, name)
values ('0085', 'content_filter_selectors')
on conflict do nothing;
```

4. Check (all three true):

```sql
select
  to_regclass('public.content_filter_selectors') is not null as table_ok,
  has_function_privilege('anon', 'public.get_content_filter_selectors()', 'execute') as anon_can_read,
  not has_table_privilege('authenticated', 'public.content_filter_selectors', 'select') as table_closed;
```

## 2. Play Console declarations

Policy and App content -> App content. Each needs a short video (screen
recording) of the in-app disclosure, then turning the feature on.

### 2a. VpnService

Core use: **Parental control / content filtering** (user-enabled filter).
Paste:

> Amal Tracker has an optional "Content filter" that the user turns on
> themselves (Settings -> Focus & locks -> Content filter). It uses
> VpnService to run a local filter on the phone: the VPN carries only DNS
> questions (website names), which are answered by a family-safe DNS service
> (Cloudflare for Families 1.1.1.3, CleanBrowsing Family as fallback, over
> DNS-over-HTTPS when plain DNS is blocked) to block adult websites and force
> SafeSearch on Google, Bing, DuckDuckGo and YouTube. No other traffic goes
> through the VPN. No traffic is logged, sold, redirected for monetization or
> sent to our servers; ads are not blocked or changed. Only a daily count of
> blocked names stays on the phone. Before Android's VPN dialog the app shows
> a disclosure explaining this. The user can turn it off at any time.

Video: Settings -> Content filter -> switch on -> the "About the VPN"
disclosure -> Android's VPN dialog -> OK -> an adult site blocked and a
Google search with SafeSearch forced.

### 2b. Accessibility API (update the existing declaration from the strict alarm)

The service `AlarmGuardAccessibilityService` now has more uses. Not an
accessibility tool (`isAccessibilityTool=false`). Paste:

> Our accessibility service is used only for features the user turns on:
> (1) Strict alarm: while a mission alarm rings it closes the power menu and
> the uninstall screen so the alarm cannot be escaped (max 30 minutes).
> (2) Content filter: it closes short-video screens the user chose to block
> or limit (YouTube Shorts, Instagram Reels, Facebook Reels, short-video
> apps) and closes a browser page when the address bar contains a blocked
> adult word. (3) Mentor hard mode (only with an accepted mentor link): it
> stops the filter from being turned off from Settings without the mentor's
> code. It reads only the screen of those apps (view ids, address bar text),
> keeps nothing except per-day counts on the phone, and sends no screen
> content anywhere. A disclosure is shown in the app before Android's
> accessibility settings open.

Video: the in-app disclosure -> Accessibility settings -> turn on -> a
YouTube Short / Facebook Reel being closed -> a browser search with a
blocked word being closed.

### 2c. Foreground service (special use)

Add the VPN service next to the strict locks' entry. Paste:

> FilterVpnService runs as a foreground service while the user-enabled
> content filter is on, because Android requires a running VpnService to
> filter DNS continuously. It shows a persistent notification and stops when
> the user turns the filter off.

### 2d. Data safety

No change in what is collected or shared: filter counts stay on the phone.
The mentor summary (only if mentor is turned on, `FeatureFlags.mentor`)
carries counts only, no site names.

## 3. Privacy policy (effytechbd.com) - add

> **Content filter (optional).** If you turn it on, the app runs a VPN on
> your phone that carries only website names (DNS questions) to a family DNS
> service (Cloudflare for Families or CleanBrowsing) to block adult sites and
> force SafeSearch. The app's accessibility service closes short-video
> screens and browser pages with blocked words that you chose to block. No
> browsing history or screen content is stored or sent to us; only daily
> counts stay on your phone.

## 4. Release

1. Merge the PR, bump the version (next build number after the last upload).
2. Build: `flutter build appbundle --release --dart-define-from-file=.env.release`
   with the pinned Flutter 3.41.1.
3. Smoke test (`release-smoke-test.md`) plus the filter checks above.
4. Upload with the declarations, 20 % staged rollout.
