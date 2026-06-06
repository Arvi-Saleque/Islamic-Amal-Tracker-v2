-- Migration 0054: Muhasabah Upgrade
-- Adds nullable optional columns to the reflection_logs table to match the updated local Drift database schema.

ALTER TABLE public.reflection_logs
  ADD COLUMN IF NOT EXISTS reflection_type text NOT NULL DEFAULT 'daily_reflection',
  ADD COLUMN IF NOT EXISTS mood text,
  ADD COLUMN IF NOT EXISTS short_note text,
  ADD COLUMN IF NOT EXISTS tomorrow_intention text,
  ADD COLUMN IF NOT EXISTS mistake_type text,
  ADD COLUMN IF NOT EXISTS mistake_text text,
  ADD COLUMN IF NOT EXISTS correction_action_type text,
  ADD COLUMN IF NOT EXISTS correction_action_text text,
  ADD COLUMN IF NOT EXISTS correction_status text,
  ADD COLUMN IF NOT EXISTS correction_target integer,
  ADD COLUMN IF NOT EXISTS correction_completed_count integer,
  ADD COLUMN IF NOT EXISTS correction_completed_at timestamptz,
  ADD COLUMN IF NOT EXISTS trigger_reason text,
  ADD COLUMN IF NOT EXISTS prevention_plan text,
  ADD COLUMN IF NOT EXISTS extra_private_note text;
