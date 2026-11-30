import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../day_planner/presentation/planner_visuals.dart';
import '../../domain/goal_templates.dart';
import '../goal_text.dart';
import 'goal_editor_sheet.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

/// Lists the ready-made goals. Picking one opens the goal editor filled
/// with it, where every part can still be changed or removed.
Future<void> showGoalTemplateSheet(BuildContext context) async {
  final template = await showAppBottomSheet<GoalTemplate>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => const _GoalTemplateSheet(),
  );
  if (template != null && context.mounted) {
    await showGoalEditorSheet(context, template: template);
  }
}

class _GoalTemplateSheet extends StatelessWidget {
  const _GoalTemplateSheet();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = l10n.localeName;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.goalsTemplateSheetTitle,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.goalsTemplateHint,
            style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final template in goalTemplates) ...[
            PremiumListCard(
              leading: Icon(
                plannerIcon(template.category.iconKey),
                color: plannerColor(template.category.colorKey, tokens),
              ),
              title: template.title(locale),
              subtitle: [
                defaultCategoryName(l10n, template.category),
                l10n.goalsTemplateSteps(
                  goalDigits(l10n, template.milestones.length),
                ),
                l10n.goalsTemplateDays(goalDigits(l10n, template.days)),
              ].join(' · '),
              onTap: () => Navigator.of(context).pop(template),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}
