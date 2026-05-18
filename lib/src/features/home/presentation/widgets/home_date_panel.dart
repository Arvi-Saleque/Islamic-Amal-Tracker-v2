import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/home_date_provider.dart';

class HomeDatePanel extends ConsumerWidget {
  const HomeDatePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(homeDateProvider);
    final now = DateTime.now();
    final useBanglaWeekday = l10n.localeName.startsWith('bn');

    final englishDate = '${now.day} ${data.gregorianMonthName}';
    final englishYear = '${now.year}';

    final banglaParts = data.bengaliBanglaFull.split(' ');
    final banglaDate = banglaParts.length >= 2
        ? '${banglaParts[0]} ${banglaParts[1]}'
        : data.bengaliBanglaFull;
    final banglaYear = banglaParts.length >= 3 ? banglaParts[2] : '';

    final hijriParts = data.hijriFull.split(' ');
    final hijriDay = hijriParts.isNotEmpty ? hijriParts.first : '';
    final hijriYear = hijriParts.length > 1 ? hijriParts.last : '';
    final hijriDate = '$hijriDay ${data.hijriMonthName}'.trim();

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.borderColor.withValues(alpha: 0.72)),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _DateColumn(
              label: l10n.homeDateLabelEnglish,
              mainDate: englishDate,
              year: englishYear,
              weekday: data.gregorianDayName,
              accentColor: tokens.textMuted,
            ),
          ),
          const _ColumnDivider(),
          Expanded(
            child: _DateColumn(
              label: l10n.homeDateLabelBangla,
              mainDate: banglaDate,
              year: banglaYear,
              weekday: data.banglaWeekday,
              accentColor: tokens.successColor,
            ),
          ),
          const _ColumnDivider(),
          Expanded(
            child: _DateColumn(
              label: l10n.homeDateLabelHijri,
              mainDate: hijriDate,
              year: hijriYear,
              weekday: useBanglaWeekday
                  ? data.banglaWeekday
                  : data.gregorianDayName,
              accentColor: tokens.prayerAccent,
              textDirection: TextDirection.rtl,
            ),
          ),
        ],
      ),
    );
  }
}

class _DateColumn extends StatelessWidget {
  const _DateColumn({
    required this.label,
    required this.mainDate,
    required this.year,
    required this.weekday,
    required this.accentColor,
    this.textDirection,
  });

  final String label;
  final String mainDate;
  final String year;
  final String weekday;
  final Color accentColor;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.calendar_today_rounded,
                size: AppIconSizes.xs,
                color: accentColor,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            mainDate,
            textDirection: textDirection,
            textAlign: TextAlign.center,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w900,
              height: 1.05,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (year.isNotEmpty) ...[
            const SizedBox(height: 1),
            Text(
              year,
              textDirection: textDirection,
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w700,
                fontSize: 10,
                height: 1.1,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Text(
            weekday,
            textAlign: TextAlign.center,
            style: textTheme.labelSmall?.copyWith(
              color: tokens.textMuted,
              fontSize: 9,
              height: 1.1,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _ColumnDivider extends StatelessWidget {
  const _ColumnDivider();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      width: 1,
      height: 62,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      color: tokens.dividerColor.withValues(alpha: 0.52),
    );
  }
}
