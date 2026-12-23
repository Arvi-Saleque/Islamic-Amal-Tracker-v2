/// Features built but held back from a release. Flip one to `true` to ship
/// it; the code, tests and server side stay in place meanwhile.
abstract final class FeatureFlags {
  /// Mentor sharing (Settings → মেন্টর, the Time tab card, summary upload,
  /// hard-mode unlock codes). Off for 2.1.0: tested and shipped in the next
  /// release (user's decision, 2026-11-10). The server side (0065-0068) is
  /// live and unused while this is off.
  static const mentor = false;

  /// Strict alarm protection (Settings → কড়া অ্যালার্ম, `AlarmGuardScreen`).
  /// Held back from 4112 on 2026-12-18, turned on for 4112 by the owner on
  /// 2026-12-20, held back again on 2026-12-23 (the owner) after Play
  /// rejected 4113 under the Accessibility API policy. Keep
  /// `NativeFeatureFlags.STRICT_ALARM` and the manifest entries
  /// (`AlarmGuardAccessibilityService`, `AlarmGuardDeviceAdminReceiver`, now
  /// commented out) in step with it; turning it on needs Play's Accessibility
  /// API declaration (listing text and a video).
  static const strictAlarm = false;

  /// Content filter (Settings → কনটেন্ট ফিল্টার, `ContentFilterScreen`,
  /// `contentFilterSyncProvider`). Held back from 4112 (owner, 2026-12-18).
  /// Turning it on also needs `NativeFeatureFlags.CONTENT_FILTER`, the
  /// manifest's `FilterVpnService` (Play VPN declaration) and the shared
  /// accessibility service.
  static const contentFilter = false;

  /// Trusted Circle full access (a friend sees the day in detail; parts,
  /// start day and expiry chosen per friend). Needs migration 0086 on the
  /// live project first (applied and checked by the owner on 2026-12-18);
  /// on from 2.3.20+4112.
  static const partnerFullAccess = true;

  /// The points leaderboard (Stats card, brothers' / sisters' / Rijalul
  /// Fajr boards, My progress). On since 2026-12-19 for the owner's test
  /// build; it needs migration 0087 on the live project
  /// (supabase/migrations/0087_points_leaderboard.sql, run by the owner).
  static const pointsLeaderboard = true;
}
