import 'auth_user.dart';

/// App-level auth repository interface.
/// Encapsulates authentication logic and keeps feature code decoupled from Supabase.
abstract class AuthRepository {
  /// Stream of authentication state changes.
  Stream<AuthUser?> authStateChanges();

  /// Gets the currently authenticated user, or null if unauthenticated.
  AuthUser? get currentUser;

  /// Signs up a user using email and password.
  Future<AuthUser> signUp({
    required String email,
    required String password,
    String? displayName,
  });

  /// Signs in a user using email and password.
  Future<AuthUser> signIn({required String email, required String password});

  /// Signs out the currently authenticated user.
  Future<void> signOut();

  /// Refreshes the current session (best effort).
  /// Returns the refreshed AuthUser, or null if unauthenticated.
  Future<AuthUser?> refreshSession();
}
