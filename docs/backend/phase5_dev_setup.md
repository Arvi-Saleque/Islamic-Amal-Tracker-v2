# Phase 5 Authentication Dev Setup

This guide documents how to set up, launch, and manually verify the application in development mode with Supabase authentication enabled.

## Running via Flutter CLI

To start the application with Supabase credentials, execute `flutter run` passing both environment definitions:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project-ref.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
```

> [!NOTE]
> Make sure to replace the placeholder values with your actual manual Supabase project URL and anon publishable key.

## Running in VS Code

A default launch configuration has been created at `.vscode/launch.json`. 

1. Open `.vscode/launch.json` locally.
2. Replace `YOUR_SUPABASE_PROJECT_URL_HERE` and `YOUR_SUPABASE_PUBLISHABLE_KEY_HERE` with your Supabase credentials.
3. Go to the VS Code **Run & Debug** panel (Ctrl+Shift+D).
4. Select `Islamic Amal Tracker v2 (Supabase Dev Mode)` and press **F5** (or click the Green Play button).

> [!CAUTION]
> **CRITICAL SECURITY RULE:** Never include or reference the `service_role` or database secret key (often prefixed with `sb_secret_` or `service_role`) inside the Flutter client project.
> The `service_role` key bypasses Row-Level Security (RLS) entirely, giving administrative read/write access to all user profiles, tables, and settings. Only the public anonymous key (`SUPABASE_ANON_KEY`) should be used in Flutter.

*Do not commit your real Supabase URLs/keys to version control.*

## Manual Verification Checklist

- [ ] **Offline Resilience**: Run the application *without* any `--dart-define` flags. The app must launch successfully, output the console warning (`WARNING: SUPABASE_URL or SUPABASE_ANON_KEY is missing. Running app in local-only offline mode.`), and function perfectly offline using local Drift storage.
- [ ] **Authentication Screens**: Go to the **Settings** screen, view the `Cloud Backup & Sync` section, tap the card, and verify navigation to **Sign In** and **Sign Up** screens.
- [ ] **Local Data Adoption**: Link a new cloud account. Verify in the database (or through logs) that all rows that had `userId = null` are modified to the account's UUID, and the outbox payloads are updated.
- [ ] **Multi-User Account Protection**: Sign out, and attempt to log in using a *different* email/user. The app must block adoption, sign the user out of Supabase, redirect to the `Account Mismatch` screen, and preserve the original user's local SQLite records.
