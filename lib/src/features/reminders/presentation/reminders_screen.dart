import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../data/reminder_repository.dart';
import 'reminder_sheet.dart';

final _allRemindersProvider = StreamProvider<List<ReminderRule>>((ref) {
  return ref.watch(reminderRepositoryProvider).watchEnabledRules();
});

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final rules = ref.watch(_allRemindersProvider);

    return PremiumPageScaffold(
      header: PremiumScreenHeader(
        title: l10n.reminders,
        subtitle: l10n.remindersSubtitle,
        icon: Icons.notifications_rounded,
        accent: tokens.settingsAccent,
      ),
      children: [
        rules.when(
          loading: () =>
              PremiumLoadingCard(accentColor: tokens.settingsAccent),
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
            return _RemindersList(rules: items);
          },
        ),
      ],
    );
  }
}

class _RemindersList extends ConsumerWidget {
  const _RemindersList({required this.rules});

  final List<ReminderRule> rules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;

    return PremiumCard(
      child: Column(
        children: [
          for (int i = 0; i < rules.length; i++) ...[
            _ReminderTile(rule: rules[i]),
            if (i < rules.length - 1)
              Divider(height: 1, color: tokens.dividerColor),
          ],
        ],
      ),
    );
  }
}

class _ReminderTile extends StatelessWidget {
  const _ReminderTile({required this.rule});

  final ReminderRule rule;

  ReminderTargetType get _targetType {
    return ReminderTargetType.values.firstWhere(
      (e) => e.value == rule.targetType,
      orElse: () => ReminderTargetType.trackerItem,
    );
  }

  Color _accentFor(AppThemeTokens tokens) {
    return switch (_targetType) {
      ReminderTargetType.trackerItem => tokens.amal,
      ReminderTargetType.duaEntry => tokens.dua,
      ReminderTargetType.prayer => tokens.prayer,
    };
  }

  IconData get _icon {
    return switch (_targetType) {
      ReminderTargetType.trackerItem => Icons.checklist_rounded,
      ReminderTargetType.duaEntry => Icons.menu_book_rounded,
      ReminderTargetType.prayer => Icons.mosque_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = _accentFor(tokens);
    final summary = reminderSummary(context, rule);

    return InkWell(
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      onTap: () => _openSheet(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_icon, color: accent, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rule.title,
                    style: textTheme.bodyMedium?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (summary.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      summary,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: tokens.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  void _openSheet(BuildContext context) {
    final tokens = context.tokens;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bottomSheetBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.panelRadius),
        ),
      ),
      builder: (_) => ReminderSheet(
        targetType: _targetType,
        targetId: rule.targetId,
        title: rule.title,
        accentColor: _accentFor(tokens),
        icon: _icon,
        reminder: rule,
      ),
    );
  }
}
