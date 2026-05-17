import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'premium_text_field.dart';

class PremiumNumberField extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return PremiumTextField(
      controller: controller,
      labelText: labelText,
      hintText: hintText,
      errorText: errorText,
      validator: validator,
      autofocus: autofocus,
      onChanged: onChanged,
      textInputAction: textInputAction,
      keyboardType: allowDecimal
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.number,
      inputFormatters: [
        if (allowDecimal)
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
        else
          FilteringTextInputFormatter.digitsOnly,
      ],
    );
  }
}
