import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_state.dart';

/// Structured error result containing the safe localization key and the typed reason.
class AuthErrorResult {
  const AuthErrorResult(this.key, this.reason);
  final String key;
  final AuthFailureReason reason;
}

/// Mapper utility to safely convert backend, network, and internal exceptions
/// into clean, user-friendly localization keys and typed failure reasons, ensuring
/// technical or sensitive information is never exposed to the client UI.
class AuthErrorMapper {
  const AuthErrorMapper._();

  /// Maps any caught [error] exception into a safe [AuthErrorResult] containing localization keys and typed reasons.
  static AuthErrorResult map(Object error) {
    // 0. Google account picker (Credential Manager) errors. A closed picker
    // never gets here: the repository returns null for it.
    if (error is GoogleSignInException) {
      switch (error.code) {
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          return const AuthErrorResult(
            'authErrorGoogleUnavailable',
            AuthFailureReason.cloudUnavailable,
          );
        default:
          return const AuthErrorResult(
            'authErrorGoogleFailed',
            AuthFailureReason.unknown,
          );
      }
    }

    // 1. Handle Supabase API Auth Exceptions
    if (error is AuthException) {
      final code = error is AuthApiException ? error.code : null;
      final status = error is AuthApiException ? error.statusCode : null;
      final msg = error.message.toLowerCase();

      // Google ID token refused: provider off in the dashboard, client ID
      // not listed there, or a nonce mismatch. Setup problems, not the user's.
      if (code == 'provider_disabled' ||
          msg.contains('provider is not enabled') ||
          msg.contains('unsupported provider') ||
          msg.contains('unacceptable audience') ||
          msg.contains('nonce')) {
        return const AuthErrorResult(
          'authErrorGoogleUnavailable',
          AuthFailureReason.cloudUnavailable,
        );
      }

      if (status == '429' ||
          code == 'over_email_send_rate_limit' ||
          msg.contains('rate limit exceeded') ||
          msg.contains('too many requests')) {
        return const AuthErrorResult(
          'authErrorTooManyRequests',
          AuthFailureReason.tooManyRequests,
        );
      }
      if (code == 'email_not_confirmed' ||
          msg.contains('email not confirmed')) {
        return const AuthErrorResult(
          'authErrorEmailNotConfirmed',
          AuthFailureReason.emailNotConfirmed,
        );
      }
      if (code == 'otp_expired' ||
          msg.contains('otp expired') ||
          msg.contains('expired')) {
        return const AuthErrorResult(
          'authErrorOtpExpired',
          AuthFailureReason.timeout,
        );
      }
      if (code == 'invalid_credentials' ||
          msg.contains('invalid login credentials') ||
          msg.contains('invalid credentials')) {
        return const AuthErrorResult(
          'authErrorInvalidCredentials',
          AuthFailureReason.invalidCredentials,
        );
      }
      if (code == 'user_already_exists' ||
          code == 'email_exists' ||
          msg.contains('user already exists') ||
          msg.contains('email exists') ||
          msg.contains('duplicate email') ||
          msg.contains('already registered') ||
          msg.contains('already exists')) {
        return const AuthErrorResult(
          'authErrorUserAlreadyExists',
          AuthFailureReason.emailAlreadyRegistered,
        );
      }
      if (code == 'same_password' ||
          msg.contains('different from the old password')) {
        return const AuthErrorResult(
          'authErrorSamePassword',
          AuthFailureReason.samePassword,
        );
      }
      if (code == 'weak_password' ||
          msg.contains('weak password') ||
          msg.contains('password should be') ||
          msg.contains('too weak')) {
        return const AuthErrorResult(
          'authErrorWeakPassword',
          AuthFailureReason.weakPassword,
        );
      }
    }

    // 2. Handle Network / Connection / Retry exceptions
    if (error is AuthRetryableFetchException) {
      return const AuthErrorResult(
        'authErrorCloudUnavailable',
        AuthFailureReason.cloudUnavailable,
      );
    }
    final errorString = error.toString().toLowerCase();

    // Check generic invalid credentials patterns
    if (errorString.contains('invalid credentials') ||
        errorString.contains('invalid login credentials') ||
        errorString.contains('invalid email or password')) {
      return const AuthErrorResult(
        'authErrorInvalidCredentials',
        AuthFailureReason.invalidCredentials,
      );
    }

    if (errorString.contains('user already exists') ||
        errorString.contains('email exists') ||
        errorString.contains('duplicate email') ||
        errorString.contains('already registered') ||
        errorString.contains('already exists')) {
      return const AuthErrorResult(
        'authErrorUserAlreadyExists',
        AuthFailureReason.emailAlreadyRegistered,
      );
    }

    // Distinguish SocketException / no internet from TimeoutException / unreachable server
    if (errorString.contains('socketexception') ||
        errorString.contains('failed host lookup') ||
        errorString.contains('connection failed') ||
        errorString.contains('os error 101') || // network unreachable
        errorString.contains('os error 113') || // no route to host
        errorString.contains('network') ||
        errorString.contains('offline')) {
      return const AuthErrorResult(
        'authErrorNetworkFailure',
        AuthFailureReason.networkUnavailable,
      );
    }

    if (errorString.contains('timeoutexception') ||
        errorString.contains('timeout') ||
        errorString.contains('timed out')) {
      return const AuthErrorResult(
        'authErrorTimeout',
        AuthFailureReason.timeout,
      );
    }

    if (errorString.contains('clientexception') ||
        errorString.contains('httpexception') ||
        errorString.contains('fetch') ||
        errorString.contains('server error') ||
        errorString.contains('500') ||
        errorString.contains('502') ||
        errorString.contains('503') ||
        errorString.contains('504')) {
      return const AuthErrorResult(
        'authErrorCloudUnavailable',
        AuthFailureReason.cloudUnavailable,
      );
    }

    // 3. Handle Configuration / URL / Initialisation exceptions
    if (errorString.contains('supabase is not initialized') ||
        errorString.contains('supabaseurl is null') ||
        errorString.contains('supabaseanonkey is null') ||
        errorString.contains('url is null') ||
        errorString.contains('anonkey is null')) {
      return const AuthErrorResult(
        'authErrorMissingConfig',
        AuthFailureReason.cloudUnavailable,
      );
    }

    if (errorString.contains('hhttps') ||
        errorString.contains('unsupported scheme') ||
        errorString.contains('invalid url') ||
        errorString.contains('malformed url')) {
      return const AuthErrorResult(
        'authErrorInvalidConfig',
        AuthFailureReason.cloudUnavailable,
      );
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
      return const AuthErrorResult(
        'authErrorLocalSetupFailure',
        AuthFailureReason.unknown,
      );
    }

    // 5. Fallback for unexpected generic exceptions
    return const AuthErrorResult('authErrorUnknown', AuthFailureReason.unknown);
  }
}
