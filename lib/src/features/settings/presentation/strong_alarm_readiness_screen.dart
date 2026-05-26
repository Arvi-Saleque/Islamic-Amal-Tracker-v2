import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../features/reminders/application/strong_alarm_readiness_controller.dart';
import '../../../features/reminders/presentation/widgets/strong_alarm_readiness_card.dart';
import '../../../shared/widgets/premium_widgets.dart';

class StrongAlarmReadinessScreen extends ConsumerWidget {
  const StrongAlarmReadinessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SafeArea(
      child: Material(
        color: tokens.pageBackground,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: PremiumScreenHeader(
                      title: l10n.strongAlarm_reliabilitySettingsTitle,
                      subtitle: l10n.strongAlarm_reliabilitySettingsDescription,
                      icon: Icons.alarm_on_rounded,
                      accent: tokens.warningColor,
                    ),
                  ),
                  IconButton(
                    tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const StrongAlarmReadinessCard(),
              const SizedBox(height: AppSpacing.md),
              const _AdvancedReliabilityGuidanceCard(),
              const SizedBox(height: AppSpacing.md),
              const _ScreenOnBehaviorCard(),
              const SizedBox(height: AppSpacing.md),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () =>
                      ref.read(strongAlarmReadinessProvider.notifier).refresh(),
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(l10n.strongAlarm_refresh),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScreenOnBehaviorCard extends StatelessWidget {
  const _ScreenOnBehaviorCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      accent: tokens.primaryAccent,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: tokens.primaryAccent,
            size: 18,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.strongAlarm_screenOnBehaviorTitle,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.strongAlarm_screenOnBehaviorDescription,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    height: AppLineHeights.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdvancedReliabilityGuidanceCard extends ConsumerWidget {
  const _AdvancedReliabilityGuidanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final preferences = ref.watch(strongAlarmReliabilityPreferencesProvider);

    return PremiumCard(
      accent: tokens.settingsAccent,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: preferences.when(
        loading: () => LinearProgressIndicator(
          color: tokens.primaryAccent,
          backgroundColor: tokens.cardBackgroundSoft,
        ),
        error: (_, _) => Text(
          l10n.strongAlarm_advancedReliabilityGuidance,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        data: (value) {
          final controller = ref.read(
            strongAlarmReliabilityPreferencesProvider.notifier,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.strongAlarm_advancedReliabilityGuidance,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _GuidanceSwitch(
                title: l10n.strongAlarm_showBatteryOptimizationGuidance,
                description:
                    l10n.strongAlarm_showBatteryOptimizationGuidanceDescription,
                value: value.showBatteryOptimizationGuidance,
                onChanged: controller.setShowBatteryOptimizationGuidance,
              ),
              _GuidanceSwitch(
                title: l10n.strongAlarm_showAutoStartGuidance,
                description: l10n.strongAlarm_showAutoStartGuidanceDescription,
                value: value.showAutoStartGuidance,
                onChanged: controller.setShowAutoStartGuidance,
              ),
              _GuidanceSwitch(
                title: l10n.strongAlarm_strictReliabilityWarnings,
                description:
                    l10n.strongAlarm_strictReliabilityWarningsDescription,
                value: value.strictReliabilityWarnings,
                onChanged: controller.setStrictReliabilityWarnings,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GuidanceSwitch extends StatelessWidget {
  const _GuidanceSwitch({
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      activeThumbColor: tokens.primaryAccent,
      title: Text(
        title,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        description,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: tokens.textSecondary,
          height: AppLineHeights.normal,
        ),
      ),
      value: value,
      onChanged: onChanged,
    );
  }
}
