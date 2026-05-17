import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../models/daily_amal_preset_pack.dart';

class DailyAmalPresetPackCard extends StatelessWidget {
  const DailyAmalPresetPackCard({
    required this.pack,
    required this.onTap,
    super.key,
  });

  final DailyAmalPresetPack pack;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PremiumActionCard(
      icon: Icons.auto_awesome_rounded,
      title: pack.title,
      subtitle: pack.description,
      accent: context.tokens.amal,
      onTap: onTap,
    );
  }
}
