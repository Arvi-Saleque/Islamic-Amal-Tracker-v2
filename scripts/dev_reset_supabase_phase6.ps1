[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ConfirmText = 'RESET_IAM_DEV_SUPABASE'
$RootDir = Resolve-Path (Join-Path $PSScriptRoot '..')
$LinkFile = Join-Path $RootDir 'supabase/.temp/project-ref'
$VerifySql = Join-Path $RootDir 'supabase/phase_6_push_verification.sql'
$ExpectedProjectRef = if ($env:SUPABASE_PROJECT_REF) { $env:SUPABASE_PROJECT_REF } else { $env:EXPECTED_SUPABASE_PROJECT_REF }
$SkipMigrationRepair = if ($env:SKIP_MIGRATION_REPAIR) { $env:SKIP_MIGRATION_REPAIR } else { '0' }

function Assert-Command {
  param([Parameter(Mandatory = $true)][string]$Name)

  if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
    throw "Missing required command: $Name"
  }
}

$script:SupabaseCommand = $null
$script:SupabasePrefix = @()

function Resolve-SupabaseCli {
  if (Get-Command 'supabase' -ErrorAction SilentlyContinue) {
    $script:SupabaseCommand = 'supabase'
    $script:SupabasePrefix = @()
    return
  }

  if (Get-Command 'npx' -ErrorAction SilentlyContinue) {
    $script:SupabaseCommand = 'npx'
    $script:SupabasePrefix = @('--yes', 'supabase')
    return
  }

  throw 'Missing Supabase CLI. Install it globally as "supabase", or use Node.js/npm so the script can run "npx --yes supabase".'
}

function Invoke-Checked {
  param(
    [Parameter(Mandatory = $true)][string]$Command,
    [Parameter(Mandatory = $true)][string[]]$Arguments
  )

  & $Command @Arguments
  if ($LASTEXITCODE -ne 0) {
    throw "Command failed: $Command $($Arguments -join ' ')"
  }
}

function Invoke-SupabaseOutput {
  param([Parameter(Mandatory = $true)][string[]]$Arguments)

  & $script:SupabaseCommand @($script:SupabasePrefix + $Arguments)
}

function Invoke-SupabaseChecked {
  param([Parameter(Mandatory = $true)][string[]]$Arguments)

  Invoke-Checked $script:SupabaseCommand @($script:SupabasePrefix + $Arguments)
}

function Invoke-LinkedSqlFile {
  param([Parameter(Mandatory = $true)][string]$Path)

  $helpOutput = Invoke-SupabaseOutput @('db', 'query', '--help') 2>$null
  $helpExitCode = $LASTEXITCODE

  if ($helpExitCode -eq 0) {
    $helpText = $helpOutput -join "`n"

    if ($helpText.Contains('--file')) {
      Invoke-SupabaseChecked @('db', 'query', '--linked', '--file', $Path)
      return
    }

    $sql = Get-Content -LiteralPath $Path -Raw
    if ($helpText.Contains('--query')) {
      Invoke-SupabaseChecked @('db', 'query', '--linked', '--query', $sql)
      return
    }

    Invoke-SupabaseChecked @('db', 'query', '--linked', $sql)
    return
  }

  if ((Get-Command psql -ErrorAction SilentlyContinue) -and $env:SUPABASE_DB_URL) {
    Invoke-Checked 'psql' @($env:SUPABASE_DB_URL, '-v', 'ON_ERROR_STOP=1', '-f', $Path)
    return
  }

  throw 'Could not run SQL cleanup. Install Supabase CLI v2.79.0+ with "supabase db query", or set SUPABASE_DB_URL and install psql.'
}

Set-Location $RootDir
Resolve-SupabaseCli

if (-not (Test-Path -LiteralPath $LinkFile)) {
  throw @"
This repo is not linked to a Supabase project.
Run: supabase login
Then: supabase link --project-ref <project-ref>
"@
}

$LinkedRef = (Get-Content -LiteralPath $LinkFile -Raw).Trim()
if (-not $LinkedRef) {
  throw "Linked project ref file exists but is empty: $LinkFile"
}

if ($ExpectedProjectRef -and $LinkedRef -ne $ExpectedProjectRef) {
  throw @"
Linked project mismatch.
Expected: $ExpectedProjectRef
Linked:   $LinkedRef
"@
}

$CleanupSql = [System.IO.Path]::GetTempFileName()

try {
  @'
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
'@ | Set-Content -LiteralPath $CleanupSql -Encoding ASCII

  Write-Host @"
===============================================================================
DESTRUCTIVE DEVELOPMENT RESET
===============================================================================
This will modify the EXISTING LINKED Supabase project:

  $LinkedRef

It will delete known IAM public app database objects, repair local migration
history entries as reverted unless SKIP_MIGRATION_REPAIR=1, then run:

  supabase db push --linked

It will NOT create a new Supabase project.
It will NOT drop auth, storage, realtime, or extensions schemas.
It will NOT automate Auth user deletion or use a service_role key.

To continue, type exactly:

  $ConfirmText
===============================================================================
"@

  $Confirmation = Read-Host
  if ($Confirmation -ne $ConfirmText) {
    throw 'Confirmation did not match. Aborting.'
  }

  Write-Host 'Supabase CLI:'
  Invoke-SupabaseChecked @('--version')

  Write-Host 'Linked project:'
  Write-Host $LinkedRef

  Write-Host 'Deleting known public IAM app objects...'
  Invoke-LinkedSqlFile $CleanupSql

  if ($SkipMigrationRepair -ne '1') {
    Write-Host 'Marking local migration versions as reverted in remote migration history...'
    Get-ChildItem -LiteralPath (Join-Path $RootDir 'supabase/migrations') -Filter '*.sql' | ForEach-Object {
      $Version = $_.Name.Split('_')[0]
      Write-Host "Repairing migration history: $Version => reverted"
      Invoke-SupabaseOutput @('migration', 'repair', $Version, '--status', 'reverted', '--linked')
      if ($LASTEXITCODE -ne 0) {
        Write-Host "No reverted repair applied for $Version; continuing."
      }
    }
  } else {
    Write-Host 'Skipping migration history repair because SKIP_MIGRATION_REPAIR=1.'
  }

  Write-Host 'Applying repo migrations to linked project...'
  Invoke-SupabaseChecked @('db', 'push', '--linked')

  if (Test-Path -LiteralPath $VerifySql) {
    Write-Host 'Running Phase 6 verification SQL...'
    Invoke-LinkedSqlFile $VerifySql
  } else {
    Write-Host "Verification SQL not found: $VerifySql"
  }

  Write-Host @'
Done.

Auth users were not deleted. For development-only Auth cleanup, use Supabase
Dashboard > Authentication > Users, or run a separate one-off operation with
credentials kept outside the repo.
'@
} finally {
  Remove-Item -LiteralPath $CleanupSql -Force -ErrorAction SilentlyContinue
}
