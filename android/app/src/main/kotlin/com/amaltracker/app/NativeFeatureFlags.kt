package com.amaltracker.app

/**
 * The phone side of `lib/src/core/feature_flags.dart`: keep the two in step.
 *
 * Both features were held back from 4112 (the owner, 2026-12-18); strict
 * alarm was turned back on for 4112 (the owner, 2026-12-20). While a flag is
 * false the feature never acts, even for a tester who turned it on in an
 * earlier test build. Turning one on also needs its manifest entries (see
 * the comments in AndroidManifest.xml) and Play's declarations.
 */
object NativeFeatureFlags {
    /** Strict alarm protection ([AlarmGuardSettings]). */
    const val STRICT_ALARM = true

    /** Content filter ([FilterVpnService], [ContentGuard]). */
    const val CONTENT_FILTER = false
}
