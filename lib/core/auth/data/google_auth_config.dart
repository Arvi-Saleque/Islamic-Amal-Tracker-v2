/// Settings for "Sign in with Google".
///
/// The Web client ID comes from Google Cloud Console (Clients → the
/// "Web application" client). It is a public value: it goes into
/// `serverClientId`, so Google issues an ID token that Supabase's Google
/// provider accepts. The Android clients (one per signing key SHA-1: upload
/// key, Play app signing key, debug key) need no ID in the app; Google
/// matches the package name and the signing certificate.
class GoogleAuthConfig {
  const GoogleAuthConfig._();

  /// OAuth Web application client ID (Google Cloud project
  /// amal-tracker-516914). Public, safe to ship. A `--dart-define` can
  /// override it.
  static const String webClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue:
        '364045528613-fesvl90mfc1lq0ulg6risblnvl8imbc6.apps.googleusercontent.com',
  );

  /// Whether this build can offer Google sign-in.
  static bool get isConfigured => webClientId.trim().isNotEmpty;
}
