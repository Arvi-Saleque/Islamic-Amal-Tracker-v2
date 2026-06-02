/// Configuration layer for Supabase integration.
/// Reads values from dart-define environment variables.
class SupabaseConfig {
  const SupabaseConfig._();

  /// The Supabase Project URL.
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://xwrbmnsswxaytatzvhnh.supabase.co',
  );

  /// The Supabase publishable anonymous key.
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_n_7qNp4grWIlckHBUf_dig_uTgPkzlD',
  );

  /// Returns true if both the URL and Anon Key are configured and valid.
  static bool get isValid {
    return url.trim().isNotEmpty && anonKey.trim().isNotEmpty;
  }
}
