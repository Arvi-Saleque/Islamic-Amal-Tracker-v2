import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../onboarding/data/onboarding_repository.dart';
import 'settings_action_tile.dart';
import 'settings_section_card.dart';
import '../../../../shared/widgets/premium_widgets.dart';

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

  void _confirmReset(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);

    final confirm = await showPremiumConfirmDialog(
      context: context,
      title: l10n.settingsResetOnboardingConfirmTitle,
      content: l10n.settingsResetOnboardingConfirmMessage,
      cancelText: l10n.settingsCancel,
      confirmText: l10n.settingsReset,
      isDanger: true,
    );

    if (confirm == true) {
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
    }
  }
}
