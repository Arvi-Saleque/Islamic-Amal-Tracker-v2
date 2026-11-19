import 'package:flutter/foundation.dart';

/// Configuration layer for Supabase integration.
/// Reads values from dart-define environment variables.
class SupabaseConfig {
  const SupabaseConfig._();

  /// The Supabase Project URL.
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  /// The Supabase publishable anonymous key.
  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// Returns true if both the URL and Anon Key are configured and valid.
  static bool get isValid => isValidConfig(url: url, anonKey: anonKey);

  /// Returns true if [url] and [anonKey] represent a valid Supabase project configuration.
  static bool isValidConfig({
    required String url,
    required String anonKey,
    bool isRelease = false,
  }) {
    return getValidationErrors(
      url: url,
      anonKey: anonKey,
      isRelease: isRelease,
    ).isEmpty;
  }

  /// Evaluates [url] and [anonKey] and returns any configuration error descriptions.
  static List<String> getValidationErrors({
    required String url,
    required String anonKey,
    bool isRelease = false,
  }) {
    final errors = <String>[];
    final trimmedUrl = url.trim();
    final trimmedKey = anonKey.trim();

    if (trimmedUrl.isEmpty) {
      errors.add('SUPABASE_URL is missing or empty.');
    } else {
      final uri = Uri.tryParse(trimmedUrl);
      if (uri == null || uri.host.isEmpty || !uri.hasScheme) {
        errors.add('SUPABASE_URL "$trimmedUrl" is not a valid URL.');
      } else if (isRelease && !uri.isScheme('https')) {
        errors.add(
          'SUPABASE_URL must use https:// in release builds. Got scheme: "${uri.scheme}".',
        );
      } else if (!uri.isScheme('https') && !uri.isScheme('http')) {
        errors.add('SUPABASE_URL scheme must be http or https.');
      } else if (!uri.host.contains('.') && uri.host != 'localhost') {
        errors.add(
          'SUPABASE_URL host "${uri.host}" is not a valid domain or localhost.',
        );
      }
    }

    if (trimmedKey.isEmpty) {
      errors.add('SUPABASE_ANON_KEY is missing or empty.');
    } else if (trimmedKey.length < 20) {
      errors.add(
        'SUPABASE_ANON_KEY is suspiciously short (less than 20 characters).',
      );
    } else {
      final lowerKey = trimmedKey.toLowerCase();
      if (lowerKey.contains('your-') ||
          lowerKey.contains('placeholder') ||
          lowerKey.contains('todo') ||
          lowerKey.contains('dummy')) {
        errors.add('SUPABASE_ANON_KEY appears to contain placeholder text.');
      }
    }

    return errors;
  }

  /// Ensures that required Supabase environment defines are present and valid for release builds.
  /// Throws a descriptive [StateError] if running in release mode without valid configuration.
  static void ensureValidForRelease({bool isRelease = kReleaseMode}) {
    if (!isRelease) return;

    final errors = getValidationErrors(
      url: url,
      anonKey: anonKey,
      isRelease: true,
    );

    if (errors.isNotEmpty) {
      throw StateError(
        'RELEASE CONFIGURATION ERROR (C6 Enforcement):\n'
        'Release builds require valid production Supabase credentials.\n'
        'The following errors were detected:\n'
        '${errors.map((e) => ' - $e').join('\n')}\n\n'
        'Please build the release artifact with valid dart-defines:\n'
        'flutter build appbundle --release '
        '--dart-define=SUPABASE_URL=https://<project-ref>.supabase.co '
        '--dart-define=SUPABASE_ANON_KEY=<public-anon-key>',
      );
    }
  }
}
