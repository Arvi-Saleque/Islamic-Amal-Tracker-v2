import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/home_date_provider.dart';

/// Three-column date panel: English | বাংলা | Hijri.
/// Each column shows a calendar icon, day number, month+year, and weekday.
class HomeDatePanel extends ConsumerWidget {
  const HomeDatePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final data = ref.watch(homeDateProvider);
    final now = DateTime.now();

    // ── English components ──────────────────────────────────────────────────
    final engDay = '${now.day}';
    final engMonthYear = '${data.gregorianMonthName} ${now.year}';
    final engWeekday = data.gregorianDayName;

    // ── Bangla components (split bangaliBanglaFull "৪ জ্যৈষ্ঠ ১৪৩৩") ─────
    final banglaParts = data.bengaliBanglaFull.split(' ');
    final banglaDay = banglaParts.isNotEmpty ? banglaParts[0] : '';
    final banglaMonthYear = banglaParts.length >= 3
        ? '${banglaParts[1]} ${banglaParts[2]}'
        : data.bengaliBanglaFull;

    // ── Hijri components (hijriFull = "٢٠ ذو القعدة ١٤٤٧") ─────────────
    final hijriParts = data.hijriFull.split(' ');
    final hijriDay = hijriParts.isNotEmpty ? hijriParts.first : '';
    final hijriYear = hijriParts.length > 1 ? hijriParts.last : '';
    final hijriMonthYear = hijriParts.length > 2
        ? '${data.hijriMonthName} $hijriYear'
        : data.hijriFull;

    return Row(
      children: [
        Expanded(
          child: _DateColumn(
            label: l10n.homeDateLabelEnglish,
            dayNumber: engDay,
            monthYear: engMonthYear,
            weekday: engWeekday,
            accentColor: tokens.textMuted,
            isRtl: false,
          ),
        ),
        _ColumnDivider(color: tokens.dividerColor),
        Expanded(
          child: _DateColumn(
            label: l10n.homeDateLabelBangla,
            dayNumber: banglaDay,
            monthYear: banglaMonthYear,
            weekday: data.banglaWeekday,
            accentColor: tokens.successColor,
            isRtl: false,
          ),
        ),
        _ColumnDivider(color: tokens.dividerColor),
        Expanded(
          child: _DateColumn(
            label: l10n.homeDateLabelHijri,
            dayNumber: hijriDay,
            monthYear: hijriMonthYear,
            weekday: '',
            accentColor: tokens.prayerAccent,
            isRtl: true,
          ),
        ),
      ],
    );
  }
}

// ─── Column widget ────────────────────────────────────────────────────────────

class _DateColumn extends StatelessWidget {
  const _DateColumn({
    required this.label,
    required this.dayNumber,
    required this.monthYear,
    required this.weekday,
    required this.accentColor,
    required this.isRtl,
  });

  final String label;
  final String dayNumber;
  final String monthYear;
  final String weekday;
  final Color accentColor;
  final bool isRtl;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    final align = isRtl ? CrossAxisAlignment.end : CrossAxisAlignment.center;
    final textAlign = isRtl ? TextAlign.end : TextAlign.center;
    final textDir = isRtl ? TextDirection.rtl : TextDirection.ltr;

    return Column(
      crossAxisAlignment: align,
      children: [
        // Label pill
        Row(
          mainAxisAlignment: isRtl
              ? MainAxisAlignment.end
              : MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_today_outlined, size: 10, color: accentColor),
            const SizedBox(width: 3),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: accentColor,
                fontWeight: FontWeight.w700,
                fontSize: 10,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),

        // Large day number
        Text(
          dayNumber,
          textDirection: textDir,
          textAlign: textAlign,
          style: textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w900,
            height: 1.0,
          ),
        ),
        const SizedBox(height: 2),

        // Month + year
        Text(
          monthYear,
          textDirection: textDir,
          textAlign: textAlign,
          style: textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 10,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),

        // Weekday name (skip if empty)
        if (weekday.isNotEmpty) ...[
          const SizedBox(height: 1),
          Text(
            weekday,
            textDirection: textDir,
            textAlign: textAlign,
            style: textTheme.labelSmall?.copyWith(
              color: tokens.textMuted,
              fontSize: 9,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}

// ─── Vertical divider ─────────────────────────────────────────────────────────

class _ColumnDivider extends StatelessWidget {
  const _ColumnDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 56,
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      color: color,
    );
  }
}
