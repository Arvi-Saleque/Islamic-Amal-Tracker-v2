/// Features built but held back from a release. Flip one to `true` to ship
/// it; the code, tests and server side stay in place meanwhile.
abstract final class FeatureFlags {
  /// Mentor sharing (Settings → মেন্টর, the Time tab card, summary upload,
  /// hard-mode unlock codes). Off for 2.1.0: tested and shipped in the next
  /// release (user's decision, 2026-11-10). The server side (0065-0068) is
  /// live and unused while this is off.
  static const mentor = false;
}
