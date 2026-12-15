import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../reminder_sheet.dart';
import 'reminder_schedule_helpers.dart';

class CoreReminderGroupSheet extends ConsumerWidget {
  final String groupName;
  final List<ReminderRule> rules;
  final Color accentColor;

  const CoreReminderGroupSheet({
    super.key,
    required this.groupName,
    required this.rules,
    required this.accentColor,
  });

  IconData _getIcon(String targetType) {
    if (targetType == 'prayer') return Icons.mosque_rounded;
    if (targetType == 'azkar') return Icons.mediation_rounded;
    if (targetType == 'amal') return Icons.nightlight_round;
    return Icons.notifications_active_rounded;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: tokens.pageBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ]),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.textMuted.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.arrow_back_rounded,
                      color: tokens.textSecondary,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      l10n.step2SelectTarget,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.close_rounded,
                      color: tokens.textSecondary,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                itemCount: rules.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final rule = rules[index];
                  final icon = _getIcon(rule.targetType);
                  final targetTypeEnum = ReminderTargetType.values.firstWhere(
                    (e) => e.value == rule.targetType,
                    orElse: () => ReminderTargetType.custom,
                  );
                  return InkWell(
                    onTap: () {
                      Navigator.pop(context);
                      showDialog<void>(
                        context: context,
                        barrierDismissible: true,
                        builder: (_) => ReminderSheet(
                          targetType: targetTypeEnum,
                          targetId: rule.targetId,
                          title: rule.title,
                          accentColor: accentColor,
                          icon: icon,
                          note: rule.note,
                          categoryId: rule.categoryId,
                          reminder: rule,
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: tokens.cardBackground,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(icon, color: accentColor, size: 24),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              getLocalizedReminderTitle(
                                context,
                                rule.titleKey,
                                rule.title,
                              ),
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: tokens.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
