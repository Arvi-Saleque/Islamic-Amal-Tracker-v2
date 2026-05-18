import 'package:flutter/material.dart';

import 'onboarding_info_card.dart';

class OnboardingPermissionCard extends StatelessWidget {
  const OnboardingPermissionCard({
    required this.title,
    required this.description,
    required this.accent,
    super.key,
  });

  final String title;
  final String description;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return OnboardingInfoCard(
      icon: Icons.privacy_tip_outlined,
      title: title,
      description: description,
      accent: accent,
    );
  }
}
