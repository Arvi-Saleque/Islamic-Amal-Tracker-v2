import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../data/kaza_repository.dart';
import '../providers/selected_kaza_date_controller.dart';

class KazaCalendar extends ConsumerWidget {
  const KazaCalendar({
    required this.data,
    required this.selectedDate,
    super.key,
  });

  final KazaDashboardData data;
  final DateTime selectedDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final firstDayOfMonth = DateTime(selectedDate.year, selectedDate.month, 1);
    final daysInMonth = DateUtils.getDaysInMonth(
      selectedDate.year,
      selectedDate.month,
    );

    // Calculate leading empty days (Sun = 0 to Sat = 6)
    // DateTime.weekday is Mon=1 to Sun=7.
    // In our design, Sun is first column.
    final firstWeekday = firstDayOfMonth.weekday;
    final leadingEmptyDays = firstWeekday == DateTime.sunday ? 0 : firstWeekday;

    // Build day map for quick lookup
    final Map<int, _DayStatus> dayStatuses = {};
    for (final log in data.monthlyLogs) {
      final day = log.prayerDate.day;
      final status = dayStatuses[day] ?? _DayStatus();
      if (log.fardStatus == FardStatus.missed.value) {
        status.hasPending = true;
      } else if (log.fardStatus == FardStatus.kaza.value ||
          log.fardStatus == FardStatus.prayed.value ||
          log.fardStatus == FardStatus.excused.value) {
        status.hasCompleted = true;
      }
      dayStatuses[day] = status;
    }

    final monthFormat = DateFormat.yMMMM(l10n.localeName);

    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.borderColor),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text(
              AppTimeFormatter.localizeDigits(
                monthFormat.format(selectedDate),
                l10n.localeName,
              ),
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: tokens.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Weekdays header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildWeekdayLabel(
                context,
                DateFormat.E(l10n.localeName).format(DateTime(2023, 10, 1)),
              ),
              _buildWeekdayLabel(
                context,
                DateFormat.E(l10n.localeName).format(DateTime(2023, 10, 2)),
              ),
              _buildWeekdayLabel(
                context,
                DateFormat.E(l10n.localeName).format(DateTime(2023, 10, 3)),
              ),
              _buildWeekdayLabel(
                context,
                DateFormat.E(l10n.localeName).format(DateTime(2023, 10, 4)),
              ),
              _buildWeekdayLabel(
                context,
                DateFormat.E(l10n.localeName).format(DateTime(2023, 10, 5)),
              ),
              _buildWeekdayLabel(
                context,
                DateFormat.E(l10n.localeName).format(DateTime(2023, 10, 6)),
              ),
              _buildWeekdayLabel(
                context,
                DateFormat.E(l10n.localeName).format(DateTime(2023, 10, 7)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Calendar grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leadingEmptyDays + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.85,
            ),
            itemBuilder: (context, index) {
              if (index < leadingEmptyDays) {
                // Show previous month faded days if needed, but the mockup shows them faded
                final prevMonthDays = DateUtils.getDaysInMonth(
                  selectedDate.month == 1
                      ? selectedDate.year - 1
                      : selectedDate.year,
                  selectedDate.month == 1 ? 12 : selectedDate.month - 1,
                );
                final dayNum = prevMonthDays - leadingEmptyDays + index + 1;
                return _buildDayCell(
                  context: context,
                  day: dayNum,
                  isCurrentMonth: false,
                );
              }

              final day = index - leadingEmptyDays + 1;
              final date = DateTime(selectedDate.year, selectedDate.month, day);
              final isSelected = AppDateUtils.isSameDate(date, selectedDate);
              final status = dayStatuses[day] ?? _DayStatus();

              return _buildDayCell(
                context: context,
                day: day,
                isCurrentMonth: true,
                isSelected: isSelected,
                status: status,
                onTap: () {
                  ref.read(selectedKazaDateProvider.notifier).setDate(date);
                },
              );
            },
          ),

          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),

          // Legend
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _LegendItem(color: tokens.dangerColor, label: l10n.missed),
              _LegendItem(color: tokens.success, label: l10n.completed),
              _LegendItem(
                isMixed: true,
                color1: tokens.dangerColor,
                color2: tokens.success,
                label: l10n.kazaMixed,
              ),
              _LegendItem(
                color: tokens.textMuted.withValues(alpha: 0.2),
                label: l10n.pending,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeekdayLabel(BuildContext context, String label) {
    return Expanded(
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: context.tokens.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildDayCell({
    required BuildContext context,
    required int day,
    required bool isCurrentMonth,
    bool isSelected = false,
    _DayStatus? status,
    VoidCallback? onTap,
  }) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return GestureDetector(
      onTap: isCurrentMonth ? onTap : null,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.md),
          color: isSelected
              ? tokens.prayerAccent.withValues(alpha: 0.1)
              : Colors.transparent,
          border: isSelected
              ? Border.all(color: tokens.prayerAccent, width: 1.5)
              : Border.all(color: Colors.transparent, width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              AppTimeFormatter.localizeDigits(day.toString(), l10n.localeName),
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w700,
                color: isCurrentMonth
                    ? tokens.textPrimary
                    : tokens.textMuted.withValues(alpha: 0.4),
              ),
            ),
            if (isCurrentMonth) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (status?.hasPending == true)
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        color: tokens.dangerColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  if (status?.hasCompleted == true)
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        color: tokens.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                  if (status?.hasPending != true &&
                      status?.hasCompleted != true)
                    const SizedBox(height: 5), // Keep height consistent
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DayStatus {
  bool hasPending = false;
  bool hasCompleted = false;
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    this.color,
    this.color1,
    this.color2,
    this.isMixed = false,
    required this.label,
  });

  final Color? color;
  final Color? color1;
  final Color? color2;
  final bool isMixed;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isMixed) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color1, shape: BoxShape.circle),
          ),
          const SizedBox(width: 2),
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color2, shape: BoxShape.circle),
          ),
        ] else
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: context.tokens.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
