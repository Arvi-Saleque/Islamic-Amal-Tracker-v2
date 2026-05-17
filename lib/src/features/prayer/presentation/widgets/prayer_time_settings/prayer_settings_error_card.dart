import 'package:flutter/widgets.dart';

import '../../../../../shared/widgets/premium_widgets.dart';

class PrayerSettingsErrorCard extends StatelessWidget {
  const PrayerSettingsErrorCard({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return PremiumErrorCard(message: message);
  }
}
