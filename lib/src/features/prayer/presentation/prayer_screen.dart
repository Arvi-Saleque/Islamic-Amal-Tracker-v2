import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/prayer_repository.dart';
import '../data/prayer_settings_repository.dart';
import 'kaza_screen.dart';
import 'prayer_times_card.dart';

part 'providers/prayer_screen_providers.dart';
part 'widgets/prayer_dashboard.dart';
part 'widgets/prayer_controls.dart';
part 'sheets/prayer_note_sheet.dart';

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
        _PrayerDateSwitcher(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        PrayerTimesCard(date: selectedDate),
        const SizedBox(height: AppSpacing.lg),
        bootstrap.when(
          data: (_) => logs.when(
            data: (prayerLogs) {
              final orderedLogs = _sortPrayerLogs(prayerLogs);

              return _PrayerDashboard(logs: orderedLogs);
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
