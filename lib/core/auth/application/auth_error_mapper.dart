import 'package:supabase_flutter/supabase_flutter.dart';

/// Mapper utility to safely convert backend, network, and internal exceptions
/// into clean, user-friendly localization keys, ensuring technical or sensitive
/// information is never exposed to the client UI.
class AuthErrorMapper {
  const AuthErrorMapper._();

  /// Maps any caught [error] exception into a safe, localized translation key string.
  static String map(Object error) {
    // 1. Handle Supabase API Auth Exceptions
    if (error is AuthApiException) {
      final code = error.code;
      final status = error.statusCode;
      final msg = error.message.toLowerCase();

      if (status == '429' || code == 'over_email_send_rate_limit' || msg.contains('rate limit exceeded')) {
        return 'authErrorTooManyAttempts';
      }
      if (code == 'email_not_confirmed' || msg.contains('email not confirmed')) {
        return 'authErrorEmailNotConfirmed';
      }
      if (code == 'otp_expired' || msg.contains('otp expired') || msg.contains('expired')) {
        return 'authErrorOtpExpired';
      }
      if (code == 'invalid_credentials' || msg.contains('invalid login credentials') || msg.contains('invalid credentials')) {
        return 'authErrorInvalidCredentials';
      }
      if (code == 'user_already_exists' ||
          code == 'email_exists' ||
          msg.contains('user already exists') ||
          msg.contains('email exists') ||
          msg.contains('duplicate email')) {
        return 'authErrorUserAlreadyExists';
      }
    }

    // 2. Handle Network / Connection / Retry exceptions
    if (error is AuthRetryableFetchException) {
      return 'authErrorNetworkFailure';
    }
    final errorString = error.toString().toLowerCase();

    // Check generic invalid credentials patterns
    if (errorString.contains('invalid credentials') ||
        errorString.contains('invalid login credentials') ||
        errorString.contains('invalid email or password')) {
      return 'authErrorInvalidCredentials';
    }
    if (errorString.contains('socketexception') ||
        errorString.contains('clientexception') ||
        errorString.contains('httpexception') ||
        errorString.contains('timeoutexception') ||
        errorString.contains('failed host lookup') ||
        errorString.contains('connection failed') ||
        errorString.contains('network') ||
        errorString.contains('fetch')) {
      return 'authErrorNetworkFailure';
    }

    // 3. Handle Configuration / URL / Initialisation exceptions
    if (errorString.contains('supabase is not initialized') ||
        errorString.contains('supabaseurl is null') ||
        errorString.contains('supabaseanonkey is null') ||
        errorString.contains('url is null') ||
        errorString.contains('anonkey is null')) {
      return 'authErrorMissingConfig';
    }

    if (errorString.contains('hhttps') ||
        errorString.contains('unsupported scheme') ||
        errorString.contains('invalid url') ||
        errorString.contains('malformed url')) {
      return 'authErrorInvalidConfig';
    }

    // 4. Handle Local SQLite / Drift Transaction / Bad State exceptions
    if (errorString.contains('bad state') ||
        errorString.contains('too many elements') ||
        errorString.contains('local account setup') ||
        errorString.contains('sqlite') ||
        errorString.contains('drift') ||
        errorString.contains('transaction') ||
        errorString.contains('attached_cloud_user_id') ||
        errorString.contains('current_user_id')) {
      return 'authErrorLocalSetupFailure';
    }

    // 5. Fallback for unexpected generic exceptions
    return 'authErrorUnknown';
  }
}
