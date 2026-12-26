import 'package:shared_preferences/shared_preferences.dart';

/// The browser build's own address, where Supabase sends the user back after
/// Google or a password-reset link (the page's address without its query or
/// `#/route`). It has to be in the Supabase project's Redirect URLs, or
/// Supabase falls back to the Site URL.
String webAuthRedirectUrl() {
  final base = Uri.base;
  return Uri(
    scheme: base.scheme,
    host: base.host,
    port: base.hasPort ? base.port : null,
    path: base.path.isEmpty ? '/' : base.path,
  ).toString();
}

/// Set just before the browser leaves for Google, so the page that comes
/// back treats the new session like a sign-in the user just made (a cloud
/// backup is restored first), not like a session found at start-up.
const webGoogleSignInPendingKey = 'auth.web_google_sign_in_pending';

Future<void> markWebGoogleSignInPending() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(webGoogleSignInPendingKey, true);
}

/// Whether this start came back from Google; reading it clears it.
Future<bool> takeWebGoogleSignInPending() async {
  final prefs = await SharedPreferences.getInstance();
  final pending = prefs.getBool(webGoogleSignInPendingKey) ?? false;
  if (pending) await prefs.remove(webGoogleSignInPendingKey);
  return pending;
}
