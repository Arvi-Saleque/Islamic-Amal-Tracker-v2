import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/utils/app_date_utils.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../providers/selected_reading_date_controller.dart';
import 'reading_helpers.dart';

class ReadingDateSwitcher extends ConsumerWidget {
  const ReadingDateSwitcher({required this.date, super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isToday = AppDateUtils.isSameDate(date, DateTime.now());

    return PremiumDateSwitcher(
      label: isToday ? l10n.today : shortReadingDate(date),
      sublabel: longReadingDate(context, date),
      previousTooltip: l10n.previousDay,
      nextTooltip: l10n.nextDay,
      onPrevious: () =>
          ref.read(selectedReadingDateProvider.notifier).previousDay(),
      onNext: () => ref.read(selectedReadingDateProvider.notifier).nextDay(),
      showTodayButton: !isToday,
      todayLabel: l10n.goToToday,
      onToday: () => ref.read(selectedReadingDateProvider.notifier).today(),
    );
  }
}
