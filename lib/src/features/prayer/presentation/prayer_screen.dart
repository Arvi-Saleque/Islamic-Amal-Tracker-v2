import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/prayer_repository.dart';
import '../data/prayer_settings_repository.dart';
import 'prayer_times_card.dart';
import 'providers/selected_prayer_date_controller.dart';
import 'widgets/prayer_date_switcher.dart';
import 'widgets/prayer_helpers.dart';
import 'widgets/prayer_dashboard.dart';

final prayerScreenBootstrapProvider = FutureProvider.family<void, DateTime>((
  ref,
  date,
) async {
  await ref.watch(databaseSeedProvider.future);
  final jumuahTrackingEnabled = await ref.watch(
    jumuahTrackingEnabledProvider.future,
  );
  await ref
      .watch(prayerRepositoryProvider)
      .ensurePrayerLogsForDate(
        date,
        jumuahTrackingEnabled: jumuahTrackingEnabled,
      );
});

final prayerScreenLogsProvider =
    StreamProvider.family<List<PrayerLog>, DateTime>((ref, date) {
      ref.watch(prayerScreenBootstrapProvider(date));
      return ref.watch(prayerRepositoryProvider).watchPrayerLogsForDate(date);
    });

class PrayerScreen extends ConsumerWidget {
  const PrayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedPrayerDateProvider);
    final bootstrap = ref.watch(prayerScreenBootstrapProvider(selectedDate));
    final logs = ref.watch(prayerScreenLogsProvider(selectedDate));

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      children: [
        PremiumScreenHeader(
          title: l10n.prayer,
          subtitle: l10n.prayerSubtitle,
          icon: Icons.mosque_rounded,
          accent: tokens.prayerAccent,
        ),
        const SizedBox(height: AppSpacing.lg),
        PrayerDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        PrayerTimesCard(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        bootstrap.when(
          data: (_) => logs.when(
            data: (prayerLogs) {
              final orderedLogs = sortPrayerLogs(prayerLogs);

              return PrayerDashboard(logs: orderedLogs);
            },
            error: (error, _) => PremiumErrorCard(message: error.toString()),
            loading: () => PremiumLoadingCard(accentColor: tokens.prayer),
          ),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () => PremiumLoadingCard(accentColor: tokens.prayer),
        ),
      ],
    );
  }
}
