import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
import '../../../tracker/presentation/widgets/tracker_last_seven_days_selector.dart';
import '../providers/selected_prayer_date_controller.dart';

class PrayerDateSwitcher extends ConsumerWidget {
  const PrayerDateSwitcher({required this.date, super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TrackerLastSevenDaysSelector(
      selectedDate: date,
      today: ref.watch(minuteTickerProvider),
      accent: context.tokens.prayerAccent,
      onSelected: ref.read(selectedPrayerDateProvider.notifier).selectDate,
    );
  }
}
