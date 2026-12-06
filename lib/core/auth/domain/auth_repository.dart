import 'auth_user.dart';

/// Result of a sign-up attempt.
///
/// Supabase can create a user without returning a session when email
/// confirmation is enabled, so callers must not treat every sign-up as a
/// completed login.
class AuthSignUpResult {
  const AuthSignUpResult({required this.user, required this.hasSession});

  final AuthUser user;
  final bool hasSession;
}

/// App-level auth repository interface.
/// Encapsulates authentication logic and keeps feature code decoupled from Supabase.
abstract class AuthRepository {
  /// Stream of authentication state changes.
  Stream<AuthUser?> authStateChanges();

  /// Gets the currently authenticated user, or null if unauthenticated.
  AuthUser? get currentUser;

  /// Signs up a user using email and password.
  Future<AuthSignUpResult> signUp({
    required String email,
    required String password,
    String? displayName,
  });

  /// Signs in a user using email and password.
  Future<AuthUser> signIn({required String email, required String password});

  /// Signs in with the user's Google account (Google's account picker).
  /// Returns null when the user closes the picker without choosing.
  Future<AuthUser?> signInWithGoogle();

  /// Signs out the currently authenticated user.
  Future<void> signOut();

  /// Refreshes the current session (best effort).
  /// Returns the refreshed AuthUser, or null if unauthenticated.
  Future<AuthUser?> refreshSession();

  /// Sends the sign-up confirmation email again to an account that has not
  /// confirmed its email yet.
  Future<void> resendSignUpConfirmation(String email);

  /// Sends a password reset email to the given email address.
  Future<void> resetPassword(String email);

  /// Updates the password for the currently authenticated user.
  Future<void> updatePassword(String newPassword);
}
