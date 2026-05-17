import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

String kazaPrayerLabel(AppLocalizations l10n, String name) {
  return switch (name) {
    'fajr' => l10n.fajr,
    'dhuhr' => l10n.dhuhr,
    'asr' => l10n.asr,
    'maghrib' => l10n.maghrib,
    'isha' => l10n.isha,
    _ => name,
  };
}

List<KazaTracker> sortedKazaTrackers(List<KazaTracker> trackers) {
  const order = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
  final sorted = List<KazaTracker>.from(trackers);
  sorted.sort((a, b) {
    final ai = order.indexOf(a.prayerName);
    final bi = order.indexOf(b.prayerName);
    return ai.compareTo(bi);
  });
  return sorted;
}

Widget kazaPanelCard(BuildContext context, {required Widget child}) {
  return PremiumCard(padding: EdgeInsets.zero, child: child);
}

class KazaCounterButton extends StatelessWidget {
  const KazaCounterButton({
    required this.icon,
    required this.enabled,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: GestureDetector(
        onTap: enabled ? onPressed : null,
        child: PremiumCircleStatusBadge(
          icon: icon,
          accent: context.tokens.prayer,
          size: AppIconSizes.action,
          iconSize: 18,
        ),
      ),
    );
  }
}
