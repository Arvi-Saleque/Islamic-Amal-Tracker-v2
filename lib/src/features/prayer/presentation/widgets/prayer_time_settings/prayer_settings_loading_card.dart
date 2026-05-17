import 'package:flutter/widgets.dart';

import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../shared/widgets/premium_widgets.dart';

class PrayerSettingsLoadingCard extends StatelessWidget {
  const PrayerSettingsLoadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    return PremiumLoadingCard(accentColor: context.tokens.prayer);
  }
}
