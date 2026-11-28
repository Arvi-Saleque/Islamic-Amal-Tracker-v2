import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/core/supabase/supabase_client_provider.dart';
import '../core/analytics/usage_report.dart';
import '../core/analytics/usage_time_provider.dart';
import '../core/database/database_provider.dart';
import '../core/localization/locale_controller.dart';
import '../core/onboarding/application/showcase_tour_providers.dart';
import '../features/prayer/domain/prayer_gender.dart';
import '../features/settings/data/settings_repository.dart';

/// The days not sent yet, sent at app start and when the app comes back
/// (see [UsageReporter]). Quiet: nothing here may get in the app's way.
Future<void> reportUsage(Ref ref) async {
  try {
    final client = ref.read(supabaseClientProvider);
    if (client == null) return;
    final info = await PackageInfo.fromPlatform();
    final usageTime = ref.read(usageTimeTrackerProvider);
    String? gender;
    try {
      gender = prayerGenderFromValue(
        await ref
            .read(settingsRepositoryProvider)
            .getSettingValue(prayerGenderSettingKey),
      )?.value;
    } catch (_) {}
    final reporter = UsageReporter(
      db: ref.read(appDatabaseProvider),
      prefs: ref.read(sharedPreferencesProvider),
      now: DateTime.now,
      appVersion: '${info.version}+${info.buildNumber}',
      locale:
          (ref.read(localeControllerProvider) ?? defaultAppLocale).languageCode,
      signedIn: ref.read(authNotifierProvider) is AuthAuthenticated,
      gender: gender,
      usageOf: usageTime?.usageFor,
      forgetUsage: usageTime?.forget,
      send: (report) async {
        await client.rpc('report_usage_daily', params: {'report': report});
      },
    );
    await reporter.reportPendingDays();
  } catch (_) {
    // Tried again at the next start.
  }
}

final usageReportStartupProvider = FutureProvider<void>(reportUsage);
