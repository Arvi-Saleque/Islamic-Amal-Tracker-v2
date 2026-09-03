import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sync/data/device_registration_service.dart';
import '../../sync/data/local_data_adoption_service.dart';
import '../../sync/data/sync_metadata_repository.dart';
import '../../sync/application/sync_startup_coordinator.dart';
import '../data/supabase_auth_repository.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import '../../sync/application/phase6_manual_push_controller.dart';
import 'auth_error_mapper.dart';
import 'auth_state.dart';
import '../../utils/log_sanitizer.dart';
import '../../widgets/home_widget_sign_out_cleanup_service.dart';
import '../data/local_account_data_cleanup_service.dart';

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
  late final SyncStartupCoordinatorContract _syncStartupCoordinator;
  late final HomeWidgetSignOutCleanup _homeWidgetSignOutCleanup;
  late final LocalAccountDataCleanup _localAccountDataCleanup;
  StreamSubscription<AuthUser?>? _subscription;
  String? _lastAdoptedUserId;
  String? _loginSuccessInFlightUserId;
  Future<void>? _loginSuccessInFlight;
  bool _explicitSignInInProgress = false;

  @override
  AuthState build() {
    _repository = ref.watch(authRepositoryProvider);
    _adoptionService = ref.watch(localDataAdoptionServiceProvider);
    _registrationService = ref.watch(deviceRegistrationServiceProvider);
    _metadataRepository = ref.watch(syncMetadataRepositoryProvider);
    _syncStartupCoordinator = ref.watch(syncStartupCoordinatorProvider);
    _homeWidgetSignOutCleanup = ref.watch(homeWidgetSignOutCleanupProvider);
    _localAccountDataCleanup = ref.watch(localAccountDataCleanupProvider);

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

      // Refresh first so restored app sessions are validated when possible.
      // SupabaseAuthRepository falls back to the local session when offline.
      final user =
          await _repository.refreshSession() ?? _repository.currentUser;
      if (user != null) {
        // Validate account attachment on app startup (Requirement 4)
        await _handleLoginSuccess(user);
      } else {
        state = const AuthUnauthenticated();
      }
    } catch (e) {
      _logAuthFailure('startup init', e);
      final result = AuthErrorMapper.map(e);
      state = AuthFailure(result.key, reason: result.reason);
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
          await _handleLoginSuccess(
            user,
            preferCloudRestoreBeforeAdoption: _explicitSignInInProgress,
          );
        }
      } catch (e) {
        _logAuthFailure('auth state stream', e);
        final result = AuthErrorMapper.map(e);
        state = AuthFailure(result.key, reason: result.reason);
      }
    });
  }

  Future<void> _handleLoginSuccess(
    AuthUser user, {
    bool preferCloudRestoreBeforeAdoption = false,
  }) {
    final inFlight = _loginSuccessInFlight;
    if (_loginSuccessInFlightUserId == user.id && inFlight != null) {
      return inFlight;
    }

    final future = _handleLoginSuccessOnce(
      user,
      preferCloudRestoreBeforeAdoption: preferCloudRestoreBeforeAdoption,
    );
    _loginSuccessInFlightUserId = user.id;
    _loginSuccessInFlight = future;
    future.whenComplete(() {
      if (identical(_loginSuccessInFlight, future)) {
        _loginSuccessInFlight = null;
        _loginSuccessInFlightUserId = null;
      }
    });
    return future;
  }

  Future<void> _handleLoginSuccessOnce(
    AuthUser user, {
    required bool preferCloudRestoreBeforeAdoption,
  }) async {
    // Skip duplicate adoption/registration calls (Requirement 1)
    if (_lastAdoptedUserId == user.id) {
      if (state is! AuthAuthenticated) {
        state = AuthAuthenticated(user);
      }
      return;
    }

    state = const AuthLoading();
    try {
      if (preferCloudRestoreBeforeAdoption &&
          await _metadataRepository.getAttachedCloudUserId() == null) {
        state = AuthAuthenticated(
          user,
          restoreStatus: AuthRestoreStatus.restoring,
        );
        final restoreResult = await _syncStartupCoordinator
            .handleSuccessfulLogin(userId: user.id);
        if (restoreResult.status !=
            SyncStartupStatus.localUnsyncedAnonymousDataExists) {
          if (restoreResult.status == SyncStartupStatus.bootstrapRestored) {
            await _metadataRepository.setAttachedCloudUserId(user.id);
          }
          _lastAdoptedUserId = user.id;
          _startAuthenticatedSideEffects(user);
          state = AuthAuthenticated(
            user,
            restoreStatus: _restoreStatusFor(restoreResult.status),
            restoreMessage: restoreResult.errorMessage,
          );
          return;
        }
      }

      final adoptionResult = await _adoptionService.adoptLocalData(user.id);

      if (adoptionResult == AdoptionResult.accountMismatch) {
        // Block adoption, sign out from Supabase, clear current_user_id, keep attached_cloud_user_id (Requirement 3)
        _lastAdoptedUserId = null;
        try {
          await _repository.signOut();
          await _metadataRepository.setCurrentUserId(null);
        } finally {
          await _clearHomeWidgetsAfterSignOut();
        }
        state = const AuthAccountMismatch(
          'This device is already linked to a different cloud account.',
        );
      } else {
        if (adoptionResult == AdoptionResult.alreadyAttached) {
          // Legacy backstop for databases attached before DEFAULT-005. Fresh
          // adoption now persists the complete pending-sync state itself.
          await _adoptionService.repairMissingDefaultCategories(user.id);
        }
        _lastAdoptedUserId = user.id;
        state = AuthAuthenticated(
          user,
          restoreStatus: AuthRestoreStatus.restoring,
        );
        _startAuthenticatedSideEffects(user);
        unawaited(_runPostLoginSync(user));
      }
    } catch (e) {
      _logAuthFailure('transactional guest adoption', e);
      final result = AuthErrorMapper.map(e);
      state = AuthFailure(result.key, reason: result.reason);
    }
  }

  void _startAuthenticatedSideEffects(AuthUser user) {
    // Background best-effort device registration (fails gracefully on offline/network errors)
    unawaited(
      _registrationService.registerDevice(user.id).catchError((Object e) {
        // Absorbed background failure (Requirement 6: does not change authenticated state)
        return;
      }),
    );
    ref.invalidate(phase6ManualPushControllerProvider);
  }

  /// Sign up a new user with email and password.
  Future<void> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    state = const AuthLoading();
    try {
      final result = await _repository.signUp(
        email: email,
        password: password,
        displayName: displayName,
      );
      if (result.hasSession) {
        await _handleLoginSuccess(result.user);
      } else {
        _lastAdoptedUserId = null;
        state = AuthEmailConfirmationRequired(result.user.email);
      }
    } catch (e) {
      _logAuthFailure('sign up', e);
      final result = AuthErrorMapper.map(e);
      state = AuthFailure(result.key, reason: result.reason);
    }
  }

  /// Sign in an existing user with email and password.
  Future<void> signIn({required String email, required String password}) async {
    state = const AuthLoading();
    _explicitSignInInProgress = true;
    try {
      final user = await _repository.signIn(email: email, password: password);
      await _handleLoginSuccess(user, preferCloudRestoreBeforeAdoption: true);
    } catch (e) {
      _logAuthFailure('sign in', e);
      final result = AuthErrorMapper.map(e);
      state = AuthFailure(result.key, reason: result.reason);
    } finally {
      _explicitSignInInProgress = false;
    }
  }

  /// Sign out the currently logged-in user.
  Future<void> signOut() async {
    state = const AuthLoading();
    try {
      _lastAdoptedUserId = null;
      try {
        await _repository.signOut();
        await _localAccountDataCleanup.clearForSignOut();
      } finally {
        await _clearHomeWidgetsAfterSignOut();
      }
      state = const AuthUnauthenticated();
    } catch (e) {
      _logAuthFailure('sign out', e);
    }
  }

  Future<AuthErrorResult?> resetPassword(String email) async {
    try {
      await _repository.resetPassword(email);
      return null; // success
    } catch (e) {
      _logAuthFailure('reset password', e);
      return AuthErrorMapper.map(e);
    }
  }

  Future<AuthErrorResult?> updatePassword(String newPassword) async {
    try {
      await _repository.updatePassword(newPassword);
      return null; // success
    } catch (e) {
      _logAuthFailure('update password', e);
      return AuthErrorMapper.map(e);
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
      _logAuthFailure('session refresh', e);
      final result = AuthErrorMapper.map(e);
      state = AuthFailure(result.key, reason: result.reason);
    }
  }

  Future<void> retryBootstrapRestore() async {
    final current = state;
    final user = current is AuthAuthenticated
        ? current.user
        : _repository.currentUser ?? await _repository.refreshSession();
    if (user == null) {
      state = const AuthUnauthenticated();
      return;
    }
    await _runPostLoginSync(user);
  }

  Future<void> _runPostLoginSync(AuthUser user) async {
    state = AuthAuthenticated(user, restoreStatus: AuthRestoreStatus.restoring);
    try {
      final result = await _syncStartupCoordinator.handleSuccessfulLogin(
        userId: user.id,
      );
      final current = state;
      if (current is AuthAuthenticated && current.user.id == user.id) {
        state = AuthAuthenticated(
          current.user,
          restoreStatus: _restoreStatusFor(result.status),
          restoreMessage: result.errorMessage,
        );
      }
    } catch (e) {
      _logAuthFailure('sync startup', e);
      final current = state;
      if (current is AuthAuthenticated && current.user.id == user.id) {
        state = AuthAuthenticated(
          current.user,
          restoreStatus: AuthRestoreStatus.failed,
          restoreMessage: 'Bootstrap restore failed.',
        );
      }
    }
  }

  Future<void> _clearHomeWidgetsAfterSignOut() async {
    try {
      await _homeWidgetSignOutCleanup.clear();
    } catch (e) {
      // Signing out must still complete if the platform widget host is
      // temporarily unavailable. A later authenticated refresh rewrites data.
      _logAuthFailure('home widget sign-out cleanup', e);
    }
  }

  AuthRestoreStatus _restoreStatusFor(SyncStartupStatus status) {
    return switch (status) {
      SyncStartupStatus.bootstrapRestored =>
        AuthRestoreStatus.bootstrapRestored,
      SyncStartupStatus.normalPullRan => AuthRestoreStatus.normalPullComplete,
      SyncStartupStatus.normalSyncFailed => AuthRestoreStatus.syncFailed,
      SyncStartupStatus.bootstrapRestorePendingOffline ||
      SyncStartupStatus.normalPullSkippedOffline =>
        AuthRestoreStatus.pendingOffline,
      SyncStartupStatus.differentUserLocalDataExists ||
      SyncStartupStatus.localUnsyncedAnonymousDataExists =>
        AuthRestoreStatus.blocked,
      SyncStartupStatus.bootstrapRestoreFailed => AuthRestoreStatus.failed,
    };
  }

  void _logAuthFailure(String operation, Object error) {
    debugPrint(
      'AuthNotifier: $operation failed. '
      'Type: ${error.runtimeType}. Detail: ${_sanitizeAuthLog(error)}',
    );
  }

  String _sanitizeAuthLog(Object error) {
    return LogSanitizer.sanitizeString(error.toString());
  }
}
