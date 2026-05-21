import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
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
  bool _isValid = true;

  @override
  void initState() {
    super.initState();
    // Validate initial value
    _validate(widget.controller.text);
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    _validate(widget.controller.text);
  }

  void _validate(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      if (widget.nullable || widget.allowEmpty) {
        if (_error != null || !_isValid) {
          setState(() {
            _error = null;
            _isValid = true;
          });
        }
        return;
      }
      if (_error != widget.errorText || _isValid) {
        setState(() {
          _error = widget.errorText;
          _isValid = false;
        });
      }
      return;
    }

    final value = int.tryParse(trimmed);
    if (value == null || value < 0) {
      if (_error != widget.errorText || _isValid) {
        setState(() {
          _error = widget.errorText;
          _isValid = false;
        });
      }
    } else {
      if (_error != null || !_isValid) {
        setState(() {
          _error = null;
          _isValid = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return AlertDialog(
      backgroundColor: tokens.cardBackground,
      surfaceTintColor: Colors.transparent,
      title: Text(
        widget.title,
        style: TextStyle(
          color: tokens.textPrimary,
          fontWeight: FontWeight.bold,
        ),
      ),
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
          child: Text(
            l10n.cancel,
            style: TextStyle(color: tokens.textSecondary),
          ),
        ),
        FilledButton(
          onPressed: _isValid ? _submit : null,
          style: FilledButton.styleFrom(
            backgroundColor: tokens.primaryAccent,
            foregroundColor: tokens.textInverse,
            disabledBackgroundColor: tokens.cardBackgroundSoft,
            disabledForegroundColor: tokens.textMuted,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(tokens.pillRadius),
            ),
          ),
          child: Text(
            l10n.save,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  void _submit() {
    if (!_isValid) return;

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
