import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../onboarding/data/onboarding_repository.dart';
import '../../../onboarding/presentation/providers/onboarding_controller.dart';
import 'settings_action_tile.dart';
import 'settings_section_card.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class ReplayOnboardingCard extends ConsumerStatefulWidget {
  const ReplayOnboardingCard({super.key});

  @override
  ConsumerState<ReplayOnboardingCard> createState() =>
      _ReplayOnboardingCardState();
}

class _ReplayOnboardingCardState extends ConsumerState<ReplayOnboardingCard> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SettingsSectionCard(
      title: l10n.replayOnboardingTitle,
      child: SettingsActionTile(
        icon: Icons.replay_rounded,
        title: l10n.replayOnboardingTitle,
        subtitle: l10n.replayOnboardingDesc,
        accent: tokens.primaryAccent,
        onTap: () {
          if (!_isLoading) {
            _confirmReplay(context);
          }
        },
      ),
    );
  }

  Future<void> _confirmReplay(BuildContext context) async {
    final l10n = AppLocalizations.of(context);

    final confirm = await showPremiumConfirmDialog(
      context: context,
      title: l10n.replayOnboardingConfirmTitle,
      content: l10n.replayOnboardingConfirmBody,
      cancelText: l10n.cancel,
      confirmText: l10n.replayOnboardingConfirmAction,
      isDanger: false,
    );

    if (confirm != true || !context.mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Reset the form first. It will rebuild in replay mode after the
      // durable replay flag becomes active.
      ref.invalidate(onboardingControllerProvider);

      await ref.read(onboardingReplayActiveProvider.notifier).setActive(true);
    } catch (_) {
      if (context.mounted) {
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.replayOnboardingError),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}
