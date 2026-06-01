import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_error_mapper.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/core/auth/data/supabase_auth_repository.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_repository.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_user.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/device_registration_service.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/local_data_adoption_service.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';

void main() {
  late MockAuthRepository authRepo;
  late MockLocalDataAdoptionService adoptionService;
  late MockDeviceRegistrationService registrationService;
  late MockSyncMetadataRepository metadataRepo;

  setUp(() {
    authRepo = MockAuthRepository();
    adoptionService = MockLocalDataAdoptionService();
    registrationService = MockDeviceRegistrationService();
    metadataRepo = MockSyncMetadataRepository();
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
    expect(registrationService.registerCalledWith, equals('mock_uid'));
  });

  test('mismatch account blocks login and signs out user', () async {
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

  test(
    'signOut clears current user but preserves device registration',
    () async {
      final container = createContainer();
      addTearDown(container.dispose);

      await Future<void>.delayed(Duration.zero);
      authRepo.emit(const AuthUser(id: 'mock_uid', email: 'arvi@example.com'));
      await Future<void>.delayed(Duration.zero);

      await container.read(authNotifierProvider.notifier).signOut();

      expect(container.read(authNotifierProvider), isA<AuthUnauthenticated>());
      expect(authRepo.signOutCalled, isTrue);
      expect(metadataRepo.currentUserIdSetToNull, isTrue);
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

  group('AuthErrorMapper & Safety Error Handling', () {
    test('over_email_send_rate_limit maps to safe message key', () {
      final exception = AuthApiException(
        'rate limit exceeded',
        statusCode: '429',
        code: 'over_email_send_rate_limit',
      );
      final key = AuthErrorMapper.map(exception);
      expect(key, equals('authErrorTooManyAttempts'));
    });

    test('invalid_credentials maps to safe message key', () {
      final exception = AuthApiException(
        'Invalid login credentials',
        statusCode: '400',
        code: 'invalid_credentials',
      );
      final key = AuthErrorMapper.map(exception);
      expect(key, equals('authErrorInvalidCredentials'));
    });

    test('email_not_confirmed maps to safe message key', () {
      final exception = AuthApiException(
        'Email not confirmed',
        statusCode: '400',
        code: 'email_not_confirmed',
      );
      final key = AuthErrorMapper.map(exception);
      expect(key, equals('authErrorEmailNotConfirmed'));
    });

    test('otp_expired maps to safe message key', () {
      final exception = AuthApiException(
        'OTP expired',
        statusCode: '400',
        code: 'otp_expired',
      );
      final key = AuthErrorMapper.map(exception);
      expect(key, equals('authErrorOtpExpired'));
    });

    test('missing Supabase config maps to safe message key', () {
      final exception = StateError('Supabase is not initialized. Please provide a URL.');
      final key = AuthErrorMapper.map(exception);
      expect(key, equals('authErrorMissingConfig'));
    });

    test('malformed hhttps URL maps to safe message key', () {
      final exception = ArgumentError('Unsupported scheme "hhttps".');
      final key = AuthErrorMapper.map(exception);
      expect(key, equals('authErrorInvalidConfig'));
    });

    test('local metadata duplicate/Bad state maps to safe message key', () {
      final exception = StateError('Bad state: Too many elements.');
      final key = AuthErrorMapper.map(exception);
      expect(key, equals('authErrorLocalSetupFailure'));
    });

    test('raw AuthApiException text is not present in AuthFailure', () async {
      final container = createContainer();
      addTearDown(container.dispose);

      final notifier = container.read(authNotifierProvider.notifier);
      await Future<void>.delayed(Duration.zero);

      authRepo.shouldThrowAuthException = true;

      await notifier.signIn(email: 'rate@example.com', password: 'password');

      expect(container.read(authNotifierProvider), isA<AuthFailure>());
      final authState = container.read(authNotifierProvider) as AuthFailure;
      expect(authState.message, equals('authErrorTooManyAttempts'));
      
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
      authRepo.errorTokenString = 'access_token=secret_123&refresh_token=secret_abc';

      await notifier.signIn(email: 'token@example.com', password: 'password');

      expect(container.read(authNotifierProvider), isA<AuthFailure>());
      final authState = container.read(authNotifierProvider) as AuthFailure;
      expect(authState.message, isNot(contains('access_token')));
      expect(authState.message, isNot(contains('refresh_token')));
      expect(authState.message, isNot(contains('secret_')));
    });
  });
}

class MockAuthRepository implements AuthRepository {
  AuthUser? mockUser;
  final _controller = StreamController<AuthUser?>.broadcast();
  bool signOutCalled = false;
  bool shouldThrowAuthException = false;
  bool shouldThrowBadState = false;
  String? errorTokenString;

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
    final user = AuthUser(id: 'mock_uid', email: email);
    emit(user);
    return user;
  }

  @override
  Future<AuthUser> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final user = AuthUser(
      id: 'mock_uid',
      email: email,
      displayName: displayName,
    );
    emit(user);
    return user;
  }

  @override
  Future<void> signOut() async {
    signOutCalled = true;
    emit(null);
  }

  AuthUser? refreshUser;

  @override
  Future<AuthUser?> refreshSession() async {
    return refreshUser;
  }
}

class MockLocalDataAdoptionService implements LocalDataAdoptionService {
  String? adoptCalledWith;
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
  Future<void> setAttachedCloudUserId(String? userId) async {}

  @override
  Future<void> setCurrentUserId(String? userId) async {
    if (userId == null) {
      currentUserIdSetToNull = true;
    }
  }
}
