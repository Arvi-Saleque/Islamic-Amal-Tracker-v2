import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_number_formatter.dart';
import 'premium_text_field.dart';

class PremiumNumberField extends StatefulWidget {
  const PremiumNumberField({
    super.key,
    this.controller,
    this.labelText,
    this.hintText,
    this.errorText,
    this.validator,
    this.allowDecimal = false,
    this.textInputAction,
    this.autofocus = false,
    this.onChanged,
  });

  final TextEditingController? controller;
  final String? labelText;
  final String? hintText;
  final String? errorText;
  final FormFieldValidator<String>? validator;
  final bool allowDecimal;
  final TextInputAction? textInputAction;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  @override
  State<PremiumNumberField> createState() => _PremiumNumberFieldState();
}

class _PremiumNumberFieldState extends State<PremiumNumberField> {
  late TextEditingController _canonicalController;
  late final TextEditingController _displayController;

  bool _ownsCanonicalController = false;
  bool _isSynchronizing = false;
  String _localeName = '';

  @override
  void initState() {
    super.initState();

    _displayController = TextEditingController();
    _attachCanonicalController(widget.controller);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final localeName = AppLocalizations.of(context).localeName;

    if (_localeName != localeName) {
      _localeName = localeName;
      _syncDisplayFromCanonical();
    }
  }

  @override
  void didUpdateWidget(covariant PremiumNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      _detachCanonicalController();
      _attachCanonicalController(widget.controller);
      _syncDisplayFromCanonical();
    }
  }

  void _attachCanonicalController(TextEditingController? controller) {
    _ownsCanonicalController = controller == null;
    _canonicalController = controller ?? TextEditingController();
    _canonicalController.addListener(_handleCanonicalControllerChanged);
  }

  void _detachCanonicalController() {
    _canonicalController.removeListener(_handleCanonicalControllerChanged);

    if (_ownsCanonicalController) {
      _canonicalController.dispose();
    }
  }

  void _handleCanonicalControllerChanged() {
    if (_isSynchronizing) {
      return;
    }

    _syncDisplayFromCanonical();
  }

  void _syncDisplayFromCanonical() {
    if (_localeName.isEmpty) {
      return;
    }

    final normalizedText = AppNumberFormatter.normalizeDigits(
      _canonicalController.text,
    );

    final localizedText = AppNumberFormatter.localizeDigits(
      normalizedText,
      _localeName,
    );

    _isSynchronizing = true;

    try {
      if (_canonicalController.text != normalizedText) {
        _canonicalController.value = TextEditingValue(
          text: normalizedText,
          selection: _mapSelection(
            _canonicalController.selection,
            normalizedText.length,
          ),
        );
      }

      if (_displayController.text != localizedText) {
        _displayController.value = TextEditingValue(
          text: localizedText,
          selection: _mapSelection(
            _canonicalController.selection,
            localizedText.length,
          ),
        );
      }
    } finally {
      _isSynchronizing = false;
    }
  }

  void _handleDisplayChanged(String displayText) {
    if (_isSynchronizing) {
      return;
    }

    final normalizedText = AppNumberFormatter.normalizeDigits(displayText);
    final localizedText = AppNumberFormatter.localizeDigits(
      normalizedText,
      _localeName,
    );

    final displaySelection = _displayController.selection;

    _isSynchronizing = true;

    try {
      _canonicalController.value = TextEditingValue(
        text: normalizedText,
        selection: _mapSelection(displaySelection, normalizedText.length),
      );

      if (displayText != localizedText) {
        _displayController.value = TextEditingValue(
          text: localizedText,
          selection: _mapSelection(displaySelection, localizedText.length),
        );
      }
    } finally {
      _isSynchronizing = false;
    }

    widget.onChanged?.call(normalizedText);
  }

  TextSelection _mapSelection(TextSelection selection, int textLength) {
    if (!selection.isValid) {
      return TextSelection.collapsed(offset: textLength);
    }

    final baseOffset = selection.baseOffset.clamp(0, textLength);
    final extentOffset = selection.extentOffset.clamp(0, textLength);

    return TextSelection(
      baseOffset: baseOffset,
      extentOffset: extentOffset,
      affinity: selection.affinity,
      isDirectional: selection.isDirectional,
    );
  }

  @override
  void dispose() {
    _detachCanonicalController();
    _displayController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final validator = widget.validator;

    return PremiumTextField(
      controller: _displayController,
      labelText: widget.labelText,
      hintText: widget.hintText,
      errorText: widget.errorText,
      validator: validator == null
          ? null
          : (value) {
              final normalizedValue = value == null
                  ? null
                  : AppNumberFormatter.normalizeDigits(value);

              return validator(normalizedValue);
            },
      autofocus: widget.autofocus,
      onChanged: _handleDisplayChanged,
      textInputAction: widget.textInputAction,
      keyboardType: widget.allowDecimal
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.number,
      inputFormatters: <TextInputFormatter>[
        FilteringTextInputFormatter.allow(
          widget.allowDecimal
              ? RegExp(r'[0-9০-৯٠-٩۰-۹.]')
              : RegExp(r'[0-9০-৯٠-٩۰-۹]'),
        ),
      ],
    );
  }
}
