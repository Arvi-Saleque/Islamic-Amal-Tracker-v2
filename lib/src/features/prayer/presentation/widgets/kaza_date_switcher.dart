import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' as intl;

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../providers/selected_kaza_date_controller.dart';
import 'kaza_helpers.dart';

class KazaDateSwitcher extends ConsumerWidget {
  const KazaDateSwitcher({required this.date, super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    final now = ref.watch(minuteTickerProvider);
    final isToday = AppDateUtils.isSameDate(date, now);

    return kazaPanelCard(
      context,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            PremiumSquareIconButton(
              icon: Icons.chevron_left_rounded,
              tooltip: l10n.previousDay,
              onPressed: () {
                final prev = date.subtract(const Duration(days: 1));
                final now = DateTime.now();
                if (prev.month == now.month && prev.year == now.year) {
                  ref.read(selectedKazaDateProvider.notifier).previousDay();
                }
              },
            ),
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_month_rounded,
                        color: tokens.prayer,
                        size: AppIconSizes.md,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        isToday ? l10n.today : _shortDate(context, date),
                        style: textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (!isToday) ...[
                    const SizedBox(height: AppSpacing.xs),
                    TextButton(
                      onPressed: () =>
                          ref.read(selectedKazaDateProvider.notifier).today(),
                      child: Text(l10n.goToToday),
                    ),
                  ],
                ],
              ),
            ),
            PremiumSquareIconButton(
              icon: Icons.chevron_right_rounded,
              tooltip: l10n.nextDay,
              onPressed: isToday
                  ? null
                  : () {
                      final next = date.add(const Duration(days: 1));
                      final now = DateTime.now();
                      if (next.month == now.month && next.year == now.year) {
                        ref.read(selectedKazaDateProvider.notifier).nextDay();
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  String _shortDate(BuildContext context, DateTime date) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final formatted = intl.DateFormat('d MMM y', locale).format(date);
    return AppTimeFormatter.localizeDigits(formatted, locale);
  }
}
