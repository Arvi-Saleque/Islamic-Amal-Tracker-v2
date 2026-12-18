package com.amaltracker.app

/**
 * The phone side of `lib/src/core/feature_flags.dart`: keep the two in step.
 *
 * Both features were held back from 4112 (the owner, 2026-12-18). Their code
 * stays; while a flag is false the feature never acts, even for a tester who
 * turned it on in an earlier test build. Turning one on also needs its
 * manifest entries put back (see the comments in AndroidManifest.xml) and
 * Play's declarations.
 */
object NativeFeatureFlags {
    /** Strict alarm protection ([AlarmGuardSettings]). */
    const val STRICT_ALARM = false

    /** Content filter ([FilterVpnService], [ContentGuard]). */
    const val CONTENT_FILTER = false
}
