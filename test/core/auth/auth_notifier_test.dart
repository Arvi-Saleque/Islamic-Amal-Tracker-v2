import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_error_mapper.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_validator.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    hide AuthState, AuthUser;
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/core/auth/data/supabase_auth_repository.dart';
import 'package:islamic_amal_tracker_v2/core/auth/data/local_account_data_cleanup_service.dart';
import 'package:islamic_amal_tracker_v2/core/auth/data/logout_reminder_cleanup.dart';
import 'package:islamic_amal_tracker_v2/core/auth/data/logout_privacy_guard.dart';
import 'package:islamic_amal_tracker_v2/core/auth/data/logout_sync_boundary.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_repository.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_user.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/device_registration_service.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/local_data_adoption_service.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_startup_coordinator.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/sync_account_generation.dart';
import 'package:islamic_amal_tracker_v2/core/restore/application/bootstrap_restore_gate.dart';
import 'package:islamic_amal_tracker_v2/core/widgets/home_widget_sign_out_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late MockAuthRepository authRepo;
  late MockLocalDataAdoptionService adoptionService;
  late MockDeviceRegistrationService registrationService;
  late MockSyncMetadataRepository metadataRepo;
  late MockSyncStartupCoordinator syncStartupCoordinator;
  late MockHomeWidgetSignOutCleanup homeWidgetSignOutCleanup;
  late MockLocalAccountDataCleanup localAccountDataCleanup;
  late MockLogoutReminderCleanup logoutReminderCleanup;
  late MockLogoutSyncBoundary logoutSyncBoundary;
  late List<String> logoutSteps;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    logoutSteps = [];
    authRepo = MockAuthRepository();
    adoptionService = MockLocalDataAdoptionService();
    registrationService = MockDeviceRegistrationService();
    metadataRepo = MockSyncMetadataRepository();
    syncStartupCoordinator = MockSyncStartupCoordinator();
    homeWidgetSignOutCleanup = MockHomeWidgetSignOutCleanup();
    localAccountDataCleanup = MockLocalAccountDataCleanup();
    logoutReminderCleanup = MockLogoutReminderCleanup(logoutSteps);
    logoutSyncBoundary = MockLogoutSyncBoundary(logoutSteps);
    localAccountDataCleanup.steps = logoutSteps;
    authRepo.logoutSteps = logoutSteps;
    homeWidgetSignOutCleanup.steps = logoutSteps;
  });

  ProviderContainer createContainer() {
    return ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo),
        localDataAdoptionServiceProvider.overrideWithValue(adoptionService),
        deviceRegistrationServiceProvider.overrideWithValue(
          registrationService,
        ),
        syncMetadataRepositoryProvider.overrideWithValue(metadataRepo),
        syncStartupCoordinatorProvider.overrideWithValue(
          syncStartupCoordinator,
        ),
        homeWidgetSignOutCleanupProvider.overrideWithValue(
          homeWidgetSignOutCleanup,
        ),
        localAccountDataCleanupProvider.overrideWithValue(
          localAccountDataCleanup,
        ),
        logoutReminderCleanupProvider.overrideWithValue(logoutReminderCleanup),
        logoutSyncBoundaryProvider.overrideWithValue(logoutSyncBoundary),
        logoutPrivacyGuardProvider.overrideWith(MockLogoutPrivacyGuard.new),
      ],
    );
  }

  test('loads current user and generates deviceId on startup', () async {
    final container = createContainer();
    addTearDown(container.dispose);

    expect(container.read(authNotifierProvider), isA<AuthInitial>());
    expect(metadataRepo.ensureDeviceIdCalled, isTrue);

    // After microtask initialization
    await Future<void>.delayed(Duration.zero);
    expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
  });

  test('successful login triggers adoption and device registration', () async {
    syncStartupCoordinator.result = const SyncStartupResult(
      status: SyncStartupStatus.localUnsyncedAnonymousDataExists,
      eligibilityState:
          BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
    );
    final container = createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(authNotifierProvider.notifier);
    // Allow asynchronous _init() (including ensureDeviceId) to complete
    await Future<void>.delayed(Duration.zero);

    await notifier.signIn(email: 'arvi@example.com', password: 'password123');

    // Wait for the stream event and subsequent local data adoption to complete
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
    final authState = container.read(authNotifierProvider) as AuthAuthenticated;
    expect(authState.user.email, equals('arvi@example.com'));

    expect(adoptionService.adoptCalledWith, equals('mock_uid'));
    expect(adoptionService.repairCalledWith, isNull);
    expect(registrationService.registerCalledWith, equals('mock_uid'));
    expect(syncStartupCoordinator.calledWith, equals('mock_uid'));
  });

  test(
    'first login fresh DB triggers bootstrap restore automatically',
    () async {
      syncStartupCoordinator.result = const SyncStartupResult(
        status: SyncStartupStatus.bootstrapRestored,
        eligibilityState: BootstrapRestoreEligibilityState.freshLocalDatabase,
      );
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      await notifier.signIn(email: 'arvi@example.com', password: 'password123');
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final authState = container.read(authNotifierProvider);
      expect(authState, isA<AuthAuthenticated>());
      expect(syncStartupCoordinator.calledWith, equals('mock_uid'));
      expect(syncStartupCoordinator.calls, 1);
      expect(
        (authState as AuthAuthenticated).restoreStatus,
        AuthRestoreStatus.bootstrapRestored,
      );
    },
  );

  test(
    'sign in auth stream uses bootstrap preference before adoption',
    () async {
      authRepo.yieldAfterSignInEmit = true;
      syncStartupCoordinator.result = const SyncStartupResult(
        status: SyncStartupStatus.bootstrapRestored,
        eligibilityState: BootstrapRestoreEligibilityState.freshLocalDatabase,
      );
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      await notifier.signIn(email: 'arvi@example.com', password: 'password123');
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final authState = container.read(authNotifierProvider);
      expect(authState, isA<AuthAuthenticated>());
      expect(syncStartupCoordinator.calledWith, equals('mock_uid'));
      expect(syncStartupCoordinator.calls, 1);
      expect(adoptionService.adoptCalledWith, isNull);
      expect(
        (authState as AuthAuthenticated).restoreStatus,
        AuthRestoreStatus.bootstrapRestored,
      );
    },
  );

  test(
    'sign in exposes non-blocking restore state while bootstrap runs',
    () async {
      syncStartupCoordinator.completer = Completer<SyncStartupResult>();
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      final signInFuture = notifier.signIn(
        email: 'arvi@example.com',
        password: 'password123',
      );
      await Future<void>.delayed(Duration.zero);
      final restoringState =
          container.read(authNotifierProvider) as AuthAuthenticated;
      expect(restoringState.restoreStatus, AuthRestoreStatus.restoring);

      syncStartupCoordinator.completer!.complete(
        const SyncStartupResult(
          status: SyncStartupStatus.bootstrapRestored,
          eligibilityState: BootstrapRestoreEligibilityState.freshLocalDatabase,
        ),
      );
      await signInFuture;
      await Future<void>.delayed(Duration.zero);

      final restoredState =
          container.read(authNotifierProvider) as AuthAuthenticated;
      expect(restoredState.restoreStatus, AuthRestoreStatus.bootstrapRestored);
    },
  );

  test(
    'failed bootstrap restore remains authenticated and allows retry',
    () async {
      syncStartupCoordinator.result = const SyncStartupResult(
        status: SyncStartupStatus.bootstrapRestoreFailed,
        eligibilityState: BootstrapRestoreEligibilityState.freshLocalDatabase,
        errorMessage: 'network timeout',
      );
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      await notifier.signIn(email: 'arvi@example.com', password: 'password123');
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final failedState =
          container.read(authNotifierProvider) as AuthAuthenticated;
      expect(failedState.restoreStatus, AuthRestoreStatus.failed);
      expect(failedState.restoreMessage, 'network timeout');

      syncStartupCoordinator.result = const SyncStartupResult(
        status: SyncStartupStatus.bootstrapRestored,
        eligibilityState: BootstrapRestoreEligibilityState.freshLocalDatabase,
      );
      await notifier.retryBootstrapRestore();

      final retriedState =
          container.read(authNotifierProvider) as AuthAuthenticated;
      expect(syncStartupCoordinator.calls, 2);
      expect(retriedState.restoreStatus, AuthRestoreStatus.bootstrapRestored);
    },
  );

  test('failed normal sync is exposed as authenticated sync failure', () async {
    syncStartupCoordinator.result = const SyncStartupResult(
      status: SyncStartupStatus.normalSyncFailed,
      eligibilityState:
          BootstrapRestoreEligibilityState.sameUserNeedsNormalPull,
      errorMessage: 'Push: cloud unavailable',
    );
    final container = createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(authNotifierProvider.notifier);
    await Future<void>.delayed(Duration.zero);

    await notifier.signIn(email: 'arvi@example.com', password: 'password123');
    await Future<void>.delayed(const Duration(milliseconds: 10));

    final authState = container.read(authNotifierProvider);
    expect(authState, isA<AuthAuthenticated>());
    expect(
      (authState as AuthAuthenticated).restoreStatus,
      AuthRestoreStatus.syncFailed,
    );
    expect(authState.restoreMessage, contains('cloud unavailable'));
  });

  test('mismatch account blocks login and signs out user', () async {
    syncStartupCoordinator.result = const SyncStartupResult(
      status: SyncStartupStatus.localUnsyncedAnonymousDataExists,
      eligibilityState:
          BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
    );
    final container = createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(authNotifierProvider.notifier);
    // Allow asynchronous _init() to complete
    await Future<void>.delayed(Duration.zero);
    adoptionService.shouldReturnMismatch = true;

    await notifier.signIn(
      email: 'mismatch@example.com',
      password: 'password123',
    );

    // Wait for the stream event and mismatch handling to complete
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(container.read(authNotifierProvider), isA<AuthAccountMismatch>());
    expect(authRepo.signOutCalled, isTrue);
    expect(metadataRepo.currentUserIdSetToNull, isTrue);
    expect(adoptionService.repairCalledWith, isNull);
  });

  test('sign in failure transitions to AuthFailure state', () async {
    final container = createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(authNotifierProvider.notifier);
    await Future<void>.delayed(Duration.zero);

    await notifier.signIn(
      email: 'error@example.com',
      password: 'wrongpassword',
    );

    expect(container.read(authNotifierProvider), isA<AuthFailure>());
    final authState = container.read(authNotifierProvider) as AuthFailure;
    expect(authState.message, equals('authErrorInvalidCredentials'));
  });

  test('sign up with email confirmation waits for verification', () async {
    final container = createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(authNotifierProvider.notifier);
    await Future<void>.delayed(Duration.zero);

    await notifier.signUp(
      email: 'new@example.com',
      password: 'SecurePass99!',
      displayName: 'New User',
    );

    expect(
      container.read(authNotifierProvider),
      isA<AuthEmailConfirmationRequired>(),
    );
    final authState =
        container.read(authNotifierProvider) as AuthEmailConfirmationRequired;
    expect(authState.email, equals('new@example.com'));
    expect(adoptionService.adoptCalledWith, isNull);
    expect(registrationService.registerCalledWith, isNull);
  });

  test('resend confirmation sends the email again', () async {
    final container = createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(authNotifierProvider.notifier);
    await Future<void>.delayed(Duration.zero);

    final result = await notifier.resendSignUpConfirmation('new@example.com');

    expect(result, isNull);
    expect(authRepo.resentConfirmations, ['new@example.com']);
  });

  test(
    'resend confirmation inside the wait reports too many requests',
    () async {
      authRepo.shouldThrowOnResend = true;
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      final result = await notifier.resendSignUpConfirmation('new@example.com');

      expect(result?.reason, AuthFailureReason.tooManyRequests);
      expect(result?.key, 'authErrorTooManyRequests');
      expect(authRepo.resentConfirmations, isEmpty);
    },
  );

  test('sign up with session adopts local data and authenticates', () async {
    final container = createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(authNotifierProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    authRepo.signUpHasSession = true;

    await notifier.signUp(
      email: 'instant@example.com',
      password: 'SecurePass99!',
    );

    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
    expect(adoptionService.adoptCalledWith, equals('mock_uid'));
    expect(registrationService.registerCalledWith, equals('mock_uid'));
  });

  test('sign up weak password maps to weak password failure', () async {
    final container = createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(authNotifierProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    authRepo.shouldThrowWeakPassword = true;

    await notifier.signUp(email: 'weak@example.com', password: 'Password123');

    expect(container.read(authNotifierProvider), isA<AuthFailure>());
    final authState = container.read(authNotifierProvider) as AuthFailure;
    expect(authState.message, equals('authErrorWeakPassword'));
    expect(authState.reason, equals(AuthFailureReason.weakPassword));
  });

  test(
    'signOut clears local account data and preserves device registration',
    () async {
      final container = createContainer();
      addTearDown(container.dispose);

      await Future<void>.delayed(Duration.zero);
      authRepo.emit(const AuthUser(id: 'mock_uid', email: 'arvi@example.com'));
      await Future<void>.delayed(Duration.zero);
      final generation = container.read(syncAccountGenerationProvider);
      final signedInSnapshot = generation.capture('mock_uid');

      await container.read(authNotifierProvider.notifier).signOut();

      expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
      expect(authRepo.signOutCalled, isTrue);
      expect(localAccountDataCleanup.clearCalled, isTrue);
      expect(homeWidgetSignOutCleanup.clearCalled, isTrue);
      expect(generation.isCurrent(signedInSnapshot), isFalse);
      expect(
        logoutSteps,
        containsAllInOrder([
          'pause sync',
          'inspect work',
          'cancel reminders',
          'clear widgets',
          'remote signout',
          'clear local data',
        ]),
      );
    },
  );

  test(
    'pending work blocks normal logout before private data is touched',
    () async {
      localAccountDataCleanup.hasUnsyncedWork = true;
      final container = createContainer();
      addTearDown(container.dispose);
      container.read(authNotifierProvider);
      await Future<void>.delayed(Duration.zero);
      authRepo.emit(const AuthUser(id: 'mock_uid', email: 'a@example.com'));
      await Future<void>.delayed(Duration.zero);
      final generation = container.read(syncAccountGenerationProvider);
      final beforeAttempt = generation.capture('mock_uid');

      final result = await container
          .read(authNotifierProvider.notifier)
          .signOut();

      expect(result, SignOutResult.pendingChanges);
      expect(authRepo.signOutCalled, isFalse);
      expect(localAccountDataCleanup.clearCalled, isFalse);
      expect(logoutReminderCleanup.cancelCalled, isFalse);
      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
      expect(generation.isCurrent(beforeAttempt), isFalse);
      expect(generation.isCurrent(generation.capture('mock_uid')), isTrue);
    },
  );

  test(
    'only server-refused changes: logout asks first, then drops them when confirmed',
    () async {
      localAccountDataCleanup.hasUnsyncedWork = true;
      localAccountDataCleanup.onlyUnsyncableWork = true;
      final container = createContainer();
      addTearDown(container.dispose);
      container.read(authNotifierProvider);
      await Future<void>.delayed(Duration.zero);
      authRepo.emit(const AuthUser(id: 'mock_uid', email: 'a@example.com'));
      await Future<void>.delayed(Duration.zero);

      final first = await container
          .read(authNotifierProvider.notifier)
          .signOut();
      expect(first, SignOutResult.unsyncableChanges);
      expect(authRepo.signOutCalled, isFalse);
      expect(localAccountDataCleanup.clearCalled, isFalse);

      final second = await container
          .read(authNotifierProvider.notifier)
          .signOut(discardUnsyncableChanges: true);
      expect(second, SignOutResult.signedOut);
      expect(authRepo.signOutCalled, isTrue);
      expect(localAccountDataCleanup.clearCalled, isTrue);
      expect(localAccountDataCleanup.lastDiscardUnsyncable, isTrue);
    },
  );

  test(
    'discarding refused changes still blocks on ordinary pending work',
    () async {
      localAccountDataCleanup.hasUnsyncedWork = true;
      final container = createContainer();
      addTearDown(container.dispose);
      container.read(authNotifierProvider);
      await Future<void>.delayed(Duration.zero);
      authRepo.emit(const AuthUser(id: 'mock_uid', email: 'a@example.com'));
      await Future<void>.delayed(Duration.zero);

      final result = await container
          .read(authNotifierProvider.notifier)
          .signOut(discardUnsyncableChanges: true);

      expect(result, SignOutResult.pendingChanges);
      expect(authRepo.signOutCalled, isFalse);
      expect(localAccountDataCleanup.clearCalled, isFalse);
    },
  );

  test(
    'reminder cancellation failure leaves session and local rows intact',
    () async {
      logoutReminderCleanup.shouldThrow = true;
      final container = createContainer();
      addTearDown(container.dispose);
      container.read(authNotifierProvider);
      await Future<void>.delayed(Duration.zero);
      authRepo.emit(const AuthUser(id: 'mock_uid', email: 'a@example.com'));
      await Future<void>.delayed(Duration.zero);

      final result = await container
          .read(authNotifierProvider.notifier)
          .signOut();

      expect(result, SignOutResult.failed);
      expect(authRepo.signOutCalled, isFalse);
      expect(localAccountDataCleanup.clearCalled, isFalse);
      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
    },
  );

  test('sign-out in progress is true only while a sign-out runs', () async {
    authRepo.signOutGate = Completer<void>();
    final container = createContainer();
    addTearDown(container.dispose);
    container.read(authNotifierProvider);
    await Future<void>.delayed(Duration.zero);
    authRepo.emit(const AuthUser(id: 'mock_uid', email: 'a@example.com'));
    await Future<void>.delayed(Duration.zero);

    expect(container.read(signOutInProgressProvider), isFalse);
    final signingOut = container.read(authNotifierProvider.notifier).signOut();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(container.read(signOutInProgressProvider), isTrue);

    authRepo.signOutGate!.complete();
    expect(await signingOut, SignOutResult.signedOut);
    expect(container.read(signOutInProgressProvider), isFalse);
  });

  test('two rapid logout requests share one remote sign-out', () async {
    authRepo.signOutGate = Completer<void>();
    final container = createContainer();
    addTearDown(container.dispose);
    container.read(authNotifierProvider);
    await Future<void>.delayed(Duration.zero);
    authRepo.emit(const AuthUser(id: 'mock_uid', email: 'a@example.com'));
    await Future<void>.delayed(Duration.zero);

    final notifier = container.read(authNotifierProvider.notifier);
    final first = notifier.signOut();
    final second = notifier.signOut();
    authRepo.signOutGate!.complete();
    expect(await first, SignOutResult.signedOut);
    expect(await second, SignOutResult.signedOut);
    expect(authRepo.signOutCalls, 1);
    expect(localAccountDataCleanup.clearCalls, 1);
  });

  test(
    'failed local cleanup keeps privacy gate until retry succeeds',
    () async {
      localAccountDataCleanup.shouldThrow = true;
      final container = createContainer();
      addTearDown(container.dispose);
      container.read(authNotifierProvider);
      await Future<void>.delayed(Duration.zero);
      authRepo.emit(const AuthUser(id: 'mock_uid', email: 'a@example.com'));
      await Future<void>.delayed(Duration.zero);

      final notifier = container.read(authNotifierProvider.notifier);
      expect(await notifier.signOut(), SignOutResult.failed);
      expect(authRepo.currentUser, isNull);
      expect(container.read(authNotifierProvider), isNot(isA<AuthLoading>()));
      expect(container.read(logoutPrivacyGuardProvider).asData?.value, isTrue);

      localAccountDataCleanup.shouldThrow = false;
      await notifier.retryPendingSignOutCleanup();
      expect(localAccountDataCleanup.clearCalls, 2);
      expect(container.read(logoutPrivacyGuardProvider).asData?.value, isFalse);
      expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
    },
  );

  test('a different signed-in user cannot bypass pending A cleanup', () async {
    localAccountDataCleanup.shouldThrow = true;
    final container = createContainer();
    addTearDown(container.dispose);
    container.read(authNotifierProvider);
    await Future<void>.delayed(Duration.zero);
    authRepo.emit(const AuthUser(id: 'user-a', email: 'a@example.com'));
    await Future<void>.delayed(Duration.zero);

    final notifier = container.read(authNotifierProvider.notifier);
    expect(await notifier.signOut(), SignOutResult.failed);
    expect(container.read(logoutPrivacyGuardProvider).asData?.value, isTrue);

    authRepo.emit(const AuthUser(id: 'user-b', email: 'b@example.com'));
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(authNotifierProvider),
      isNot(isA<AuthAuthenticated>()),
    );
    await notifier.retryPendingSignOutCleanup();
    expect(container.read(logoutPrivacyGuardProvider).asData?.value, isTrue);
    expect(adoptionService.adoptCalledWith, isNot('user-b'));

    localAccountDataCleanup.shouldThrow = false;
    await notifier.retryPendingSignOutCleanup();
    expect(container.read(logoutPrivacyGuardProvider).asData?.value, isFalse);
    expect(adoptionService.adoptCalledWith, 'user-b');
  });

  test('late work can be recovered only by the original account', () async {
    localAccountDataCleanup.shouldThrow = true;
    final container = createContainer();
    addTearDown(container.dispose);
    container.read(authNotifierProvider);
    await Future<void>.delayed(Duration.zero);
    authRepo.emit(const AuthUser(id: 'mock_uid', email: 'a@example.com'));
    await Future<void>.delayed(Duration.zero);

    final notifier = container.read(authNotifierProvider.notifier);
    expect(await notifier.signOut(), SignOutResult.failed);
    expect(container.read(logoutPrivacyGuardProvider).asData?.value, isTrue);

    authRepo.signInUserId = 'user-b';
    expect(
      await notifier.recoverPendingSignOut(
        email: 'b@example.com',
        password: 'password',
      ),
      isFalse,
    );
    expect(container.read(logoutPrivacyGuardProvider).asData?.value, isTrue);

    authRepo.signInUserId = 'mock_uid';
    expect(
      await notifier.recoverPendingSignOut(
        email: 'a@example.com',
        password: 'password',
      ),
      isTrue,
    );
    expect(container.read(logoutPrivacyGuardProvider).asData?.value, isFalse);
    expect(localAccountDataCleanup.clearCalls, 1);
    expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
  });

  test('widget cleanup failure aborts before remote sign-out', () async {
    homeWidgetSignOutCleanup.shouldThrow = true;
    final container = createContainer();
    addTearDown(container.dispose);
    container.read(authNotifierProvider);
    await Future<void>.delayed(Duration.zero);
    authRepo.emit(const AuthUser(id: 'mock_uid', email: 'a@example.com'));
    await Future<void>.delayed(Duration.zero);

    expect(
      await container.read(authNotifierProvider.notifier).signOut(),
      SignOutResult.failed,
    );
    expect(authRepo.signOutCalled, isFalse);
    expect(localAccountDataCleanup.clearCalled, isFalse);
    expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
    expect(container.read(logoutPrivacyGuardProvider).asData?.value, isFalse);
  });

  test(
    'failed Supabase sign-out settles in authenticated state for retry',
    () async {
      final container = createContainer();
      addTearDown(container.dispose);

      await Future<void>.delayed(Duration.zero);
      authRepo.emit(const AuthUser(id: 'mock_uid', email: 'arvi@example.com'));
      await Future<void>.delayed(Duration.zero);
      authRepo.shouldThrowOnSignOut = true;

      await container.read(authNotifierProvider.notifier).signOut();

      expect(authRepo.signOutCalled, isTrue);
      expect(localAccountDataCleanup.clearCalled, isFalse);
      expect(homeWidgetSignOutCleanup.clearCalled, isTrue);
      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
      expect(authRepo.currentUser?.id, 'mock_uid');
    },
  );

  test(
    'refreshSession transitions to AuthAuthenticated and triggers adoption when valid session exists',
    () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      authRepo.refreshUser = const AuthUser(
        id: 'refreshed_uid',
        email: 'refreshed@example.com',
      );

      await notifier.refreshSession();

      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
      final authState =
          container.read(authNotifierProvider) as AuthAuthenticated;
      expect(authState.user.email, equals('refreshed@example.com'));
      expect(adoptionService.adoptCalledWith, equals('refreshed_uid'));
    },
  );

  test(
    'refreshSession transitions to AuthUnauthenticated and clears current user when session is null/invalid',
    () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      authRepo.refreshUser = null;

      await notifier.refreshSession();

      expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
      expect(metadataRepo.currentUserIdSetToNull, isTrue);
    },
  );

  test('signIn same account -> alreadyAttached -> authenticated', () async {
    syncStartupCoordinator.result = const SyncStartupResult(
      status: SyncStartupStatus.localUnsyncedAnonymousDataExists,
      eligibilityState:
          BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
    );
    final container = createContainer();
    addTearDown(container.dispose);

    final notifier = container.read(authNotifierProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    adoptionService.shouldReturnAlreadyAttached = true;

    await notifier.signIn(email: 'arvi@example.com', password: 'password123');

    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
    final authState = container.read(authNotifierProvider) as AuthAuthenticated;
    expect(authState.user.email, equals('arvi@example.com'));
    expect(adoptionService.adoptCalledWith, equals('mock_uid'));
    expect(adoptionService.repairCalledWith, equals('mock_uid'));
  });

  test(
    'startup existing session validates account attachment (success)',
    () async {
      // Seed existing session user
      authRepo.mockUser = const AuthUser(
        id: 'startup_uid',
        email: 'startup@example.com',
      );

      final container = createContainer();
      addTearDown(container.dispose);

      final sub = container.listen(authNotifierProvider, (_, _) {});
      addTearDown(sub.close);

      // Initial state is AuthInitial, ensureDeviceId is called
      expect(container.read(authNotifierProvider), isA<AuthInitial>());

      // Allow asynchronous _init() to complete
      await Future<void>.delayed(Duration.zero);

      // Should run adoption and transition to AuthAuthenticated
      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
      final authState =
          container.read(authNotifierProvider) as AuthAuthenticated;
      expect(authState.user.id, equals('startup_uid'));
      expect(adoptionService.adoptCalledWith, equals('startup_uid'));
      expect(registrationService.registerCalledWith, equals('startup_uid'));
      expect(syncStartupCoordinator.calledWith, equals('startup_uid'));
    },
  );

  test(
    'startup existing session validates account attachment (mismatch blocks)',
    () async {
      authRepo.mockUser = const AuthUser(
        id: 'startup_uid',
        email: 'startup@example.com',
      );
      adoptionService.shouldReturnMismatch = true;

      final container = createContainer();
      addTearDown(container.dispose);

      final sub = container.listen(authNotifierProvider, (_, _) {});
      addTearDown(sub.close);

      expect(container.read(authNotifierProvider), isA<AuthInitial>());

      await Future<void>.delayed(Duration.zero);

      // Should block, sign out from Supabase, and transition to AuthAccountMismatch
      expect(container.read(authNotifierProvider), isA<AuthAccountMismatch>());
      expect(authRepo.signOutCalled, isTrue);
      expect(metadataRepo.currentUserIdSetToNull, isTrue);
      expect(
        registrationService.registerCalledWith,
        isNull,
      ); // device is NOT registered!
    },
  );

  test(
    'device registration failure does not change authenticated state',
    () async {
      syncStartupCoordinator.result = const SyncStartupResult(
        status: SyncStartupStatus.localUnsyncedAnonymousDataExists,
        eligibilityState:
            BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
      );
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await Future<void>.delayed(Duration.zero);
      registrationService.shouldThrow = true;

      await notifier.signIn(email: 'arvi@example.com', password: 'password123');

      await Future<void>.delayed(const Duration(milliseconds: 10));

      // Should remain successfully AuthAuthenticated even if registration threw
      expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
      final authState =
          container.read(authNotifierProvider) as AuthAuthenticated;
      expect(authState.user.email, equals('arvi@example.com'));
      expect(adoptionService.adoptCalledWith, equals('mock_uid'));
      expect(registrationService.registerCalledWith, equals('mock_uid'));
    },
  );

  test('Google sign in adopts guest data like email sign in', () async {
    syncStartupCoordinator.result = const SyncStartupResult(
      status: SyncStartupStatus.localUnsyncedAnonymousDataExists,
      eligibilityState:
          BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
    );
    final container = createContainer();
    addTearDown(container.dispose);
    final notifier = container.read(authNotifierProvider.notifier);
    await Future<void>.delayed(Duration.zero);

    await notifier.signInWithGoogle();
    await Future<void>.delayed(const Duration(milliseconds: 10));

    final state = container.read(authNotifierProvider);
    expect(state, isA<AuthAuthenticated>());
    expect((state as AuthAuthenticated).user.email, 'google@example.com');
    expect(adoptionService.adoptCalledWith, 'mock_uid');
    expect(registrationService.registerCalledWith, 'mock_uid');
    expect(syncStartupCoordinator.calledWith, 'mock_uid');
  });

  test('closing the Google picker is not an error', () async {
    authRepo.googleCanceled = true;
    final container = createContainer();
    addTearDown(container.dispose);
    final notifier = container.read(authNotifierProvider.notifier);
    await Future<void>.delayed(Duration.zero);

    await notifier.signInWithGoogle();

    expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
    expect(adoptionService.adoptCalledWith, isNull);
  });

  test('Google setup error shows the use-email message', () async {
    authRepo.googleError = const GoogleSignInException(
      code: GoogleSignInExceptionCode.clientConfigurationError,
      description: 'developer console is not set up correctly',
    );
    final container = createContainer();
    addTearDown(container.dispose);
    final notifier = container.read(authNotifierProvider.notifier);
    await Future<void>.delayed(Duration.zero);

    await notifier.signInWithGoogle();

    final state = container.read(authNotifierProvider);
    expect(state, isA<AuthFailure>());
    expect((state as AuthFailure).message, 'authErrorGoogleUnavailable');
    expect(state.message, isNot(contains('developer console')));
  });

  test('Google account mismatch goes to the mismatch screen', () async {
    syncStartupCoordinator.result = const SyncStartupResult(
      status: SyncStartupStatus.localUnsyncedAnonymousDataExists,
      eligibilityState:
          BootstrapRestoreEligibilityState.localUnsyncedAnonymousDataExists,
    );
    final container = createContainer();
    addTearDown(container.dispose);
    final notifier = container.read(authNotifierProvider.notifier);
    await Future<void>.delayed(Duration.zero);
    adoptionService.shouldReturnMismatch = true;

    await notifier.signInWithGoogle();
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(container.read(authNotifierProvider), isA<AuthAccountMismatch>());
    expect(authRepo.signOutCalled, isTrue);
  });

  test('late work can be recovered with Google by the original account',
      () async {
    localAccountDataCleanup.shouldThrow = true;
    final container = createContainer();
    addTearDown(container.dispose);
    container.read(authNotifierProvider);
    await Future<void>.delayed(Duration.zero);
    authRepo.emit(const AuthUser(id: 'mock_uid', email: 'google@example.com'));
    await Future<void>.delayed(Duration.zero);

    final notifier = container.read(authNotifierProvider.notifier);
    expect(await notifier.signOut(), SignOutResult.failed);
    expect(container.read(logoutPrivacyGuardProvider).asData?.value, isTrue);

    authRepo.googleCanceled = true;
    expect(await notifier.recoverPendingSignOutWithGoogle(), isNull);
    expect(container.read(logoutPrivacyGuardProvider).asData?.value, isTrue);

    authRepo.googleCanceled = false;
    authRepo.signInUserId = 'user-b';
    expect(await notifier.recoverPendingSignOutWithGoogle(), isFalse);
    expect(container.read(logoutPrivacyGuardProvider).asData?.value, isTrue);

    authRepo.signInUserId = 'mock_uid';
    expect(await notifier.recoverPendingSignOutWithGoogle(), isTrue);
    expect(container.read(logoutPrivacyGuardProvider).asData?.value, isFalse);
    expect(container.read(authNotifierProvider), isA<AuthAuthenticated>());
  });

  group('AuthErrorMapper & Safety Error Handling', () {
    test('Google picker errors map to Google message keys', () {
      expect(
        AuthErrorMapper.map(
          const GoogleSignInException(
            code: GoogleSignInExceptionCode.providerConfigurationError,
          ),
        ).key,
        'authErrorGoogleUnavailable',
      );
      expect(
        AuthErrorMapper.map(
          const GoogleSignInException(
            code: GoogleSignInExceptionCode.unknownError,
          ),
        ).key,
        'authErrorGoogleFailed',
      );
    });

    test('Google provider turned off in Supabase maps to unavailable', () {
      final result = AuthErrorMapper.map(
        AuthApiException(
          'Provider (issuer "https://accounts.google.com") is not enabled',
          statusCode: '400',
          code: 'provider_disabled',
        ),
      );
      expect(result.key, 'authErrorGoogleUnavailable');
      expect(result.reason, AuthFailureReason.cloudUnavailable);
    });

    test(
      'over_email_send_rate_limit maps to safe message key and tooManyRequests reason',
      () {
        final exception = AuthApiException(
          'rate limit exceeded',
          statusCode: '429',
          code: 'over_email_send_rate_limit',
        );
        final result = AuthErrorMapper.map(exception);
        expect(result.key, equals('authErrorTooManyRequests'));
        expect(result.reason, equals(AuthFailureReason.tooManyRequests));
      },
    );

    test(
      'invalid_credentials maps to safe message key and invalidCredentials reason',
      () {
        final exception = AuthApiException(
          'Invalid login credentials',
          statusCode: '400',
          code: 'invalid_credentials',
        );
        final result = AuthErrorMapper.map(exception);
        expect(result.key, equals('authErrorInvalidCredentials'));
        expect(result.reason, equals(AuthFailureReason.invalidCredentials));
      },
    );

    test(
      'email_not_confirmed maps to safe message key and emailNotConfirmed reason',
      () {
        final exception = AuthApiException(
          'Email not confirmed',
          statusCode: '400',
          code: 'email_not_confirmed',
        );
        final result = AuthErrorMapper.map(exception);
        expect(result.key, equals('authErrorEmailNotConfirmed'));
        expect(result.reason, equals(AuthFailureReason.emailNotConfirmed));
      },
    );

    test('otp_expired maps to safe message key and timeout reason', () {
      final exception = AuthApiException(
        'OTP expired',
        statusCode: '400',
        code: 'otp_expired',
      );
      final result = AuthErrorMapper.map(exception);
      expect(result.key, equals('authErrorOtpExpired'));
      expect(result.reason, equals(AuthFailureReason.timeout));
    });

    test(
      'email already registered maps to safe message key and emailAlreadyRegistered reason',
      () {
        final exception = AuthApiException(
          'Email already exists',
          statusCode: '400',
          code: 'user_already_exists',
        );
        final result = AuthErrorMapper.map(exception);
        expect(result.key, equals('authErrorUserAlreadyExists'));
        expect(result.reason, equals(AuthFailureReason.emailAlreadyRegistered));
      },
    );

    test(
      'missing Supabase config maps to safe message key and cloudUnavailable reason',
      () {
        final exception = StateError(
          'Supabase is not initialized. Please provide a URL.',
        );
        final result = AuthErrorMapper.map(exception);
        expect(result.key, equals('authErrorMissingConfig'));
        expect(result.reason, equals(AuthFailureReason.cloudUnavailable));
      },
    );

    test(
      'malformed hhttps URL maps to safe message key and cloudUnavailable reason',
      () {
        final exception = ArgumentError('Unsupported scheme "hhttps".');
        final result = AuthErrorMapper.map(exception);
        expect(result.key, equals('authErrorInvalidConfig'));
        expect(result.reason, equals(AuthFailureReason.cloudUnavailable));
      },
    );

    test(
      'local metadata duplicate/Bad state maps to safe message key and unknown reason',
      () {
        final exception = StateError('Bad state: Too many elements.');
        final result = AuthErrorMapper.map(exception);
        expect(result.key, equals('authErrorLocalSetupFailure'));
        expect(result.reason, equals(AuthFailureReason.unknown));
      },
    );

    test('socket/no internet maps to networkUnavailable', () {
      final exception = Exception(
        'SocketException: Connection failed (OS Error: Network is unreachable, errno = 101)',
      );
      final result = AuthErrorMapper.map(exception);
      expect(result.key, equals('authErrorNetworkFailure'));
      expect(result.reason, equals(AuthFailureReason.networkUnavailable));
    });

    test('timeoutException maps to timeout', () {
      final exception = TimeoutException('Timed out waiting for connection');
      final result = AuthErrorMapper.map(exception);
      expect(result.key, equals('authErrorTimeout'));
      expect(result.reason, equals(AuthFailureReason.timeout));
    });

    test(
      'generic AuthApiException does not map to no internet/networkUnavailable incorrectly',
      () {
        final exception = AuthApiException(
          'Internal Server Error',
          statusCode: '500',
        );
        final result = AuthErrorMapper.map(exception);
        expect(result.key, isNot(equals('authErrorNetworkFailure')));
        expect(
          result.reason,
          isNot(equals(AuthFailureReason.networkUnavailable)),
        );
      },
    );

    test('raw AuthApiException text is not present in AuthFailure', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      authRepo.shouldThrowAuthException = true;

      await notifier.signIn(email: 'rate@example.com', password: 'password');

      expect(container.read(authNotifierProvider), isA<AuthFailure>());
      final authState = container.read(authNotifierProvider) as AuthFailure;
      expect(authState.message, equals('authErrorTooManyRequests'));

      // Ensure no raw exception strings or secrets are leaked
      expect(authState.message, isNot(contains('AuthApiException')));
      expect(authState.message, isNot(contains('over_email_send_rate_limit')));
    });

    test('raw Bad state text is not present in AuthFailure', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      authRepo.shouldThrowBadState = true;

      await notifier.signIn(email: 'bad@example.com', password: 'password');

      expect(container.read(authNotifierProvider), isA<AuthFailure>());
      final authState = container.read(authNotifierProvider) as AuthFailure;
      expect(authState.message, equals('authErrorLocalSetupFailure'));

      // Ensure no raw Bad state or elements text is leaked
      expect(authState.message, isNot(contains('Bad state')));
      expect(authState.message, isNot(contains('Too many elements')));
    });

    test('no access_token or refresh_token is displayed or logged', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      // Trigger a failure containing token in message
      authRepo.errorTokenString =
          'access_token=secret_123&refresh_token=secret_abc';

      await notifier.signIn(email: 'token@example.com', password: 'password');

      expect(container.read(authNotifierProvider), isA<AuthFailure>());
      final authState = container.read(authNotifierProvider) as AuthFailure;
      expect(authState.message, isNot(contains('access_token')));
      expect(authState.message, isNot(contains('refresh_token')));
      expect(authState.message, isNot(contains('secret_')));
    });

    group('AuthValidator Unit Tests', () {
      test('invalid email validation formats', () {
        expect(AuthValidator.validateEmail(''), equals('validationEmailEmpty'));
        expect(
          AuthValidator.validateEmail('  '),
          equals('validationEmailEmpty'),
        );
        expect(
          AuthValidator.validateEmail(null),
          equals('validationEmailEmpty'),
        );

        expect(
          AuthValidator.validateEmail('arvi'),
          equals('validationEmailInvalid'),
        );
        expect(
          AuthValidator.validateEmail('arvi@'),
          equals('validationEmailInvalid'),
        );
        expect(
          AuthValidator.validateEmail('arvi@domain'),
          equals('validationEmailInvalid'),
        );
        expect(
          AuthValidator.validateEmail('arvi.domain.com'),
          equals('validationEmailInvalid'),
        );

        expect(AuthValidator.validateEmail('arvi@domain.com'), isNull);
        expect(
          AuthValidator.validateEmail('arvi.salek@sub.domain.org'),
          isNull,
        );
      });

      test('weak password missing length', () {
        expect(
          AuthValidator.validateSignUpPassword('Ab1!'),
          equals('validationPasswordLength'),
        );
        // 11 characters is still too short.
        expect(
          AuthValidator.validateSignUpPassword('Password123'),
          equals('validationPasswordLength'),
        );
      });

      test('weak password missing digit', () {
        expect(
          AuthValidator.validateSignUpPassword('NoDigitsAtAll!'),
          equals('validationPasswordDigit'),
        );
        expect(
          AuthValidator.validateSignUpPassword('PasswordOnly'),
          equals('validationPasswordDigit'),
        );
      });

      test('weak password missing uppercase', () {
        expect(
          AuthValidator.validateSignUpPassword('password1234'),
          equals('validationPasswordUppercase'),
        );
      });

      test('lowercase and symbols are not required', () {
        expect(AuthValidator.validateSignUpPassword('PASSWORD1234'), isNull);
        expect(AuthValidator.validateSignUpPassword('Password1234'), isNull);
      });

      test('valid passwords satisfy all constraints', () {
        expect(AuthValidator.validateSignUpPassword('Password123!'), isNull);
        expect(AuthValidator.validateSignUpPassword('SecurePass99!'), isNull);
      });

      test('display name validator constraints', () {
        expect(AuthValidator.validateName(''), equals('validationNameEmpty'));
        expect(AuthValidator.validateName(null), equals('validationNameEmpty'));
        expect(AuthValidator.validateName('Arvi Salek'), isNull);
      });
    });
  });
}

class MockHomeWidgetSignOutCleanup implements HomeWidgetSignOutCleanup {
  bool clearCalled = false;
  bool shouldThrow = false;
  List<String>? steps;

  @override
  Future<void> pauseAndDrain() async {
    steps?.add('pause widgets');
  }

  @override
  void resume() {
    steps?.add('resume widgets');
  }

  @override
  Future<void> clear() async {
    steps?.add('clear widgets');
    clearCalled = true;
    if (shouldThrow) throw StateError('widget host unavailable');
  }
}

class MockAuthRepository implements AuthRepository {
  AuthUser? mockUser;
  String? signInUserId;
  final _controller = StreamController<AuthUser?>.broadcast();
  bool signOutCalled = false;
  int signOutCalls = 0;
  Completer<void>? signOutGate;
  List<String>? logoutSteps;
  bool shouldThrowOnSignOut = false;
  bool shouldThrowAuthException = false;
  bool shouldThrowBadState = false;
  bool shouldThrowWeakPassword = false;
  bool signUpHasSession = false;
  bool yieldAfterSignInEmit = false;
  String? errorTokenString;
  bool googleCanceled = false;
  Object? googleError;
  int googleSignInCalls = 0;

  @override
  Future<AuthUser?> signInWithGoogle() async {
    googleSignInCalls += 1;
    final error = googleError;
    if (error != null) throw error;
    if (googleCanceled) return null;
    final user = AuthUser(
      id: signInUserId ?? 'mock_uid',
      email: 'google@example.com',
      displayName: 'Google User',
    );
    emit(user);
    return user;
  }

  @override
  AuthUser? get currentUser => mockUser;

  @override
  Stream<AuthUser?> authStateChanges() => _controller.stream;

  void emit(AuthUser? user) {
    mockUser = user;
    _controller.add(user);
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    if (shouldThrowAuthException) {
      throw AuthApiException(
        'rate limit exceeded',
        statusCode: '429',
        code: 'over_email_send_rate_limit',
      );
    }
    if (shouldThrowBadState) {
      throw StateError('Bad state: Too many elements.');
    }
    if (errorTokenString != null) {
      throw Exception(errorTokenString!);
    }
    if (email == 'error@example.com') {
      throw Exception('Invalid credentials');
    }
    final user = AuthUser(id: signInUserId ?? 'mock_uid', email: email);
    emit(user);
    if (yieldAfterSignInEmit) {
      await Future<void>.delayed(Duration.zero);
    }
    return user;
  }

  @override
  Future<AuthSignUpResult> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    if (shouldThrowWeakPassword) {
      throw AuthApiException(
        'Weak password: Password should contain at least one character of each: abcdefghijklmnopqrstuvwxyz, ABCDEFGHIJKLMNOPQRSTUVWXYZ, 0123456789, !@#\$%^&*',
        statusCode: '422',
        code: 'weak_password',
      );
    }
    final user = AuthUser(
      id: 'mock_uid',
      email: email,
      displayName: displayName,
    );
    if (signUpHasSession) {
      emit(user);
    }
    return AuthSignUpResult(user: user, hasSession: signUpHasSession);
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
    signOutCalls += 1;
    logoutSteps?.add('remote signout');
    await signOutGate?.future;
    if (shouldThrowOnSignOut) {
      throw StateError('mock sign-out failure');
    }
    emit(null);
  }

  AuthUser? refreshUser;

  @override
  Future<AuthUser?> refreshSession() async {
    return refreshUser;
  }

  final List<String> resentConfirmations = [];
  bool shouldThrowOnResend = false;

  @override
  Future<void> resendSignUpConfirmation(String email) async {
    if (shouldThrowOnResend) {
      throw AuthApiException(
        'For security purposes, you can only request this after 42 seconds.',
        statusCode: '429',
        code: 'over_email_send_rate_limit',
      );
    }
    resentConfirmations.add(email);
  }

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<void> updatePassword(String newPassword) async {}
}

class MockLocalDataAdoptionService implements LocalDataAdoptionService {
  String? adoptCalledWith;
  String? repairCalledWith;
  bool shouldReturnMismatch = false;
  bool shouldReturnAlreadyAttached = false;

  @override
  Future<AdoptionResult> adoptLocalData(String currentUserId) async {
    adoptCalledWith = currentUserId;
    if (shouldReturnMismatch) {
      return AdoptionResult.accountMismatch;
    }
    if (shouldReturnAlreadyAttached) {
      return AdoptionResult.alreadyAttached;
    }
    return AdoptionResult.adopted;
  }

  @override
  Future<void> repairMissingDefaultCategories(String currentUserId) async {
    repairCalledWith = currentUserId;
  }

  String? plannerAdoptCalledWith;

  @override
  Future<int> adoptLocalPlannerData(String currentUserId) async {
    plannerAdoptCalledWith = currentUserId;
    return 0;
  }
}

class MockLocalAccountDataCleanup implements LocalAccountDataCleanup {
  bool clearCalled = false;
  int clearCalls = 0;
  bool hasUnsyncedWork = false;
  bool shouldThrow = false;
  List<String>? steps;

  bool onlyUnsyncableWork = false;
  int unsyncableCount = 0;
  bool? lastDiscardUnsyncable;

  @override
  Future<bool> hasUnsyncedAccountWork({bool ignoreUnsyncable = false}) async {
    steps?.add('inspect work');
    if (ignoreUnsyncable && onlyUnsyncableWork) return false;
    return hasUnsyncedWork;
  }

  @override
  Future<bool> hasOnlyUnsyncableAccountWork() async => onlyUnsyncableWork;

  @override
  Future<int> countUnsyncableOperations() async => unsyncableCount;

  @override
  Future<void> clearForSignOut({bool discardUnsyncable = false}) async {
    lastDiscardUnsyncable = discardUnsyncable;
    steps?.add('clear local data');
    clearCalled = true;
    clearCalls += 1;
    if (shouldThrow) throw StateError('database cleanup failed');
  }
}

class MockLogoutReminderCleanup implements LogoutReminderCleanup {
  MockLogoutReminderCleanup(this.steps);

  final List<String> steps;
  bool cancelCalled = false;
  bool shouldThrow = false;

  @override
  Future<void> cancelForSignOut() async {
    steps.add('cancel reminders');
    cancelCalled = true;
    if (shouldThrow) throw StateError('native cancellation failed');
  }

  @override
  Future<void> resumeForAuthenticatedUser() async {
    steps.add('resume reminders');
  }
}

class MockLogoutSyncBoundary implements LogoutSyncBoundary {
  MockLogoutSyncBoundary(this.steps);

  final List<String> steps;

  @override
  Future<void> pauseAndDrain() async {
    steps.add('pause sync');
  }

  @override
  void resume() {
    steps.add('resume sync');
  }
}

class MockLogoutPrivacyGuard extends LogoutPrivacyGuard {
  String? accountId;

  @override
  Future<bool> build() async => false;

  @override
  Future<String?> pendingUserId() async => accountId;

  @override
  Future<void> setPending(bool pending, {String? userId}) async {
    accountId = pending ? userId : null;
    state = AsyncData(pending);
  }
}

class MockDeviceRegistrationService implements DeviceRegistrationService {
  String? registerCalledWith;
  bool shouldThrow = false;

  @override
  Future<void> registerDevice(String userId) async {
    registerCalledWith = userId;
    if (shouldThrow) {
      throw Exception('Simulated network error');
    }
  }
}

class MockSyncMetadataRepository implements SyncMetadataRepository {
  bool ensureDeviceIdCalled = false;
  bool currentUserIdSetToNull = false;

  @override
  Future<String> ensureDeviceId() async {
    ensureDeviceIdCalled = true;
    return 'mock_device_id';
  }

  @override
  Future<String?> getAttachedCloudUserId() async => null;

  @override
  Future<String?> getDeviceId() async => 'mock_device_id';

  @override
  Future<String?> getCurrentUserId() async => null;

  @override
  Future<String?> getLastPullCursor() async => null;

  @override
  Future<void> setAttachedCloudUserId(String? userId) async {}

  @override
  Future<void> setCurrentUserId(String? userId) async {
    if (userId == null) {
      currentUserIdSetToNull = true;
    }
  }

  @override
  Future<void> setLastPullCursor(String cursor) async {}

  @override
  Future<String?> getMetadataValue(String key) async => null;

  @override
  Future<void> setMetadataValue(String key, String? value) async {}
}

class MockSyncStartupCoordinator implements SyncStartupCoordinatorContract {
  String? calledWith;
  int calls = 0;
  Completer<SyncStartupResult>? completer;
  SyncStartupResult result = const SyncStartupResult(
    status: SyncStartupStatus.normalPullRan,
    eligibilityState: BootstrapRestoreEligibilityState.sameUserNeedsNormalPull,
  );

  @override
  bool get isBootstrapRestoreRunning => false;

  @override
  Future<SyncStartupResult> handleSuccessfulLogin({
    required String userId,
    int schemaVersion = 1,
  }) async {
    calledWith = userId;
    calls += 1;
    final completer = this.completer;
    if (completer != null) return completer.future;
    return result;
  }
}
