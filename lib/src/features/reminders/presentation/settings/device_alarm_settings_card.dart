import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/reminder_reliability_service.dart';
import '../providers/reminders_providers.dart';

class _DeviceGuide {
  final String title;
  final String description;
  final bool isImportant;
  final String? actionLabel;
  final ReminderReliabilityAction? action;

  const _DeviceGuide({
    required this.title,
    required this.description,
    this.isImportant = false,
    this.actionLabel,
    this.action,
  });
}

class DeviceAlarmSettingsCard extends ConsumerWidget {
  const DeviceAlarmSettingsCard({super.key, required this.manufacturer});

  final String manufacturer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final brand = manufacturer.toLowerCase().trim();

    String brandName = manufacturer.isNotEmpty
        ? manufacturer[0].toUpperCase() + manufacturer.substring(1)
        : 'Device';
    List<_DeviceGuide> guides = [];
    Color brandColor = tokens.infoColor;

    if (brand.contains('xiaomi') ||
        brand.contains('redmi') ||
        brand.contains('poco')) {
      brandColor = const Color(0xFFFF6900);
      guides = [
        _DeviceGuide(
          title: l10n.deviceGuideXiaomiAutoStartTitle,
          description: l10n.deviceGuideXiaomiAutoStartDesc,
          isImportant: true,
          actionLabel: l10n.deviceGuideXiaomiAutoStartAction,
          action: ReminderReliabilityAction.openManufacturerSettings,
        ),
        _DeviceGuide(
          title: l10n.deviceGuideXiaomiOtherPermissionsTitle,
          description: l10n.deviceGuideXiaomiOtherPermissionsDesc,
          isImportant: true,
          actionLabel: l10n.deviceGuideXiaomiOtherPermissionsAction,
          action: ReminderReliabilityAction.openManufacturerOtherPermissions,
        ),
        _DeviceGuide(
          title: l10n.deviceGuideXiaomiBatteryTitle,
          description: l10n.deviceGuideXiaomiBatteryDesc,
          isImportant: false,
          actionLabel: l10n.deviceGuideXiaomiBatteryAction,
          action: ReminderReliabilityAction.openBatteryOptimizationSettings,
        ),
      ];
    } else if (brand.contains('realme') ||
        brand.contains('oppo') ||
        brand.contains('oneplus')) {
      brandColor = const Color(0xFFFFC107);
      guides = [
        _DeviceGuide(
          title: l10n.deviceGuideRealmeAutoLaunchTitle,
          description: l10n.deviceGuideRealmeAutoLaunchDesc,
          isImportant: true,
          actionLabel: l10n.deviceGuideRealmeAutoLaunchAction,
          action: ReminderReliabilityAction.openManufacturerSettings,
        ),
        _DeviceGuide(
          title: l10n.deviceGuideRealmeBatteryTitle,
          description: l10n.deviceGuideRealmeBatteryDesc,
          actionLabel: l10n.deviceGuideRealmeBatteryAction,
          action: ReminderReliabilityAction.openBatteryOptimizationSettings,
        ),
      ];
    } else if (brand.contains('vivo') || brand.contains('iqoo')) {
      brandColor = const Color(0xFF415FFF);
      guides = [
        _DeviceGuide(
          title: l10n.deviceGuideVivoAutoStartTitle,
          description: l10n.deviceGuideVivoAutoStartDesc,
          isImportant: true,
          actionLabel: l10n.deviceGuideVivoAutoStartAction,
          action: ReminderReliabilityAction.openManufacturerSettings,
        ),
        _DeviceGuide(
          title: l10n.deviceGuideVivoBatteryTitle,
          description: l10n.deviceGuideVivoBatteryDesc,
          actionLabel: l10n.deviceGuideVivoBatteryAction,
          action: ReminderReliabilityAction.openBatteryOptimizationSettings,
        ),
      ];
    } else if (brand.contains('samsung')) {
      brandColor = const Color(0xFF1428A0);
      guides = [
        _DeviceGuide(
          title: l10n.deviceGuideSamsungSleepTitle,
          description: l10n.deviceGuideSamsungSleepDesc,
          isImportant: true,
          actionLabel: l10n.deviceGuideSamsungSleepAction,
          action: ReminderReliabilityAction.openManufacturerSettings,
        ),
        _DeviceGuide(
          title: l10n.deviceGuideSamsungBatteryTitle,
          description: l10n.deviceGuideSamsungBatteryDesc,
          actionLabel: l10n.deviceGuideSamsungBatteryAction,
          action: ReminderReliabilityAction.openBatteryOptimizationSettings,
        ),
      ];
    } else {
      guides = [
        _DeviceGuide(
          title: l10n.deviceGuideGenericBackgroundTitle,
          description: l10n.deviceGuideGenericBackgroundDesc,
          isImportant: true,
          actionLabel: l10n.deviceGuideGenericBackgroundAction,
          action: ReminderReliabilityAction.openManufacturerSettings,
        ),
        _DeviceGuide(
          title: l10n.deviceGuideGenericBatteryTitle,
          description: l10n.deviceGuideGenericBatteryDesc,
          actionLabel: l10n.deviceGuideGenericBatteryAction,
          action: ReminderReliabilityAction.openBatteryOptimizationSettings,
        ),
      ];
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius + 4),
        border: Border.all(
          color: brandColor.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: brandColor.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: brandColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(tokens.cardRadius + 2),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.smartphone_rounded, color: brandColor, size: 20),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.deviceAlarmSettingsTitle(brandName),
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.dangerColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(tokens.pillRadius),
                  ),
                  child: Text(
                    l10n.deviceAlarmSettingsRequired,
                    style: TextStyle(
                      color: tokens.dangerColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Body
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.deviceAlarmSettingsIntro,
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ...guides.map((guide) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (guide.isImportant)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Icon(
                                  Icons.error_outline_rounded,
                                  color: tokens.warningColor,
                                  size: 14,
                                ),
                              ),
                            Expanded(
                              child: Text(
                                guide.title,
                                style: TextStyle(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          guide.description,
                          style: TextStyle(
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w500,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                        if (guide.actionLabel != null && guide.action != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: OutlinedButton.icon(
                              onPressed: () {
                                ref
                                    .read(
                                      reminderReliabilityStatusProvider
                                          .notifier,
                                    )
                                    .openAction(guide.action!);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: brandColor,
                                side: BorderSide(
                                  color: brandColor.withValues(alpha: 0.5),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    tokens.pillRadius,
                                  ),
                                ),
                              ),
                              icon: const Icon(
                                Icons.open_in_new_rounded,
                                size: 14,
                              ),
                              label: Text(
                                guide.actionLabel!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
