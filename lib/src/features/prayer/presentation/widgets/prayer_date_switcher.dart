import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../../core/utils/tracker_edit_date_policy.dart';
import '../../../../shared/providers/minute_ticker_provider.dart';
import '../providers/selected_prayer_date_controller.dart';
import 'prayer_helpers.dart';

class PrayerDateSwitcher extends ConsumerWidget {
  const PrayerDateSwitcher({required this.date, super.key});

  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final now = ref.watch(minuteTickerProvider);
    final isToday = AppDateUtils.isSameDate(date, now);
    final earliestEditableDate = TrackerEditDatePolicy.earliestEditableDate(
      now,
    );
    final canGoPrevious = date.isAfter(earliestEditableDate);
    final isBangla = Localizations.localeOf(context).languageCode == 'bn';

    // Label: "Today" or the localized weekday name
    final String dayLabel = isToday
        ? l10n.today
        : isBangla
        ? DateFormat.EEEE('bn').format(date)
        : DateFormat.EEEE('en').format(date);

    // Sublabel: Long formatted date
    final String fullDateLabel = longPrayerDate(context, date);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: isDark ? tokens.cardBackground : tokens.cardBackgroundSoft,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
        border: Border.all(
          color: isDark
              ? tokens.borderColor
              : tokens.mutedAccent.withValues(alpha: 0.4),
          width: 1.0,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Left Chevron Circular Button
              _ChevronButton(
                icon: Icons.chevron_left_rounded,
                onPressed: canGoPrevious
                    ? () => ref
                          .read(selectedPrayerDateProvider.notifier)
                          .previousDay()
                    : null,
              ),

              // Center Date Labels
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      dayLabel,
                      style: textTheme.headlineMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                        fontSize: 22,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      fullDateLabel,
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              // Right Chevron Circular Button
              _ChevronButton(
                icon: Icons.chevron_right_rounded,
                onPressed: isToday
                    ? null
                    : () => ref
                          .read(selectedPrayerDateProvider.notifier)
                          .nextDay(),
              ),
            ],
          ),

          if (!isToday) ...[
            const SizedBox(height: AppSpacing.md + 2),

            // "Go to Today" Pill Button at the bottom center
            GestureDetector(
              onTap: () =>
                  ref.read(selectedPrayerDateProvider.notifier).today(),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md + 4,
                  vertical: AppSpacing.sm + 2,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? tokens.cardBackgroundSoft
                      : tokens.cardBackground,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.shadowColor.withValues(
                        alpha: isDark ? 0.15 : 0.04,
                      ),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                  border: Border.all(
                    color: tokens.primaryAccent.withValues(
                      alpha: isDark ? 0.3 : 0.2,
                    ),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_month_outlined,
                      color: tokens.primaryAccent,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l10n.goToToday,
                      style: textTheme.labelLarge?.copyWith(
                        color: tokens.primaryAccent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChevronButton extends StatelessWidget {
  const _ChevronButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isEnabled = onPressed != null;

    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isDark ? tokens.cardBackgroundSoft : tokens.cardBackground,
          shape: BoxShape.circle,
          boxShadow: [
            if (isEnabled)
              BoxShadow(
                color: tokens.shadowColor.withValues(
                  alpha: isDark ? 0.15 : 0.04,
                ),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
          ],
          border: Border.all(
            color: isEnabled
                ? tokens.primaryAccent.withValues(alpha: 0.15)
                : tokens.borderColor.withValues(alpha: 0.5),
            width: 1.0,
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          color: isEnabled
              ? tokens.primaryAccent
              : tokens.textSecondary.withValues(alpha: 0.5),
          size: 22,
        ),
      ),
    );
  }
}
