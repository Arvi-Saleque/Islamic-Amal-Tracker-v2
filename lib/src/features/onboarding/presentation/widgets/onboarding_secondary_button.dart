import 'package:flutter/material.dart';

class OnboardingSecondaryButton extends StatelessWidget {
  const OnboardingSecondaryButton({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(onPressed: onPressed, child: Text(label));
  }
}
