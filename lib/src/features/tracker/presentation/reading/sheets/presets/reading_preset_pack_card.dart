import 'package:flutter/material.dart';

import '../../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../../shared/widgets/premium_widgets.dart';
import '../../models/reading_preset_pack.dart';

class ReadingPresetPackCard extends StatelessWidget {
  const ReadingPresetPackCard({
    required this.pack,
    required this.onTap,
    super.key,
  });

  final ReadingPresetPack pack;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PremiumActionCard(
      icon: Icons.auto_awesome_rounded,
      title: pack.title,
      subtitle: pack.description,
      accent: context.tokens.readingAccent,
      onTap: onTap,
    );
  }
}
