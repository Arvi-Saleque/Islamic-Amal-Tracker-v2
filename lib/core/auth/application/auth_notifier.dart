import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sync/data/device_registration_service.dart';
import '../../sync/data/local_data_adoption_service.dart';
import '../../sync/data/sync_metadata_repository.dart';
import '../data/supabase_auth_repository.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import 'auth_state.dart';

/// Riverpod provider for [AuthNotifier] and [AuthState].
final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

/// Manages authentication application state and offline-first identity adoption flows.
class AuthNotifier extends Notifier<AuthState> {
  late final AuthRepository _repository;
  late final LocalDataAdoptionService _adoptionService;
  late final DeviceRegistrationService _registrationService;
  late final SyncMetadataRepository _metadataRepository;
  StreamSubscription<AuthUser?>? _subscription;

  @override
  AuthState build() {
    _repository = ref.watch(authRepositoryProvider);
    _adoptionService = ref.watch(localDataAdoptionServiceProvider);
    _registrationService = ref.watch(deviceRegistrationServiceProvider);
    _metadataRepository = ref.watch(syncMetadataRepositoryProvider);

    ref.onDispose(() {
      _subscription?.cancel();
    });

    _init();

    return const AuthInitial();
  }

  Future<void> _init() async {
    // Ensure that device_id is generated and stable before anything else
    await _metadataRepository.ensureDeviceId();

    // Check if there is an active session
    final user = _repository.currentUser;
    if (user != null) {
      state = AuthAuthenticated(user);
    } else {
      state = const AuthUnauthenticated();
    }

    // Stream state updates
    _subscription = _repository.authStateChanges().listen((user) async {
      if (user == null) {
        // Only clear current user if we are not already unauthenticated or mismatched
        if (state is AuthAuthenticated) {
          await _metadataRepository.setCurrentUserId(null);
          state = const AuthUnauthenticated();
        }
      } else {
        await _handleLoginSuccess(user);
      }
    });
  }

  Future<void> _handleLoginSuccess(AuthUser user) async {
    state = const AuthLoading();
    final adoptionResult = await _adoptionService.adoptLocalData(user.id);

    if (adoptionResult == AdoptionResult.accountMismatch) {
      // Block adoption, sign out from Supabase, and transition to accountMismatch state
      await _repository.signOut();
      await _metadataRepository.setCurrentUserId(null);
      state = const AuthAccountMismatch(
        'This device is already linked to a different cloud account.',
      );
    } else {
      state = AuthAuthenticated(user);
      // Background best-effort device registration (fails gracefully on offline/network errors)
      unawaited(_registrationService.registerDevice(user.id));
    }
  }

  /// Sign up a new user with email and password.
  Future<void> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    state = const AuthLoading();
    try {
      await _repository.signUp(
        email: email,
        password: password,
        displayName: displayName,
      );
    } catch (e) {
      state = AuthFailure(e.toString());
    }
  }

  /// Sign in an existing user with email and password.
  Future<void> signIn({required String email, required String password}) async {
    state = const AuthLoading();
    try {
      await _repository.signIn(
        email: email,
        password: password,
      );
    } catch (e) {
      state = AuthFailure(e.toString());
    }
  }

  /// Sign out the currently logged-in user.
  Future<void> signOut() async {
    state = const AuthLoading();
    try {
      await _repository.signOut();
      await _metadataRepository.setCurrentUserId(null);
      state = const AuthUnauthenticated();
    } catch (e) {
      state = AuthFailure(e.toString());
    }
  }

  /// Manually refresh the user authentication session.
  Future<void> refreshSession() async {
    await _repository.refreshSession();
  }
}
