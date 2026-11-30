import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../../routine_times/data/routine_amal_set.dart';
import 'arabic_name.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

/// One row of [showPresetPickSheet]: a preset item and where it stands for
/// the user (not there, there without some of its times, there).
class PresetPickRow {
  const PresetPickRow({
    required this.title,
    required this.subtitle,
    required this.iconKey,
    required this.state,
  });

  final String title;

  /// Under the title for an item that is not there yet (its category).
  final String subtitle;
  final String iconKey;
  final RoutineAmalState state;
}

/// The same pick sheet on every page that has presets (Amal, Dhikr,
/// Reading; the user's request 2026-11-20): each item of a pack with a
/// tick. An item the user has shows "already added" and can't be picked;
/// one they have without some of its times shows "already there · times
/// will be added" and is picked. [onApply] gets the picked rows' indexes.
Future<void> showPresetPickSheet({
  required BuildContext context,
  required String title,
  required List<PresetPickRow> rows,
  required Future<void> Function(List<int> picked) onApply,
}) {
  return showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    builder: (context) =>
        _PresetPickSheet(title: title, rows: rows, onApply: onApply),
  );
}

class _PresetPickSheet extends StatefulWidget {
  const _PresetPickSheet({
    required this.title,
    required this.rows,
    required this.onApply,
  });

  final String title;
  final List<PresetPickRow> rows;
  final Future<void> Function(List<int> picked) onApply;

  @override
  State<_PresetPickSheet> createState() => _PresetPickSheetState();
}

class _PresetPickSheetState extends State<_PresetPickSheet> {
  late final Set<int> _picked = {
    for (var i = 0; i < widget.rows.length; i++)
      if (widget.rows[i].state != RoutineAmalState.present) i,
  };
  bool _saving = false;

  Future<void> _apply() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _saving = true);
    try {
      await widget.onApply(_picked.toList()..sort());
      if (!mounted) return;
      navigator.pop();
    } catch (error) {
      messenger?.showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final onAccent = Theme.of(context).colorScheme.onPrimary;
    final allThere = widget.rows.every(
      (row) => row.state == RoutineAmalState.present,
    );

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.selectItemsToAdd,
            style: textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (var i = 0; i < widget.rows.length; i++) ...[
                    _PresetPickTile(
                      row: widget.rows[i],
                      picked: _picked.contains(i),
                      onTap: _saving
                          ? null
                          : () => setState(() {
                              if (!_picked.remove(i)) _picked.add(i);
                            }),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.pillRadius),
                    ),
                  ),
                  child: Text(l10n.cancel),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton(
                  onPressed: _saving || _picked.isEmpty ? null : _apply,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.pillRadius),
                    ),
                    backgroundColor: tokens.primaryAccent,
                    foregroundColor: onAccent,
                  ),
                  child: _saving
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: onAccent,
                          ),
                        )
                      : Text(
                          allThere
                              ? l10n.presetAllAlreadyAdded
                              : l10n.plannerTemplateAddAll(
                                  AppTimeFormatter.localizeDigits(
                                    '${_picked.length}',
                                    l10n.localeName,
                                  ),
                                ),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PresetPickTile extends StatelessWidget {
  const _PresetPickTile({
    required this.row,
    required this.picked,
    required this.onTap,
  });

  final PresetPickRow row;
  final bool picked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final there = row.state == RoutineAmalState.present;
    final on = picked && !there;
    final subtitle = switch (row.state) {
      RoutineAmalState.present => l10n.alreadyAdded,
      RoutineAmalState.missingTimes => l10n.plannerTemplateAmalAddTimes,
      RoutineAmalState.missing => row.subtitle,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: there ? null : onTap,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: there
                ? tokens.cardBackground.withValues(alpha: 0.5)
                : on
                ? tokens.primaryAccent.withValues(alpha: 0.08)
                : tokens.cardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(
              color: on ? tokens.primaryAccent : tokens.borderColor,
              width: on ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              PremiumRoundIconBadge(
                icon: presetIconData(row.iconKey),
                accent: there
                    ? tokens.textMuted
                    : on
                    ? tokens.primaryAccent
                    : tokens.textSecondary,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ArabicAwareName(
                      row.title,
                      enlargeOnTap: false,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        color: there ? tokens.textMuted : tokens.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: there ? tokens.textMuted : tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                there || on ? Icons.check_circle : Icons.radio_button_unchecked,
                color: there
                    ? tokens.textMuted
                    : on
                    ? tokens.primaryAccent
                    : tokens.borderColor,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The icon of a preset's `iconKey`.
IconData presetIconData(String iconKey) => switch (iconKey) {
  'menu_book' => Icons.menu_book_rounded,
  'checklist' => Icons.checklist_rounded,
  'repeat' => Icons.repeat_rounded,
  'favorite' => Icons.favorite_rounded,
  'fingerprint' => Icons.fingerprint_rounded,
  'auto_awesome' => Icons.auto_awesome_rounded,
  _ => Icons.star_rounded,
};
