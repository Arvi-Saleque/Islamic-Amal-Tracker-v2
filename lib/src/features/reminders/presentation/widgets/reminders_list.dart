import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../reminder_sheet.dart';

class RemindersList extends ConsumerWidget {
  const RemindersList({required this.rules, super.key});

  final List<ReminderRule> rules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        for (int i = 0; i < rules.length; i++) ...[
          _PremiumReminderCard(rule: rules[i]),
          if (i < rules.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _PremiumReminderCard extends StatelessWidget {
  const _PremiumReminderCard({required this.rule});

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

  String _targetLabel() {
    return switch (_targetType) {
      ReminderTargetType.trackerItem => 'Tracker',
      ReminderTargetType.duaEntry => 'Dua',
      ReminderTargetType.prayer => 'Prayer',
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

    return PremiumCard(
      accent: accent,
      onTap: () => _openSheet(context),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumRoundIconBadge(icon: _icon, accent: accent),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        rule.title,
                        style: textTheme.titleMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _targetLabel(),
                        style: TextStyle(
                          color: accent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                if (summary.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.schedule_rounded,
                        size: 14,
                        color: tokens.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          summary,
                          style: textTheme.bodySmall?.copyWith(
                            color: tokens.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Align(
            alignment: Alignment.centerRight,
            child: Icon(Icons.edit_outlined, color: tokens.textMuted, size: 20),
          ),
        ],
      ),
    );
  }

  void _openSheet(BuildContext context) {
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ReminderSheet(
        targetType: _targetType,
        targetId: rule.targetId,
        title: rule.title,
        accentColor: _accentFor(context.tokens),
        icon: _icon,
        reminder: rule,
      ),
    );
  }
}
