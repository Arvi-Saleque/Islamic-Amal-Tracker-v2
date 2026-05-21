import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../providers/home_date_provider.dart';

class HomeDatePanel extends ConsumerWidget {
  const HomeDatePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final data = ref.watch(homeDateProvider);
    final now = DateTime.now();

    final englishFullDate = '${now.day} ${data.gregorianMonthName} ${now.year}';
    final englishWeekday = data.gregorianDayName;

    final banglaFullDate = data.bengaliBanglaFull;
    final banglaWeekday = data.banglaWeekday;

    final hijriFullDate = data.hijriFull;
    final hijriWeekday = data.gregorianDayName;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFAF5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE6E3DA)),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top Row: Dates
          Row(
            children: [
              Expanded(
                child: _DateColumn(
                  label: 'ENGLISH',
                  mainDate: englishFullDate,
                  weekday: englishWeekday,
                  icon: Icons.calendar_today_rounded,
                  iconColor: const Color(0xFFF5A623),
                ),
              ),
              const _ColumnDivider(),
              Expanded(
                child: _DateColumn(
                  label: 'বাংলা',
                  mainDate: banglaFullDate,
                  weekday: banglaWeekday,
                  icon: Icons.calendar_today_outlined,
                  iconColor: const Color(0xFF2D5C3F),
                ),
              ),
              const _ColumnDivider(),
              Expanded(
                child: _DateColumn(
                  label: 'HIJRI',
                  mainDate: hijriFullDate,
                  weekday: hijriWeekday,
                  icon: Icons.nightlight_round_outlined,
                  iconColor: const Color(0xFFE4B007),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Bottom Row: Forbidden Times
          const _ForbiddenTimesRow(),
        ],
      ),
    );
  }
}

class _DateColumn extends StatelessWidget {
  const _DateColumn({
    required this.label,
    required this.mainDate,
    required this.weekday,
    required this.icon,
    required this.iconColor,
  });

  final String label;
  final String mainDate;
  final String weekday;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 13, color: iconColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
                fontWeight: FontWeight.w800,
                fontSize: 10,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          mainDate,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            height: 1.15,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 3),
        Text(
          weekday,
          textAlign: TextAlign.center,
          style: textTheme.labelSmall?.copyWith(
            color: tokens.textMuted,
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _ColumnDivider extends StatelessWidget {
  const _ColumnDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 52,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: const Color(0xFFE6E3DA),
    );
  }
}

class _ForbiddenTimesRow extends StatelessWidget {
  const _ForbiddenTimesRow();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    const forbiddenTimes = [
      _ForbiddenTimeItem(
        icon: Icons.wb_twilight,
        label: 'Sunrise',
        time: '6:02 - 6:17 AM',
      ),
      _ForbiddenTimeItem(
        icon: Icons.wb_sunny_outlined,
        label: 'Zawal (Midday)',
        time: '11:55 - 12:05 PM',
      ),
      _ForbiddenTimeItem(
        icon: Icons.wb_twilight,
        label: 'Sunset',
        time: '5:42 - 5:57 PM',
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Divider(color: Color(0xFFE6E3DA), height: 1),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 15,
                    color: Color(0xFFF5A623),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'FORBIDDEN TIMES',
                    style: textTheme.labelSmall?.copyWith(
                      color: tokens.textSecondary,
                      fontWeight: FontWeight.w800,
                      fontSize: 9.5,
                      letterSpacing: 0.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              for (var i = 0; i < forbiddenTimes.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                forbiddenTimes[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ForbiddenTimeItem extends StatelessWidget {
  const _ForbiddenTimeItem({
    required this.icon,
    required this.label,
    required this.time,
  });

  final IconData icon;
  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFFE5C158)),
        const SizedBox(width: 5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textMuted,
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              time,
              style: textTheme.labelSmall?.copyWith(
                color: tokens.textSecondary,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
