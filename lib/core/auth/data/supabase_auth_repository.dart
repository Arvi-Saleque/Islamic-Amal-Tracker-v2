import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as net;

import '../../supabase/supabase_client_provider.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// Riverpod provider for the [AuthRepository] interface.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return SupabaseAuthRepository(client);
});

/// Supabase-backed implementation of the [AuthRepository] interface.
class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client);

  final net.SupabaseClient? _client;

  net.SupabaseClient get _ensureClient {
    final client = _client;
    if (client == null) {
      throw StateError(
        'Supabase is not initialized. '
        'Verify SUPABASE_URL and SUPABASE_ANON_KEY are provided.',
      );
    }
    return client;
  }

  @override
  Stream<AuthUser?> authStateChanges() {
    final client = _client;
    if (client == null) {
      return Stream.value(null);
    }
    return client.auth.onAuthStateChange.map((data) {
      final user = data.session?.user;
      return user != null ? _mapUser(user) : null;
    });
  }

  @override
  AuthUser? get currentUser {
    final client = _client;
    if (client == null) return null;
    final user = client.auth.currentUser;
    return user != null ? _mapUser(user) : null;
  }

  @override
  Future<AuthSignUpResult> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final client = _ensureClient;
    final response = await client.auth.signUp(
      email: email,
      password: password,
      data: displayName != null ? {'display_name': displayName} : null,
    );
    final user = response.user;
    if (user == null) {
      throw StateError('Sign up succeeded but returned no user.');
    }
    // An email that already has a confirmed account comes back as a user with
    // no identities and no email is sent (Supabase hides that the account
    // exists). Say so instead of "check your email".
    if (response.session == null && (user.identities?.isEmpty ?? false)) {
      throw const net.AuthException(
        'User already registered',
        code: 'user_already_exists',
      );
    }
    return AuthSignUpResult(
      user: _mapUser(user),
      hasSession: response.session != null,
    );
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final client = _ensureClient;
    final response = await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw StateError('Sign in succeeded but returned no user.');
    }
    return _mapUser(user);
  }

  @override
  Future<void> signOut() async {
    final client = _ensureClient;
    await client.auth.signOut();
  }

  @override
  Future<AuthUser?> refreshSession() async {
    final client = _client;
    if (client == null) return null;
    try {
      final response = await client.auth.refreshSession();
      final user = response.user;
      return user != null ? _mapUser(user) : null;
    } catch (_) {
      // Best effort: fallback to existing session user if offline/handshake fails
      final user = client.auth.currentUser;
      return user != null ? _mapUser(user) : null;
    }
  }

  @override
  Future<void> resendSignUpConfirmation(String email) async {
    final client = _ensureClient;
    await client.auth.resend(type: net.OtpType.signup, email: email);
  }

  @override
  Future<void> resetPassword(String email) async {
    final client = _ensureClient;
    await client.auth.resetPasswordForEmail(
      email,
      redirectTo: 'io.supabase.amaltracker://login-callback/',
    );
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    final client = _ensureClient;
    await client.auth.updateUser(net.UserAttributes(password: newPassword));
  }

  AuthUser _mapUser(net.User user) {
    return AuthUser(
      id: user.id,
      email: user.email ?? '',
      displayName: user.userMetadata?['display_name'] as String?,
    );
  }
}
