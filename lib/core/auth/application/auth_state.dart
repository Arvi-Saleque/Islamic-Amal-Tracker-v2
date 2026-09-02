import '../domain/auth_user.dart';

/// Sealed class representing the different states of authentication.
sealed class AuthState {
  const AuthState();
}

/// The initial state when the auth system is starting up.
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// State when an authentication operation is in progress.
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// State when the user is successfully authenticated.
class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(
    this.user, {
    this.restoreStatus = AuthRestoreStatus.idle,
    this.restoreMessage,
  });

  final AuthUser user;
  final AuthRestoreStatus restoreStatus;
  final String? restoreMessage;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthAuthenticated &&
          runtimeType == other.runtimeType &&
          user == other.user &&
          restoreStatus == other.restoreStatus &&
          restoreMessage == other.restoreMessage;

  @override
  int get hashCode => Object.hash(user, restoreStatus, restoreMessage);

  @override
  String toString() {
    return 'AuthAuthenticated('
        'user: $user, '
        'restoreStatus: $restoreStatus, '
        'restoreMessage: $restoreMessage'
        ')';
  }
}

enum AuthRestoreStatus {
  idle,
  restoring,
  bootstrapRestored,
  normalPullComplete,
  syncFailed,
  pendingOffline,
  blocked,
  failed,
}

/// State when there is no authenticated user session.
class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// State after sign-up succeeds but the user still needs to confirm email
/// before a session exists.
class AuthEmailConfirmationRequired extends AuthState {
  const AuthEmailConfirmationRequired(this.email);

  final String email;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthEmailConfirmationRequired &&
          runtimeType == other.runtimeType &&
          email == other.email;

  @override
  int get hashCode => email.hashCode;

  @override
  String toString() => 'AuthEmailConfirmationRequired(email: $email)';
}

/// Enum representing structured reasons for an authentication failure,
/// allowing the presentation layer to take specific programmatic actions.
enum AuthFailureReason {
  invalidEmail,
  weakPassword,
  samePassword,
  emailAlreadyRegistered,
  emailNotFound,
  wrongPassword,
  invalidCredentials,
  emailNotConfirmed,
  tooManyRequests,
  networkUnavailable,
  cloudUnavailable,
  timeout,
  unknown,
}

/// State when an authentication operation fails (e.g. invalid password).
class AuthFailure extends AuthState {
  const AuthFailure(this.message, {this.reason = AuthFailureReason.unknown});

  final String message;
  final AuthFailureReason reason;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthFailure &&
          runtimeType == other.runtimeType &&
          message == other.message &&
          reason == other.reason;

  @override
  int get hashCode => Object.hash(message, reason);

  @override
  String toString() => 'AuthFailure(message: $message, reason: $reason)';
}

/// State when a user tries to log in with an account that does not match the
/// device's already attached cloud account.
class AuthAccountMismatch extends AuthState {
  const AuthAccountMismatch(this.message);

  final String message;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthAccountMismatch &&
          runtimeType == other.runtimeType &&
          message == other.message;

  @override
  int get hashCode => message.hashCode;

  @override
  String toString() => 'AuthAccountMismatch(message: $message)';
}
