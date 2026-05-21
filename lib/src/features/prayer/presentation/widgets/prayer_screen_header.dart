import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/buttons/premium_circle_icon_button.dart';
import '../../../../shared/widgets/headers/premium_screen_header.dart';
import '../../data/prayer_settings_repository.dart';
import '../../../home/presentation/providers/home_dashboard_provider.dart';
import '../prayer_times_card.dart';

class PrayerScreenHeader extends ConsumerWidget {
  const PrayerScreenHeader({
    required this.selectedDate,
    super.key,
  });

  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    final settingsAsync = ref.watch(prayerTimeSettingsProvider);
    final locationLabel = switch (settingsAsync) {
      AsyncData(:final value) => value.locationLabel?.isNotEmpty == true
          ? value.locationLabel!
          : l10n.prayerTimesUnavailable,
      _ => l10n.prayerTimesUnavailable,
    };

    return PremiumScreenHeader(
      title: l10n.prayer,
      subtitle: locationLabel,
      icon: Icons.mosque_rounded,
      accent: tokens.prayerAccent,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PremiumCircleIconButton(
            icon: Icons.my_location_rounded,
            tooltip: l10n.homePrayerTimesUpdateLocation,
            color: tokens.prayer,
            onPressed: () {
              ref.read(homePrayerHeroProvider.notifier).forceLocationFetch();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(l10n.homePrayerTimesFetchingToday),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
          const SizedBox(width: AppSpacing.sm),
          PremiumCircleIconButton(
            icon: Icons.settings_rounded,
            tooltip: l10n.prayerSettingsTitle,
            color: tokens.prayer,
            onPressed: () => showPrayerTimeSettings(context),
          ),
        ],
      ),
    );
  }
}
