import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../home/presentation/providers/home_date_provider.dart';
import '../../widgets/tracker_last_seven_days_selector.dart';
import '../providers/selected_daily_amal_date_controller.dart';

class DailyAmalDateSwitcher extends ConsumerWidget {
  const DailyAmalDateSwitcher({required this.date, super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return TrackerLastSevenDaysSelector(
      selectedDate: date,
      today: ref.watch(minuteTickerProvider),
      accent: context.tokens.amalAccent,
      onSelected: ref.read(selectedDailyAmalDateProvider.notifier).selectDate,
    );
  }
}
