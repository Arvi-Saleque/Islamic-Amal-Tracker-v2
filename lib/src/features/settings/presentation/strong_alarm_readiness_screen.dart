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
                      title: l10n.strongAlarm_readinessTitle,
                      subtitle: l10n.strongAlarm_readinessDescription,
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
