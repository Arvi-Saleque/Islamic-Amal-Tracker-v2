import 'package:flutter/material.dart';

class PremiumDropdownField<T> extends StatelessWidget {
  const PremiumDropdownField({
    required this.items,
    required this.itemLabelBuilder,
    required this.onChanged,
    super.key,
    this.value,
    this.labelText,
    this.validator,
    this.menuMaxHeight = 250.0,
  });

  final List<T> items;
  final String Function(T item) itemLabelBuilder;
  final ValueChanged<T?>? onChanged;
  final T? value;
  final String? labelText;
  final FormFieldValidator<T>? validator;
  final double? menuMaxHeight;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      decoration: InputDecoration(labelText: labelText),
      validator: validator,
      menuMaxHeight: menuMaxHeight,
      items: [
        for (final item in items)
          DropdownMenuItem<T>(value: item, child: Text(itemLabelBuilder(item))),
      ],
      onChanged: onChanged,
    );
  }
}
