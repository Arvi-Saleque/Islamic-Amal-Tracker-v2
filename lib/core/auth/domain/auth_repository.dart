import 'auth_state.dart';
import 'auth_user.dart';

/// App-level auth boundary used by feature code.
///
/// Future backend-specific implementations, such as a Supabase-backed
/// repository, must stay behind this interface.
///
/// UI auth screens may call auth providers/controllers that depend on this
/// boundary. They must not call Supabase or any backend auth SDK directly.
///
/// Non-auth feature screens must not call backend/auth directly.
///
/// Like all repositories, implementations of [AuthRepository] act as the write
/// boundary for future sync.
abstract interface class AuthRepository {
  Stream<AuthState> authStateChanges();

  Future<AuthState> currentAuthState();

  Future<AppAuthUser> signUpWithEmailPassword({
    required String email,
    required String password,
    String? displayName,
  });

  Future<AppAuthUser> signInWithEmailPassword({
    required String email,
    required String password,
  });

  Future<void> signOut();

  Future<void> refreshSession();
}
