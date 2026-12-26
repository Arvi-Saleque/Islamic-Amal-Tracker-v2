import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../sync/data/device_registration_service.dart';
import '../../sync/data/local_data_adoption_service.dart';
import '../../sync/data/sync_metadata_repository.dart';
import '../../sync/application/sync_startup_coordinator.dart';
import '../../sync/application/sync_account_generation.dart';
import '../data/supabase_auth_repository.dart';
import '../data/web_auth_redirect.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import '../../sync/application/phase6_manual_push_controller.dart';
import 'auth_error_mapper.dart';
import 'auth_state.dart';
import '../../../src/features/partner_sharing/presentation/providers/partner_sharing_controller.dart';
import '../../utils/log_sanitizer.dart';
import '../../widgets/home_widget_sign_out_cleanup_service.dart';
import '../data/local_account_data_cleanup_service.dart';
import '../data/logout_privacy_guard.dart';
import '../data/logout_reminder_cleanup.dart';
import '../data/logout_sync_boundary.dart';

enum SignOutResult {
  signedOut,
  pendingChanges,

  /// The only thing left unsynced is changes the server keeps refusing.
  /// Signing out again with `discardUnsyncableChanges: true` drops them.
  unsyncableChanges,
  failed,
}

/// Riverpod provider for [AuthNotifier] and [AuthState].
final authNotifierProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

/// True while a sign-out the user started is running. The logout privacy
/// guard is set during every sign-out; only a guard left set when no
/// sign-out is running means one was cut off and needs the recovery screen.
final signOutInProgressProvider = NotifierProvider<SignOutInProgress, bool>(
  SignOutInProgress.new,
);

class SignOutInProgress extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool running) => state = running;
}

/// Manages authentication application state and offline-first identity adoption flows.
class AuthNotifier extends Notifier<AuthState> {
  late final AuthRepository _repository;
  late final LocalDataAdoptionService _adoptionService;
  late final DeviceRegistrationService _registrationService;
  late final SyncMetadataRepository _metadataRepository;
  late final SyncStartupCoordinatorContract _syncStartupCoordinator;
  late final HomeWidgetSignOutCleanup _homeWidgetSignOutCleanup;
  late final LocalAccountDataCleanup _localAccountDataCleanup;
  late final LogoutReminderCleanup _logoutReminderCleanup;
  late final LogoutSyncBoundary _logoutSyncBoundary;
  late final SyncAccountGenerationGuard _syncAccountGeneration;
  StreamSubscription<AuthUser?>? _subscription;
  Future<SignOutResult>? _signOutInFlight;
  bool _signOutActive = false;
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
    _logoutReminderCleanup = ref.watch(logoutReminderCleanupProvider);
    _logoutSyncBoundary = ref.watch(logoutSyncBoundaryProvider);
    _syncAccountGeneration = ref.watch(syncAccountGenerationProvider);

    ref.onDispose(() {
      _subscription?.cancel();
    });

    _init();

    return const AuthInitial();
  }

  Future<void> _init() async {
    try {
      // Preserve the existing synchronous startup device identity step.
      await _metadataRepository.ensureDeviceId();
      if (await ref.read(logoutPrivacyGuardProvider.future)) {
        final pendingUserId = await ref
            .read(logoutPrivacyGuardProvider.notifier)
            .pendingUserId();
        final currentUser = _repository.currentUser;
        if (currentUser == null || currentUser.id != pendingUserId) {
          // Already signed out remotely: changes the server refuses can
          // never be uploaded, so they must not keep the cleanup stuck.
          await _localAccountDataCleanup.clearForSignOut(
            discardUnsyncable: true,
          );
        } else {
          await _logoutReminderCleanup.resumeForAuthenticatedUser();
        }
        await ref.read(logoutPrivacyGuardProvider.notifier).setPending(false);
      }
      // Refresh first so restored app sessions are validated when possible.
      // SupabaseAuthRepository falls back to the local session when offline.
      final user =
          await _repository.refreshSession() ?? _repository.currentUser;
      // The browser build comes back from Google as a fresh page start.
      final backFromGoogle = kIsWeb && await takeWebGoogleSignInPending();
      if (user != null) {
        // Validate account attachment on app startup (Requirement 4)
        await _handleLoginSuccess(
          user,
          preferCloudRestoreBeforeAdoption: backFromGoogle,
        );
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
      if (user == null) {
        _syncAccountGeneration.invalidate();
      } else {
        _syncAccountGeneration.activateUser(user.id);
      }
      if (_signOutActive) return;
      if (ref.read(logoutPrivacyGuardProvider).asData?.value == true) return;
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
    _syncAccountGeneration.activateUser(user.id);
    // Skip duplicate adoption/registration calls (Requirement 1)
    if (_lastAdoptedUserId == user.id) {
      await _logoutReminderCleanup.resumeForAuthenticatedUser();
      if (state is! AuthAuthenticated) {
        state = AuthAuthenticated(user);
      }
      return;
    }

    // Another account's friends must not stay on screen.
    ref.invalidate(partnerSharingControllerProvider);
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
          await _logoutReminderCleanup.resumeForAuthenticatedUser();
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
        _syncAccountGeneration.invalidate();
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
          // Planner rows from before the planner synced (phase 1a builds).
          await _adoptionService.adoptLocalPlannerData(user.id);
        }
        _lastAdoptedUserId = user.id;
        await _logoutReminderCleanup.resumeForAuthenticatedUser();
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

  /// Sign in with the user's Google account. Same path as [signIn] after
  /// that: guest data is adopted, a cloud backup restores first, and another
  /// account than the device's attached one goes to the mismatch screen.
  /// Closing Google's account picker is not an error.
  Future<void> signInWithGoogle() async {
    state = const AuthLoading();
    _explicitSignInInProgress = true;
    try {
      final user = await _repository.signInWithGoogle();
      if (user == null) {
        // In the browser the page is leaving for Google: stay busy.
        if (!kIsWeb) state = const AuthUnauthenticated();
        return;
      }
      await _handleLoginSuccess(user, preferCloudRestoreBeforeAdoption: true);
    } catch (e) {
      _logAuthFailure('google sign in', e);
      final result = AuthErrorMapper.map(e);
      state = AuthFailure(result.key, reason: result.reason);
    } finally {
      _explicitSignInInProgress = false;
    }
  }

  /// Sign out the currently logged-in user.
  Future<SignOutResult> signOut({bool discardUnsyncableChanges = false}) {
    final inFlight = _signOutInFlight;
    if (inFlight != null) return inFlight;
    final future = _signOutOnce(
      discardUnsyncableChanges: discardUnsyncableChanges,
    );
    _signOutInFlight = future;
    future.whenComplete(() {
      if (identical(_signOutInFlight, future)) _signOutInFlight = null;
    });
    return future;
  }

  Future<SignOutResult> _signOutOnce({
    required bool discardUnsyncableChanges,
  }) async {
    _signOutActive = true;
    ref.read(signOutInProgressProvider.notifier).set(true);
    final priorState = state;
    final accountId =
        _repository.currentUser?.id ??
        (priorState is AuthAuthenticated ? priorState.user.id : null);
    var remoteSignedOut = false;
    var privacyMarkerWritten = false;
    var syncPaused = false;
    _syncAccountGeneration.invalidate();
    try {
      await _logoutSyncBoundary.pauseAndDrain();
      syncPaused = true;
      if (await _localAccountDataCleanup.hasUnsyncedAccountWork(
        ignoreUnsyncable: discardUnsyncableChanges,
      )) {
        if (!discardUnsyncableChanges &&
            await _localAccountDataCleanup.hasOnlyUnsyncableAccountWork()) {
          return SignOutResult.unsyncableChanges;
        }
        return SignOutResult.pendingChanges;
      }

      await ref
          .read(logoutPrivacyGuardProvider.notifier)
          .setPending(true, userId: accountId);
      privacyMarkerWritten = true;
      state = const AuthLoading();
      await _homeWidgetSignOutCleanup.pauseAndDrain();
      await _logoutReminderCleanup.cancelForSignOut();
      await _homeWidgetSignOutCleanup.clear();
      if (await _localAccountDataCleanup.hasUnsyncedAccountWork(
        ignoreUnsyncable: discardUnsyncableChanges,
      )) {
        await _logoutReminderCleanup.resumeForAuthenticatedUser();
        _homeWidgetSignOutCleanup.resume();
        await ref.read(logoutPrivacyGuardProvider.notifier).setPending(false);
        privacyMarkerWritten = false;
        state = priorState;
        return SignOutResult.pendingChanges;
      }

      await _repository.signOut();
      remoteSignedOut = true;
      await _localAccountDataCleanup.clearForSignOut(
        discardUnsyncable: discardUnsyncableChanges,
      );
      await ref.read(logoutPrivacyGuardProvider.notifier).setPending(false);
      _lastAdoptedUserId = null;
      // The friend list and their stats belong to the account that left.
      ref.invalidate(partnerSharingControllerProvider);
      state = const AuthUnauthenticated();
      return SignOutResult.signedOut;
    } catch (e) {
      _logAuthFailure('sign out', e);
      if (!remoteSignedOut && _repository.currentUser != null) {
        try {
          await _logoutReminderCleanup.resumeForAuthenticatedUser();
          _homeWidgetSignOutCleanup.resume();
        } catch (resumeError) {
          _logAuthFailure('restore reminder scheduling', resumeError);
        }
        if (privacyMarkerWritten) {
          try {
            await ref
                .read(logoutPrivacyGuardProvider.notifier)
                .setPending(false);
          } catch (markerError) {
            _logAuthFailure('logout privacy marker rollback', markerError);
          }
        }
        state = priorState is AuthAuthenticated
            ? priorState
            : AuthAuthenticated(_repository.currentUser!);
      } else {
        // A remote sign-out may have succeeded before an exception was raised.
        // Keep the durable privacy gate until local cleanup can be retried.
        state = const AuthFailure('Sign-out cleanup needs to finish.');
      }
      return SignOutResult.failed;
    } finally {
      final currentUser = _repository.currentUser;
      if (!remoteSignedOut && currentUser != null) {
        _syncAccountGeneration.activateUser(currentUser.id);
      }
      if (syncPaused) _logoutSyncBoundary.resume();
      _signOutActive = false;
      ref.read(signOutInProgressProvider.notifier).set(false);
    }
  }

  Future<void> retryPendingSignOutCleanup() async {
    try {
      final pendingUserId = await ref
          .read(logoutPrivacyGuardProvider.notifier)
          .pendingUserId();
      final currentUser = _repository.currentUser;
      if (currentUser == null || currentUser.id != pendingUserId) {
        // Already signed out remotely: changes the server refuses can never
        // be uploaded, so they must not keep the cleanup stuck.
        await _localAccountDataCleanup.clearForSignOut(discardUnsyncable: true);
        if (currentUser == null) state = const AuthUnauthenticated();
      } else {
        await _logoutReminderCleanup.resumeForAuthenticatedUser();
      }
      await ref.read(logoutPrivacyGuardProvider.notifier).setPending(false);
      if (currentUser != null) await _handleLoginSuccess(currentUser);
    } catch (e) {
      _logAuthFailure('retry sign-out cleanup', e);
      state = const AuthFailure('Sign-out cleanup needs to finish.');
    }
  }

  /// Recovers work retained behind the privacy gate after a late local write.
  /// Only the account that started logout may regain access to those rows.
  Future<bool> recoverPendingSignOut({
    required String email,
    required String password,
  }) async {
    final recovered = await _recoverPendingSignOutWith(
      () => _repository.signIn(email: email, password: password),
    );
    return recovered ?? false;
  }

  /// [recoverPendingSignOut] for an account that signs in with Google (it
  /// has no password). Returns null when the user closed Google's picker.
  Future<bool?> recoverPendingSignOutWithGoogle() {
    return _recoverPendingSignOutWith(_repository.signInWithGoogle);
  }

  Future<bool?> _recoverPendingSignOutWith(
    Future<AuthUser?> Function() signIn,
  ) async {
    if (ref.read(logoutPrivacyGuardProvider).asData?.value != true) {
      return false;
    }
    _signOutActive = true;
    state = const AuthLoading();
    try {
      final pendingUserId = await ref
          .read(logoutPrivacyGuardProvider.notifier)
          .pendingUserId();
      if (pendingUserId == null) {
        throw StateError('Missing logout account identity.');
      }
      final user = await signIn();
      if (user == null) {
        state = const AuthUnauthenticated();
        return null;
      }
      if (user.id != pendingUserId) {
        await _repository.signOut();
        state = const AuthFailure('Sign in with the previous account.');
        return false;
      }
      await retryPendingSignOutCleanup();
      return state is AuthAuthenticated;
    } catch (e) {
      _logAuthFailure('recover sign-out work', e);
      state = const AuthFailure('Could not recover this account. Try again.');
      return false;
    } finally {
      _signOutActive = false;
    }
  }

  /// Sends the sign-up confirmation email again. Returns null on success.
  Future<AuthErrorResult?> resendSignUpConfirmation(String email) async {
    try {
      await _repository.resendSignUpConfirmation(email);
      return null;
    } catch (e) {
      _logAuthFailure('resend confirmation', e);
      return AuthErrorMapper.map(e);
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
        _syncAccountGeneration.invalidate();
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
