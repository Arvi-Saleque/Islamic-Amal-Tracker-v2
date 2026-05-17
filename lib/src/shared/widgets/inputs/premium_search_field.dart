import 'package:flutter/material.dart';
import 'premium_text_field.dart';

class PremiumSearchField extends StatelessWidget {
  const PremiumSearchField({
    required this.controller,
    required this.hintText,
    super.key,
    this.clearTooltip,
  });

  final TextEditingController controller;
  final String hintText;
  final String? clearTooltip;

  @override
  Widget build(BuildContext context) {
    return PremiumTextField(
      controller: controller,
      hintText: hintText,
      prefixIcon: Icons.search_rounded,
      textInputAction: TextInputAction.search,
      suffixIcon: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          if (value.text.isEmpty) return const SizedBox.shrink();
          return IconButton(
            tooltip: clearTooltip,
            onPressed: controller.clear,
            icon: const Icon(Icons.close_rounded),
          );
        },
      ),
    );
  }
}
