import 'package:flutter/material.dart';

import '../../../../shared/widgets/premium_widgets.dart';

class OnboardingPrimaryButton extends StatelessWidget {
  const OnboardingPrimaryButton({
    required this.label,
    required this.onPressed,
    required this.accent,
    super.key,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color accent;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: PremiumPillButton(
        label: label,
        onPressed: onPressed ?? () {},
        accentColor: accent,
        trailingIcon: icon,
      ),
    );
  }
}
