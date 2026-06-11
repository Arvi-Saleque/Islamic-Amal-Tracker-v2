import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/utils/app_date_utils.dart';
import '../../../../../core/utils/app_time_formatter.dart';
import '../../../../../shared/widgets/premium_widgets.dart';
import '../providers/selected_reflection_date_controller.dart';

class ReflectionDateSwitcher extends ConsumerWidget {
  const ReflectionDateSwitcher({required this.date, super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isToday = AppDateUtils.isSameDate(date, DateTime.now());

    return PremiumDateSwitcher(
      label: isToday ? l10n.today : _shortDate(date),
      sublabel: _longDate(context, date),
      previousTooltip: l10n.previousDay,
      nextTooltip: l10n.nextDay,
      onPrevious: () =>
          ref.read(selectedReflectionDateProvider.notifier).previousDay(),
      onNext: () => ref.read(selectedReflectionDateProvider.notifier).nextDay(),
      showTodayButton: !isToday,
      todayLabel: l10n.goToToday,
      onToday: () => ref.read(selectedReflectionDateProvider.notifier).today(),
    );
  }
}

String _shortDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String _longDate(BuildContext context, DateTime date) {
  final l10n = AppLocalizations.of(context);
  final formatted = intl.DateFormat.yMMMMEEEEd(l10n.localeName).format(date);
  return AppTimeFormatter.localizeDigits(formatted, l10n.localeName);
}
