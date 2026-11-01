import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/day_planner_repository.dart';
import '../../domain/day_plan.dart';
import '../../domain/plan_block_time.dart';
import '../../domain/plan_templates.dart';
import '../planner_visuals.dart';
import '../providers/day_planner_providers.dart';
import '../../../routine_times/domain/routine_time.dart';
import '../../../routine_times/routine_times_providers.dart';

/// Lets the user pick a ready-made day, untick what they don't need and add
/// the rest next to their own blocks. [day] is the day shown on the screen
/// (its prayer times are used for the times in the list).
Future<void> showPlanTemplateSheet(
  BuildContext context, {
  required DateTime day,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (_) => PlanTemplateSheet(day: day),
  );
}

class PlanTemplateSheet extends ConsumerStatefulWidget {
  const PlanTemplateSheet({required this.day, super.key});

  final DateTime day;

  @override
  ConsumerState<PlanTemplateSheet> createState() => _PlanTemplateSheetState();
}

class _PlanTemplateSheetState extends ConsumerState<PlanTemplateSheet> {
  PlanTemplate? _template;
  Set<int> _picked = {};
  bool _saving = false;

  void _open(PlanTemplate template) {
    final locale = AppLocalizations.of(context).localeName;
    final titles = <String>[
      for (final rule
          in ref.read(plannerRulesProvider).value ?? const <PlanBlockRule>[])
        rule.title,
    ];
    setState(() {
      _template = template;
      _picked = {
        for (var i = 0; i < template.blocks.length; i++)
          if (!planTemplateBlockExists(
            template.blocks[i],
            titles,
            locale,
            builtinKeysInRoutine: _builtinKeysInRoutine(
              ref.read(visibleRoutineTimesProvider).value,
            ),
          ))
            i,
      };
    });
  }

  Future<void> _add() async {
    final template = _template;
    if (template == null || _picked.isEmpty || _saving) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _saving = true);
    final picked = _picked.toList()..sort();
    final ids = await ref.read(dayPlannerRepositoryProvider).addTemplateBlocks([
      for (final i in picked) template.blocks[i],
    ], locale: l10n.localeName);
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          l10n.plannerTemplateAdded(
            AppTimeFormatter.localizeDigits('${ids.length}', l10n.localeName),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final template = _template;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: template == null
          ? _TemplateList(onPick: _open)
          : _TemplateReview(
              template: template,
              day: widget.day,
              picked: _picked,
              saving: _saving,
              onBack: () => setState(() => _template = null),
              onToggle: (index, value) => setState(() {
                if (value) {
                  _picked.add(index);
                } else {
                  _picked.remove(index);
                }
              }),
              onAdd: _add,
            ),
    );
  }
}

class _TemplateList extends StatelessWidget {
  const _TemplateList({required this.onPick});

  final ValueChanged<PlanTemplate> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = l10n.localeName;
    final accent = tokens.primaryAccent;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.plannerTemplatePickTitle,
          style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.plannerTemplatePickBody,
          style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final template in planTemplates) ...[
          PremiumCard(
            accent: accent,
            onTap: () => onPick(template),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                PremiumRoundIconBadge(
                  icon: plannerIcon(template.iconKey),
                  accent: accent,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        template.name(locale),
                        style: textTheme.titleSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        template.hint(locale),
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.plannerTemplateBlockCount(
                          AppTimeFormatter.localizeDigits(
                            '${template.blocks.length}',
                            locale,
                          ),
                        ),
                        style: textTheme.labelSmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _TemplateReview extends ConsumerWidget {
  const _TemplateReview({
    required this.template,
    required this.day,
    required this.picked,
    required this.saving,
    required this.onBack,
    required this.onToggle,
    required this.onAdd,
  });

  final PlanTemplate template;
  final DateTime day;
  final Set<int> picked;
  final bool saving;
  final VoidCallback onBack;
  final void Function(int index, bool value) onToggle;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = l10n.localeName;
    final next = DateTime(day.year, day.month, day.day + 1);
    final today =
        ref.watch(plannerPrayerDayProvider(day)).value?.minutes ??
        PrayerMinutes.fallback;
    final tomorrow =
        ref.watch(plannerPrayerDayProvider(next)).value?.minutes ?? today;
    final titles = <String>[
      for (final rule
          in ref.watch(plannerRulesProvider).value ?? const <PlanBlockRule>[])
        rule.title,
    ];
    final count = AppTimeFormatter.localizeDigits('${picked.length}', locale);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: saving ? null : onBack,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                template.name(locale),
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          l10n.plannerTemplateReviewBody,
          style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < template.blocks.length; i++)
          _TemplateBlockRow(
            block: template.blocks[i],
            span: resolvePlanBlockSpan(
              start: template.blocks[i].start,
              end: template.blocks[i].end,
              today: today,
              tomorrow: tomorrow,
            ),
            exists: planTemplateBlockExists(
              template.blocks[i],
              titles,
              locale,
              builtinKeysInRoutine: _builtinKeysInRoutine(
                ref.watch(visibleRoutineTimesProvider).value,
              ),
            ),
            selected: picked.contains(i),
            onChanged: saving ? null : (value) => onToggle(i, value),
          ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: saving ? null : Navigator.of(context).pop,
                child: Text(l10n.cancel),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: FilledButton(
                onPressed: saving || picked.isEmpty ? null : onAdd,
                child: Text(l10n.plannerTemplateAdd(count)),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TemplateBlockRow extends StatelessWidget {
  const _TemplateBlockRow({
    required this.block,
    required this.span,
    required this.exists,
    required this.selected,
    required this.onChanged,
  });

  final PlanTemplateBlock block;
  final PlanBlockSpan span;
  final bool exists;
  final bool selected;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final locale = l10n.localeName;
    final look = plannerCategoryLook(
      l10n,
      tokens,
      const [],
      block.category.key,
    );
    final range =
        '${plannerClock(span.start, locale)} – ${plannerClock(span.end, locale)}';
    final when = [
      plannerPointLabel(l10n, block.start),
      plannerPointLabel(l10n, block.end),
    ].join(' – ');
    final repeat = plannerRepeatLabel(l10n, block.repeat, (_) => '');

    return CheckboxListTile(
      value: selected,
      onChanged: switch (onChanged) {
        final onChanged? => (value) => onChanged(value ?? false),
        null => null,
      },
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      secondary: Icon(look.icon, color: look.color),
      title: Text(
        block.title(locale),
        style: textTheme.titleSmall?.copyWith(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        [
          '$range · $repeat',
          if (block.start.anchor.isPrayer || block.end.anchor.isPrayer) when,
          if (exists) l10n.plannerTemplateAlreadyAdded,
        ].join('\n'),
        style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
      ),
    );
  }
}

/// Built-in routine times the routine page lists (a template's block for
/// one of them is already there).
Set<String> _builtinKeysInRoutine(List<RoutineTime>? times) => {
  for (final time in times ?? const <RoutineTime>[])
    if (time.builtin case final slot?) slot.value,
};
