import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/reminders_providers.dart';
import 'widgets/reminders_list.dart';

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final rules = ref.watch(allRemindersProvider);

    return PremiumPageScaffold(
      header: PremiumScreenHeader(
        title: l10n.reminders,
        subtitle: l10n.remindersSubtitle,
        icon: Icons.notifications_rounded,
        accent: tokens.settingsAccent,
      ),
      children: [
        rules.when(
          loading: () => PremiumLoadingCard(accentColor: tokens.settingsAccent),
          error: (e, _) => PremiumErrorCard(message: e.toString()),
          data: (items) {
            if (items.isEmpty) {
              return PremiumEmptyState(
                icon: Icons.notifications_none_outlined,
                title: l10n.noRemindersYet,
                body: l10n.noRemindersDescription,
                accentColor: tokens.settingsAccent,
              );
            }
            return RemindersList(rules: items);
          },
        ),
      ],
    );
  }
}
