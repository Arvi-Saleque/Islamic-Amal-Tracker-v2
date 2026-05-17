import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../prayer/presentation/prayer_time_settings_panel.dart';

class PrayerSettingsSection extends ConsumerWidget {
  const PrayerSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final tokens = context.tokens;
    final jumuahEnabled = ref.watch(jumuahTrackingEnabledProvider);
    final value = jumuahEnabled.asData?.value ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.prayerSettingsTitle,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        PremiumSettingTile(
          icon: Icons.mosque_rounded,
          title: l10n.jumuahTracking,
          subtitle: l10n.jumuahTrackingDescription,
          accent: tokens.prayer,
          trailing: Switch.adaptive(
            value: value,
            onChanged: jumuahEnabled.isLoading
                ? null
                : (enabled) => ref
                      .read(prayerSettingsRepositoryProvider)
                      .setJumuahTrackingEnabled(enabled),
          ),
          onTap: jumuahEnabled.isLoading
              ? null
              : () => ref
                    .read(prayerSettingsRepositoryProvider)
                    .setJumuahTrackingEnabled(!value),
        ),
        const SizedBox(height: AppSpacing.xl),
        const PrayerTimeSettingsPanel(),
      ],
    );
  }
}
