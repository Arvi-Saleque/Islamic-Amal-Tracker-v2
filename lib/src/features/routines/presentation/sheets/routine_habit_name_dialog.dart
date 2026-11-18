import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

/// Asks for a habit's name ([initial] when renaming). Returns the trimmed
/// name, or null when cancelled or left empty.
Future<String?> showRoutineHabitNameDialog(
  BuildContext context, {
  required String title,
  String initial = '',
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _HabitNameDialog(title: title, initial: initial),
  );
}

class _HabitNameDialog extends StatefulWidget {
  const _HabitNameDialog({required this.title, required this.initial});

  final String title;
  final String initial;

  @override
  State<_HabitNameDialog> createState() => _HabitNameDialogState();
}

class _HabitNameDialogState extends State<_HabitNameDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    return AlertDialog(
      backgroundColor: tokens.elevatedCardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
      ),
      title: Text(
        widget.title,
        style: TextStyle(
          color: tokens.textPrimary,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: PremiumTextField(
        controller: _name,
        labelText: l10n.routineHabitName,
        hintText: l10n.routineNewHabitHint,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() {}),
        onFieldSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _name.text.trim().isEmpty ? null : _save,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
