import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import 'settings_action_tile.dart';
import 'settings_section_card.dart';

class AppGuideSettingsCard extends ConsumerWidget {
  const AppGuideSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return SettingsSectionCard(
      title: l10n.settingsAppGuideTitle,
      description: l10n.settingsAppGuideSubtitle,
      child: Column(
        children: [
          SettingsActionTile(
            icon: Icons.replay_rounded,
            title: l10n.settingsReplayHomeGuide,
            subtitle: '',
            accent: tokens.primaryAccent,
            onTap: () async {
              await ref
                  .read(showcaseTourControllerProvider)
                  .resetTour(ShowcaseTourId.home);
              ref
                  .read(pendingShowcaseReplayProvider.notifier)
                  .queueReplay(ShowcaseTourId.home);

              if (context.mounted) {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.settingsHomeGuideReplayQueued),
                    behavior: SnackBarBehavior.floating,
                  ),
                );

                context.go('/');
              }
            },
          ),
          const Divider(height: 1),
          SettingsActionTile(
            icon: Icons.replay_rounded,
            title: l10n.settingsReplayPrayerGuide,
            subtitle: '',
            accent: tokens.prayer,
            onTap: () async {
              await ref
                  .read(showcaseTourControllerProvider)
                  .resetTour(ShowcaseTourId.prayer);
              ref
                  .read(pendingShowcaseReplayProvider.notifier)
                  .queueReplay(ShowcaseTourId.prayer);

              if (context.mounted) {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.settingsPrayerGuideReplayQueued),
                    behavior: SnackBarBehavior.floating,
                  ),
                );

                context.go('/prayer');
              }
            },
          ),
          const Divider(height: 1),
          SettingsActionTile(
            icon: Icons.replay_rounded,
            title: l10n.settingsReplayAmalGuide,
            subtitle: '',
            accent: tokens.amal,
            onTap: () async {
              await ref
                  .read(showcaseTourControllerProvider)
                  .resetTour(ShowcaseTourId.amal);
              ref
                  .read(pendingShowcaseReplayProvider.notifier)
                  .queueReplay(ShowcaseTourId.amal);

              if (context.mounted) {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.settingsAmalGuideReplayQueued),
                    behavior: SnackBarBehavior.floating,
                  ),
                );

                context.go('/amal');
              }
            },
          ),
          SettingsActionTile(
            icon: Icons.replay_rounded,
            title: l10n.settingsReplayDhikrGuide,
            subtitle: '',
            accent: tokens.dhikrAccent,
            onTap: () async {
              await ref
                  .read(showcaseTourControllerProvider)
                  .resetTour(ShowcaseTourId.dhikr);
              ref
                  .read(pendingShowcaseReplayProvider.notifier)
                  .queueReplay(ShowcaseTourId.dhikr);

              if (context.mounted) {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.settingsDhikrGuideReplayQueued),
                    behavior: SnackBarBehavior.floating,
                  ),
                );

                context.go('/dhikr');
              }
            },
          ),
          const Divider(height: 1),
          SettingsActionTile(
            icon: Icons.replay_rounded,
            title: l10n.settingsReplayReadingGuide,
            subtitle: '',
            accent: tokens.readingAccent,
            onTap: () async {
              await ref
                  .read(showcaseTourControllerProvider)
                  .resetTour(ShowcaseTourId.reading);
              ref
                  .read(pendingShowcaseReplayProvider.notifier)
                  .queueReplay(ShowcaseTourId.reading);

              if (context.mounted) {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.settingsReadingGuideReplayQueued),
                    behavior: SnackBarBehavior.floating,
                  ),
                );

                context.go('/reading');
              }
            },
          ),
          const Divider(height: 1),
          SettingsActionTile(
            icon: Icons.replay_rounded,
            title: l10n.settingsReplayDuaGuide,
            subtitle: '',
            accent: tokens.duaAccent,
            onTap: () async {
              await ref
                  .read(showcaseTourControllerProvider)
                  .resetTour(ShowcaseTourId.dua);
              ref
                  .read(pendingShowcaseReplayProvider.notifier)
                  .queueReplay(ShowcaseTourId.dua);

              if (context.mounted) {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.settingsDuaGuideReplayQueued),
                    behavior: SnackBarBehavior.floating,
                  ),
                );

                context.go('/dua');
              }
            },
          ),
          const Divider(height: 1),
          SettingsActionTile(
            icon: Icons.replay_rounded,
            title: l10n.settingsReplayRemindersGuide,
            subtitle: '',
            accent: tokens.settingsAccent,
            onTap: () async {
              await ref
                  .read(showcaseTourControllerProvider)
                  .resetTour(ShowcaseTourId.reminders);
              ref
                  .read(pendingShowcaseReplayProvider.notifier)
                  .queueReplay(ShowcaseTourId.reminders);

              if (context.mounted) {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.settingsRemindersGuideReplayQueued),
                    behavior: SnackBarBehavior.floating,
                  ),
                );

                context.go('/reminders');
              }
            },
          ),
          const Divider(height: 1),
          SettingsActionTile(
            icon: Icons.replay_rounded,
            title: l10n.settingsReplayStatsGuide,
            subtitle: '',
            accent: tokens.reportsAccent,
            onTap: () async {
              await ref
                  .read(showcaseTourControllerProvider)
                  .resetTour(ShowcaseTourId.stats);
              ref
                  .read(pendingShowcaseReplayProvider.notifier)
                  .queueReplay(ShowcaseTourId.stats);

              if (context.mounted) {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.settingsStatsGuideReplayQueued),
                    behavior: SnackBarBehavior.floating,
                  ),
                );

                context.go('/stats');
              }
            },
          ),
          const Divider(height: 1),
          SettingsActionTile(
            icon: Icons.replay_rounded,
            title: l10n.settingsReplaySettingsGuide,
            subtitle: '',
            accent: tokens.settingsAccent,
            onTap: () async {
              await ref
                  .read(showcaseTourControllerProvider)
                  .resetTour(ShowcaseTourId.settings);
              ref
                  .read(pendingShowcaseReplayProvider.notifier)
                  .queueReplay(ShowcaseTourId.settings);

              if (context.mounted) {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.settingsSettingsGuideReplayQueued),
                    behavior: SnackBarBehavior.floating,
                  ),
                );

                context.go('/settings');
              }
            },
          ),
          const Divider(height: 1),
          SettingsActionTile(
            icon: Icons.refresh_rounded,
            title: l10n.settingsResetAllGuides,
            subtitle: '',
            accent: tokens.dangerColor,
            onTap: () async {
              await ref.read(showcaseTourControllerProvider).resetAllTours();
              ref
                  .read(pendingShowcaseReplayProvider.notifier)
                  .queueReplay(null);

              if (context.mounted) {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n.settingsGuidesResetMessage),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
