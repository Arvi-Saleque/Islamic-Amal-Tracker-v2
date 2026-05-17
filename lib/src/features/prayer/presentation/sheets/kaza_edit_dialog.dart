import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class KazaEditDialog extends StatefulWidget {
  const KazaEditDialog({
    required this.title,
    required this.label,
    required this.hint,
    required this.errorText,
    required this.allowEmpty,
    required this.controller,
    this.nullable = false,
    super.key,
  });

  final String title;
  final String label;
  final String hint;
  final String errorText;
  final bool allowEmpty;
  final TextEditingController controller;
  final bool nullable;

  @override
  State<KazaEditDialog> createState() => _KazaEditDialogState();
}

class _KazaEditDialogState extends State<KazaEditDialog> {
  String? _error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return AlertDialog(
      backgroundColor: colorScheme.surface,
      title: Text(widget.title),
      content: PremiumNumberField(
        controller: widget.controller,
        labelText: widget.label,
        hintText: widget.hint,
        errorText: _error,
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }

  void _submit() {
    final text = widget.controller.text.trim();
    if (text.isEmpty && widget.nullable) {
      Navigator.of(context).pop<int?>(null);
      return;
    }
    final value = int.tryParse(text);
    if (value == null || (!widget.allowEmpty && value < 0)) {
      setState(() => _error = widget.errorText);
      return;
    }
    Navigator.of(context).pop<int>(value);
  }
}
