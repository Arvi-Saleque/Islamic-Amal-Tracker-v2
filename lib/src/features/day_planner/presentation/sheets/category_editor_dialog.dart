import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/day_planner_repository.dart';
import '../../domain/life_category.dart';
import '../planner_visuals.dart';

/// Adds a user category ([existing] null) or edits one. Returns the
/// category id when saved.
Future<String?> showPlannerCategoryEditor(
  BuildContext context, {
  LifeCategory? existing,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _CategoryEditorDialog(existing: existing),
  );
}

class _CategoryEditorDialog extends ConsumerStatefulWidget {
  const _CategoryEditorDialog({this.existing});

  final LifeCategory? existing;

  @override
  ConsumerState<_CategoryEditorDialog> createState() =>
      _CategoryEditorDialogState();
}

class _CategoryEditorDialogState extends ConsumerState<_CategoryEditorDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.existing?.name ?? '',
  );
  late String _icon = widget.existing?.iconKey ?? lifeCategoryIconKeys[8];
  late String _color = widget.existing?.colorKey ?? lifeCategoryColorKeys[0];
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty || _saving) return;
    setState(() => _saving = true);
    final repository = ref.read(dayPlannerRepositoryProvider);
    final existing = widget.existing;
    final String id;
    if (existing == null) {
      id = await repository.addCategory(
        name: name,
        iconKey: _icon,
        colorKey: _color,
      );
    } else {
      id = existing.id;
      await repository.updateCategory(
        id,
        name: name,
        iconKey: _icon,
        colorKey: _color,
      );
    }
    if (mounted) Navigator.of(context).pop(id);
  }

  Future<void> _remove() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showPremiumConfirmDialog(
      context: context,
      title: l10n.plannerRemoveCategory,
      content: l10n.plannerRemoveCategoryBody,
      cancelText: l10n.cancel,
      confirmText: l10n.plannerRemoveCategory,
    );
    if (confirmed != true || !mounted) return;
    await ref
        .read(dayPlannerRepositoryProvider)
        .archiveCategory(widget.existing!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final accent = plannerColor(_color, tokens);

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(
        text,
        style: textTheme.labelLarge?.copyWith(color: tokens.textSecondary),
      ),
    );

    return AlertDialog(
      backgroundColor: tokens.elevatedCardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
      ),
      title: Text(
        widget.existing == null
            ? l10n.plannerNewCategory
            : l10n.plannerEditCategory,
        style: TextStyle(
          color: tokens.textPrimary,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PremiumTextField(
              controller: _name,
              labelText: l10n.plannerCategoryName,
              autofocus: widget.existing == null,
              onChanged: (_) => setState(() {}),
            ),
            label(l10n.plannerCategoryIcon),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final key in lifeCategoryIconKeys)
                  _ChoiceCircle(
                    selected: key == _icon,
                    color: accent,
                    onTap: () => setState(() => _icon = key),
                    child: Icon(
                      plannerIcon(key),
                      size: 20,
                      color: key == _icon ? tokens.textInverse : accent,
                    ),
                  ),
              ],
            ),
            label(l10n.plannerCategoryColor),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final key in lifeCategoryColorKeys)
                  _ChoiceCircle(
                    selected: key == _color,
                    color: plannerColor(key, tokens),
                    filled: true,
                    onTap: () => setState(() => _color = key),
                    child: key == _color
                        ? Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: tokens.textInverse,
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        if (widget.existing != null)
          TextButton(
            onPressed: _saving ? null : _remove,
            child: Text(
              l10n.plannerRemoveCategory,
              style: TextStyle(color: tokens.dangerColor),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _name.text.trim().isEmpty || _saving ? null : _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

class _ChoiceCircle extends StatelessWidget {
  const _ChoiceCircle({
    required this.selected,
    required this.color,
    required this.onTap,
    required this.child,
    this.filled = false,
  });

  final bool selected;
  final Color color;
  final VoidCallback onTap;
  final Widget child;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled || selected ? color : color.withValues(alpha: 0.12),
          border: Border.all(
            color: selected ? color : Colors.transparent,
            width: 2,
          ),
        ),
        child: child,
      ),
    );
  }
}
