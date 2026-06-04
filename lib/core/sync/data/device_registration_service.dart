import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../supabase/supabase_client_provider.dart';
import 'sync_metadata_repository.dart';
import '../../utils/log_sanitizer.dart';

/// Riverpod provider for [DeviceRegistrationService].
final deviceRegistrationServiceProvider = Provider<DeviceRegistrationService>((
  ref,
) {
  SupabaseClient? clientProvider() => ref.read(supabaseClientProvider);
  final metadataRepository = ref.watch(syncMetadataRepositoryProvider);
  return DeviceRegistrationService(
    supabaseClientProvider: clientProvider,
    metadataRepository: metadataRepository,
  );
});

/// Best-effort background service to register the device ID, name, platform,
/// and current app version to the cloud database (public.user_devices table).
class DeviceRegistrationService {
  const DeviceRegistrationService({
    required SupabaseClient? Function() supabaseClientProvider,
    required SyncMetadataRepository metadataRepository,
  }) : _supabaseClientProvider = supabaseClientProvider,
       _metadataRepository = metadataRepository;

  final SupabaseClient? Function() _supabaseClientProvider;
  final SyncMetadataRepository _metadataRepository;

  /// Registers or updates the current device's active record in the cloud DB.
  /// Catches and swallows network/platform exceptions to maintain an uninterrupted offline flow.
  Future<void> registerDevice(String userId) async {
    try {
      final client = _supabaseClientProvider();
      if (client == null) {
        debugPrint(
          'DeviceRegistrationService: Supabase is unconfigured. '
          'Skipping registration.',
        );
        return;
      }

      final deviceId = await _metadataRepository.getDeviceId();
      if (deviceId == null) {
        debugPrint(
          'DeviceRegistrationService: Stable deviceId does not exist. '
          'Skipping.',
        );
        return;
      }

      final platform = kIsWeb ? 'web' : Platform.operatingSystem;
      final deviceName = kIsWeb ? 'Web Browser' : Platform.localHostname;

      // Dynamically resolve app version from the platform or fallback to pubspec.yaml version (Requirement 1 & 3)
      String appVersion = '2.0.1+35';
      try {
        final packageInfo = await PackageInfo.fromPlatform();
        if (packageInfo.version.isNotEmpty) {
          appVersion = packageInfo.buildNumber.isNotEmpty
              ? '${packageInfo.version}+${packageInfo.buildNumber}'
              : packageInfo.version;
        }
      } catch (e) {
        debugPrint(
          'DeviceRegistrationService: Failed to load package info, using default version. Error: $e',
        );
      }

      await client.from('user_devices').upsert({
        'id': deviceId,
        'user_id': userId,
        'device_name': deviceName,
        'platform': platform,
        'app_version': appVersion,
        'last_seen_at': DateTime.now().toUtc().toIso8601String(),
      });

      debugPrint(
        'DeviceRegistrationService: Registered device successfully: $deviceId',
      );
    } catch (e) {
      debugPrint(
        'WARNING: DeviceRegistrationService: Failed to upsert device '
        'metadata. Error: ${LogSanitizer.sanitizeString(e.toString())}. Continuous offline operations are unaffected.',
      );
    }
  }
}
