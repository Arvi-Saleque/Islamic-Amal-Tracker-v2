import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../onboarding/data/onboarding_repository.dart';
import 'settings_action_tile.dart';
import 'settings_section_card.dart';

class DangerZoneCard extends ConsumerWidget {
  const DangerZoneCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SettingsSectionCard(
      title: l10n.settingsDangerZoneTitle,
      child: SettingsActionTile(
        icon: Icons.restart_alt_rounded,
        title: l10n.resetOnboardingTitle,
        subtitle: l10n.resetOnboardingDescription,
        accent: tokens.dangerColor,
        onTap: () => _confirmReset(context, ref),
      ),
    );
  }

  void _confirmReset(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: tokens.bottomSheetBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.panelRadius),
          ),
          title: Text(
            l10n.settingsResetOnboardingConfirmTitle,
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          content: Text(
            l10n.settingsResetOnboardingConfirmMessage,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: AppLineHeights.normal,
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(ctx).pop(),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.pillRadius),
                ),
              ),
              child: Text(l10n.settingsCancel),
            ),
            const SizedBox(width: AppSpacing.xs),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: tokens.dangerColor,
                foregroundColor: colorScheme.onError,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.pillRadius),
                ),
              ),
              onPressed: () async {
                Navigator.of(ctx).pop();
                await ref.read(onboardingRepositoryProvider).reset();

                if (context.mounted) {
                  ScaffoldMessenger.of(context).clearSnackBars();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(l10n.resetOnboardingDone),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              child: Text(l10n.settingsReset),
            ),
          ],
        );
      },
    );
  }
}
