#!/usr/bin/env bash
set -euo pipefail

CONFIRM_TEXT="RESET_IAM_DEV_SUPABASE"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LINK_FILE="$ROOT_DIR/supabase/.temp/project-ref"
VERIFY_SQL="$ROOT_DIR/supabase/phase_6_push_verification.sql"
EXPECTED_PROJECT_REF="${SUPABASE_PROJECT_REF:-${EXPECTED_SUPABASE_PROJECT_REF:-}}"
SKIP_MIGRATION_REPAIR="${SKIP_MIGRATION_REPAIR:-0}"

cd "$ROOT_DIR"

require_command() {
  local name="$1"
  if ! command -v "$name" >/dev/null 2>&1; then
    echo "Missing required command: $name"
    exit 1
  fi
}

SUPABASE_CLI=()
resolve_supabase_cli() {
  if command -v supabase >/dev/null 2>&1; then
    SUPABASE_CLI=(supabase)
    return
  fi

  if command -v npx >/dev/null 2>&1; then
    SUPABASE_CLI=(npx --yes supabase)
    return
  fi

  echo "Missing Supabase CLI."
  echo "Install it globally as 'supabase', or use Node.js/npm so this script can run 'npx --yes supabase'."
  exit 1
}

run_supabase() {
  "${SUPABASE_CLI[@]}" "$@"
}

run_sql_file() {
  local sql_file="$1"
  local help_text

  if help_text="$(run_supabase db query --help 2>/dev/null)"; then
    if grep -q -- "--file" <<<"$help_text"; then
      run_supabase db query --linked --file "$sql_file"
      return
    fi

    if grep -q -- "--query" <<<"$help_text"; then
      run_supabase db query --linked --query "$(cat "$sql_file")"
      return
    fi

    run_supabase db query --linked "$(cat "$sql_file")"
    return
  fi

  if command -v psql >/dev/null 2>&1 && [[ -n "${SUPABASE_DB_URL:-}" ]]; then
    psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f "$sql_file"
    return
  fi

  echo "Could not run SQL cleanup."
  echo "Install Supabase CLI v2.79.0+ with 'supabase db query', or set SUPABASE_DB_URL and install psql."
  exit 1
}

cleanup_sql="$(mktemp)"
trap 'rm -f "$cleanup_sql"' EXIT

cat >"$cleanup_sql" <<'SQL'
begin;

-- Drop only known public IAM app tables. Policies, triggers, indexes, and FKs
-- owned by these tables are removed by the table drops.
drop table if exists public.sync_operation_log cascade;
drop table if exists public.dua_user_states cascade;
drop table if exists public.kaza_logs cascade;
drop table if exists public.kaza_trackers cascade;
drop table if exists public.reflection_logs cascade;
drop table if exists public.reading_logs cascade;
drop table if exists public.dhikr_logs cascade;
drop table if exists public.daily_amal_logs cascade;
drop table if exists public.prayer_logs cascade;
drop table if exists public.reminder_rules cascade;
drop table if exists public.reminder_categories cascade;
drop table if exists public.reading_items cascade;
drop table if exists public.dhikr_items cascade;
drop table if exists public.tracker_items cascade;
drop table if exists public.tracker_categories cascade;
drop table if exists public.notification_settings cascade;
drop table if exists public.prayer_time_settings cascade;
drop table if exists public.app_settings cascade;
drop table if exists public.user_devices cascade;
drop table if exists public.user_profiles cascade;

-- Drop only known public IAM app functions.
drop function if exists public.sync_push_v1(jsonb) cascade;
drop function if exists public.sync_phase6_accepted_operation(uuid, text, uuid, jsonb) cascade;
drop function if exists public.sync_phase6_row_state(text, uuid, uuid) cascade;
drop function if exists public.sync_phase6_rejected_operation(text, text, text, text, text) cascade;
drop function if exists public.sync_phase6_try_timestamptz(text) cascade;
drop function if exists public.sync_phase6_try_uuid(text) cascade;
drop function if exists public.set_updated_at() cascade;

commit;
SQL

resolve_supabase_cli

if [[ ! -f "$LINK_FILE" ]]; then
  echo "This repo is not linked to a Supabase project."
  echo "Run: supabase login"
  echo "Then: supabase link --project-ref <project-ref>"
  exit 1
fi

linked_ref="$(tr -d '[:space:]' <"$LINK_FILE")"
if [[ -z "$linked_ref" ]]; then
  echo "Linked project ref file exists but is empty: $LINK_FILE"
  exit 1
fi

if [[ -n "$EXPECTED_PROJECT_REF" && "$linked_ref" != "$EXPECTED_PROJECT_REF" ]]; then
  echo "Linked project mismatch."
  echo "Expected: $EXPECTED_PROJECT_REF"
  echo "Linked:   $linked_ref"
  exit 1
fi

cat <<EOF
===============================================================================
DESTRUCTIVE DEVELOPMENT RESET
===============================================================================
This will modify the EXISTING LINKED Supabase project:

  $linked_ref

It will delete known IAM public app database objects, repair local migration
history entries as reverted unless SKIP_MIGRATION_REPAIR=1, then run:

  supabase db push --linked

It will NOT create a new Supabase project.
It will NOT drop auth, storage, realtime, or extensions schemas.
It will NOT automate Auth user deletion or use a service_role key.

To continue, type exactly:

  $CONFIRM_TEXT
===============================================================================
EOF

read -r confirmation
if [[ "$confirmation" != "$CONFIRM_TEXT" ]]; then
  echo "Confirmation did not match. Aborting."
  exit 1
fi

echo "Supabase CLI:"
run_supabase --version

echo "Linked project:"
cat "$LINK_FILE"
echo

echo "Deleting known public IAM app objects..."
run_sql_file "$cleanup_sql"

if [[ "$SKIP_MIGRATION_REPAIR" != "1" ]]; then
  echo "Marking local migration versions as reverted in remote migration history..."
  for migration_file in "$ROOT_DIR"/supabase/migrations/*.sql; do
    version="$(basename "$migration_file")"
    version="${version%%_*}"
    echo "Repairing migration history: $version => reverted"
    if ! run_supabase migration repair "$version" --status reverted --linked; then
      echo "No reverted repair applied for $version; continuing."
    fi
  done
else
  echo "Skipping migration history repair because SKIP_MIGRATION_REPAIR=1."
fi

echo "Applying repo migrations to linked project..."
run_supabase db push --linked

if [[ -f "$VERIFY_SQL" ]]; then
  echo "Running Phase 6 verification SQL..."
  run_sql_file "$VERIFY_SQL"
else
  echo "Verification SQL not found: $VERIFY_SQL"
fi

cat <<'EOF'
Done.

Auth users were not deleted. For development-only Auth cleanup, use Supabase
Dashboard > Authentication > Users, or run a separate one-off operation with
credentials kept outside the repo.
EOF
