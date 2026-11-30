import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/prayer_settings_localizer.dart';
import '../../../prayer/data/prayer_settings_repository.dart';
import '../../../prayer/presentation/helpers/location_setup_handler.dart';
import '../../../prayer/presentation/prayer_time_settings_panel.dart';
import 'settings_section_card.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

class PrayerSettingsSummaryCard extends ConsumerWidget {
  const PrayerSettingsSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    final settingsAsync = ref.watch(prayerTimeSettingsProvider);

    return SettingsSectionCard(
      title: l10n.settingsPrayerTitle,
      description: l10n.settingsPrayerDescription,
      child: settingsAsync.when(
        data: (settings) {
          final hasLocation = settings.hasLocation;
          final locationName = hasLocation
              ? (settings.locationLabel ?? l10n.currentLocation)
              : l10n.settingsPrayerLocationNotSet;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colorScheme.onSurface.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(tokens.cardRadius - 2),
                  border: Border.all(
                    color: tokens.borderColor.withValues(alpha: 0.6),
                  ),
                ),
                child: Column(
                  children: [
                    _SummaryRow(
                      icon: Icons.location_on_rounded,
                      label: l10n.prayerLocationLabel,
                      value: locationName,
                      valueColor: hasLocation
                          ? tokens.successColor
                          : colorScheme.error,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _SummaryRow(
                      icon: Icons.calculate_rounded,
                      label: l10n.calculationMethod,
                      value: PrayerSettingsLocalizer.methodLabel(
                        context,
                        settings.calculationMethod,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _SummaryRow(
                      icon: Icons.gavel_rounded,
                      label: l10n.asrRule,
                      value: PrayerSettingsLocalizer.madhabLabel(
                        context,
                        settings.madhab,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.my_location_rounded, size: 16),
                      label: Text(l10n.locationSettingsUpdateBtn),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            tokens.pillRadius,
                          ),
                        ),
                        side: BorderSide(color: tokens.primaryAccent),
                        foregroundColor: tokens.primaryAccent,
                      ),
                      onPressed: () => handleLocationSetupFlow(context, ref),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.tune_rounded, size: 16),
                      label: Text(l10n.settingsPrayerManage),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            tokens.pillRadius,
                          ),
                        ),
                        side: BorderSide(color: tokens.primaryAccent),
                        foregroundColor: tokens.primaryAccent,
                      ),
                      onPressed: () => _showManagePanel(context),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (err, _) => Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Text(
            l10n.prayerTimesErrorGeneric,
            style: textTheme.bodyMedium?.copyWith(color: colorScheme.error),
          ),
        ),
      ),
    );
  }

  void _showManagePanel(BuildContext context) {
    final tokens = context.tokens;

    showAppBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bottomSheetBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.panelRadius),
        ),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.8,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              builder: (context, scrollController) {
                return SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: const PrayerTimeSettingsPanel(),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 16,
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: textTheme.bodySmall?.copyWith(
                  color: valueColor ?? colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
