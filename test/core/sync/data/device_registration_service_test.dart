import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:islamic_amal_tracker_v2/core/sync/data/device_registration_service.dart';
import 'package:islamic_amal_tracker_v2/core/sync/data/sync_metadata_repository.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeHttpClient extends http.BaseClient {
  FakeHttpClient(this.onRequest);
  final void Function(String url, String method, String? body) onRequest;
  bool shouldThrow = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (shouldThrow) {
      throw Exception('Simulated connection timeout');
    }

    String? bodyString;
    if (request is http.Request) {
      bodyString = request.body;
    }

    onRequest(request.url.toString(), request.method, bodyString);

    return http.StreamedResponse(
      Stream.value(utf8.encode('[]')),
      200,
      headers: {'content-type': 'application/json'},
    );
  }
}

class MockSyncMetadataRepository implements SyncMetadataRepository {
  bool getDeviceIdCalled = false;
  bool ensureDeviceIdCalled = false;
  String? deviceIdValue = 'stable_device_id_123';

  @override
  Future<String?> getDeviceId() async {
    getDeviceIdCalled = true;
    return deviceIdValue;
  }

  @override
  Future<String> ensureDeviceId() async {
    ensureDeviceIdCalled = true;
    return deviceIdValue ?? 'stable_device_id_123';
  }

  @override
  Future<String?> getAttachedCloudUserId() async => null;

  @override
  Future<String?> getCurrentUserId() async => null;

  @override
  Future<String?> getLastPullCursor() async => null;

  @override
  Future<void> setAttachedCloudUserId(String? userId) async {}

  @override
  Future<void> setCurrentUserId(String? userId) async {}

  @override
  Future<void> setLastPullCursor(String cursor) async {}

  @override
  Future<String?> getMetadataValue(String key) async => null;

  @override
  Future<void> setMetadataValue(String key, String? value) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DeviceRegistrationService', () {
    late MockSyncMetadataRepository mockMetadata;
    late Map<String, dynamic> capturedRequests;
    late FakeHttpClient fakeHttpClient;
    late SupabaseClient supabaseClient;

    setUp(() {
      mockMetadata = MockSyncMetadataRepository();
      capturedRequests = {};
      fakeHttpClient = FakeHttpClient((url, method, body) {
        if (url.contains('/user_devices') && body != null) {
          capturedRequests['user_devices'] = jsonDecode(body);
        }
      });
      supabaseClient = SupabaseClient(
        'https://placeholder.supabase.co',
        'placeholderKey',
        httpClient: fakeHttpClient,
      );
    });

    test('uses stable existing deviceId', () async {
      final service = DeviceRegistrationService(
        supabaseClientProvider: () => supabaseClient,
        metadataRepository: mockMetadata,
      );

      await service.registerDevice('user_999');

      expect(mockMetadata.getDeviceIdCalled, isTrue);
      expect(capturedRequests.containsKey('user_devices'), isTrue);
      final payload = capturedRequests['user_devices'] as Map<String, dynamic>;
      expect(payload['id'], equals('stable_device_id_123'));
    });

    test('does not regenerate deviceId during registration', () async {
      final service = DeviceRegistrationService(
        supabaseClientProvider: () => supabaseClient,
        metadataRepository: mockMetadata,
      );

      await service.registerDevice('user_999');

      expect(mockMetadata.getDeviceIdCalled, isTrue);
      expect(mockMetadata.ensureDeviceIdCalled, isFalse);
    });

    test('failure does not throw to AuthNotifier (missing deviceId)', () async {
      mockMetadata.deviceIdValue = null;
      final service = DeviceRegistrationService(
        supabaseClientProvider: () => supabaseClient,
        metadataRepository: mockMetadata,
      );

      // Should not throw even though deviceId is missing
      await expectLater(service.registerDevice('user_999'), completes);
      expect(capturedRequests.containsKey('user_devices'), isFalse);
    });

    test(
      'failure does not throw to AuthNotifier (database/network error)',
      () async {
        fakeHttpClient.shouldThrow = true;
        final service = DeviceRegistrationService(
          supabaseClientProvider: () => supabaseClient,
          metadataRepository: mockMetadata,
        );

        // Should swallow database upsert exceptions
        await expectLater(service.registerDevice('user_999'), completes);
      },
    );

    test(
      'platform/appVersion payload is generated safely (with mock PackageInfo)',
      () async {
        PackageInfo.setMockInitialValues(
          appName: 'Islamic Amal Tracker',
          packageName: 'com.arvisaleque.iam',
          version: '3.4.5',
          buildNumber: '102',
          buildSignature: '',
        );

        final service = DeviceRegistrationService(
          supabaseClientProvider: () => supabaseClient,
          metadataRepository: mockMetadata,
        );

        await service.registerDevice('user_999');

        expect(capturedRequests.containsKey('user_devices'), isTrue);
        final payload =
            capturedRequests['user_devices'] as Map<String, dynamic>;
        expect(payload['app_version'], equals('3.4.5+102'));
        expect(payload['platform'], isNotNull);
        expect(payload['device_name'], isNotNull);
      },
    );
  });
}
