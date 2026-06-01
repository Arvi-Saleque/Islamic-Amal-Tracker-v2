import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sync/data/device_registration_service.dart';
import '../../sync/data/local_data_adoption_service.dart';
import '../../sync/data/sync_metadata_repository.dart';
import '../data/supabase_auth_repository.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import 'auth_error_mapper.dart';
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
  String? _lastAdoptedUserId;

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
    try {
      // Ensure that device_id is generated and stable before anything else
      await _metadataRepository.ensureDeviceId();

      // Check if there is an active session
      final user = _repository.currentUser;
      if (user != null) {
        // Validate account attachment on app startup (Requirement 4)
        await _handleLoginSuccess(user);
      } else {
        state = const AuthUnauthenticated();
      }
    } catch (e) {
      debugPrint('AuthNotifier: Exception caught in startup init. Safe map to failure. Type: ${e.runtimeType}');
      state = AuthFailure(AuthErrorMapper.map(e));
    }

    // Stream state updates
    _subscription = _repository.authStateChanges().listen((user) async {
      try {
        if (user == null) {
          _lastAdoptedUserId = null;
          // Only clear current user if we are not already unauthenticated or mismatched
          if (state is AuthAuthenticated) {
            await _metadataRepository.setCurrentUserId(null);
            state = const AuthUnauthenticated();
          }
        } else {
          await _handleLoginSuccess(user);
        }
      } catch (e) {
        debugPrint('AuthNotifier: Exception in auth state stream. Type: ${e.runtimeType}');
        state = AuthFailure(AuthErrorMapper.map(e));
      }
    });
  }

  Future<void> _handleLoginSuccess(AuthUser user) async {
    // Skip duplicate adoption/registration calls (Requirement 1)
    if (_lastAdoptedUserId == user.id) {
      state = AuthAuthenticated(user);
      return;
    }

    state = const AuthLoading();
    try {
      final adoptionResult = await _adoptionService.adoptLocalData(user.id);

      if (adoptionResult == AdoptionResult.accountMismatch) {
        // Block adoption, sign out from Supabase, clear current_user_id, keep attached_cloud_user_id (Requirement 3)
        _lastAdoptedUserId = null;
        await _repository.signOut();
        await _metadataRepository.setCurrentUserId(null);
        state = const AuthAccountMismatch(
          'This device is already linked to a different cloud account.',
        );
      } else {
        _lastAdoptedUserId = user.id;
        state = AuthAuthenticated(user);
        // Background best-effort device registration (fails gracefully on offline/network errors)
        unawaited(
          _registrationService.registerDevice(user.id).catchError((Object e) {
            // Absorbed background failure (Requirement 6: does not change authenticated state)
            return;
          }),
        );
      }
    } catch (e) {
      debugPrint('AuthNotifier: Exception in transactional guest adoption. Type: ${e.runtimeType}');
      state = AuthFailure(AuthErrorMapper.map(e));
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
      final user = await _repository.signUp(
        email: email,
        password: password,
        displayName: displayName,
      );
      await _handleLoginSuccess(user);
    } catch (e) {
      debugPrint('AuthNotifier: Sign up failed. Safe map to failure. Type: ${e.runtimeType}');
      state = AuthFailure(AuthErrorMapper.map(e));
    }
  }

  /// Sign in an existing user with email and password.
  Future<void> signIn({required String email, required String password}) async {
    state = const AuthLoading();
    try {
      final user = await _repository.signIn(email: email, password: password);
      await _handleLoginSuccess(user);
    } catch (e) {
      debugPrint('AuthNotifier: Sign in failed. Safe map to failure. Type: ${e.runtimeType}');
      state = AuthFailure(AuthErrorMapper.map(e));
    }
  }

  /// Sign out the currently logged-in user.
  Future<void> signOut() async {
    state = const AuthLoading();
    try {
      _lastAdoptedUserId = null;
      await _repository.signOut();
      await _metadataRepository.setCurrentUserId(null);
      state = const AuthUnauthenticated();
    } catch (e) {
      debugPrint('AuthNotifier: Sign out failed. Safe map to failure. Type: ${e.runtimeType}');
      state = AuthFailure(AuthErrorMapper.map(e));
    }
  }

  /// Manually refresh the user authentication session.
  Future<void> refreshSession() async {
    state = const AuthLoading();
    try {
      final user = await _repository.refreshSession();
      if (user != null) {
        await _handleLoginSuccess(user);
      } else {
        _lastAdoptedUserId = null;
        await _metadataRepository.setCurrentUserId(null);
        state = const AuthUnauthenticated();
      }
    } catch (e) {
      debugPrint('AuthNotifier: Session refresh failed. Safe map to failure. Type: ${e.runtimeType}');
      state = AuthFailure(AuthErrorMapper.map(e));
    }
  }
}
