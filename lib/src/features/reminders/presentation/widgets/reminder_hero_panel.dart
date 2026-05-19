import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class ReminderHeroPanel extends ConsumerWidget {
  const ReminderHeroPanel({
    required this.activeCount,
    required this.onNewReminder,
    required this.onQuickPresets,
    super.key,
  });

  final int activeCount;
  final VoidCallback onNewReminder;
  final VoidCallback onQuickPresets;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        border: Border.all(color: tokens.borderColor),
        boxShadow: [
          BoxShadow(
            color: tokens.settingsAccent.withValues(alpha: 0.05),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        child: Stack(
          children: [
            // Decorative background elements
            IgnorePointer(
              ignoring: true,
              child: Positioned(
                right: -20,
                top: -20,
                child: Icon(
                  Icons.notifications_outlined,
                  size: 120,
                  color: tokens.settingsAccent.withValues(alpha: 0.05),
                ),
              ),
            ),
            IgnorePointer(
              ignoring: true,
              child: Positioned(
                right: 40,
                bottom: -10,
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        tokens.settingsAccent.withValues(alpha: 0.1),
                        tokens.settingsAccent.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Main content
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.reminders, // or 'Your gentle nudges'
                              style: textTheme.titleLarge?.copyWith(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.remindersSubtitle,
                              style: textTheme.bodyMedium?.copyWith(
                                color: tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        decoration: BoxDecoration(
                          color: tokens.settingsAccent.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.notifications_active_rounded,
                          color: tokens.settingsAccent,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      Expanded(
                        child: PremiumPillButton(
                          label: l10n.newReminder,
                          leadingIcon: Icons.add_rounded,
                          accentColor: tokens.settingsAccent,
                          onPressed: onNewReminder,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: PremiumPillButton(
                          label: l10n.quickPresets,
                          leadingIcon: Icons.auto_awesome_rounded,
                          accentColor: tokens.primaryAccent,
                          onPressed: onQuickPresets,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
