import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';
import '../../../../../core/utils/app_time_formatter.dart';
import '../../../../../core/utils/app_date_utils.dart';

class DhikrTotalSummaryCard extends StatelessWidget {
  const DhikrTotalSummaryCard({
    required this.rawCompletedCount,
    required this.creditedCompletedCount,
    required this.targetCount,
    required this.completedItems,
    required this.totalItems,
    required this.date,
    super.key,
  });

  final int rawCompletedCount;
  final int creditedCompletedCount;
  final int targetCount;
  final int completedItems;
  final int totalItems;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    final progress = targetCount == 0
        ? 0.0
        : (creditedCompletedCount / targetCount).clamp(0.0, 1.0);
    final percent = (progress * 100).toInt();

    final cardColor = tokens.cardBackground;
    final accentColor = tokens.dhikrAccent;
    final titleColor = tokens.textPrimary;
    final border = tokens.borderColor;
    final shadowColor = tokens.shadowColor;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 210),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1.5),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: shadowColor.withValues(alpha: 0.1),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ]),
      ),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final isExtremelyTiny = width < 280;
          final ringSize = isExtremelyTiny
              ? 80.0
              : (width < 340 ? 88.0 : 104.0);
          final reservedRightWidth = ringSize + 24;

          return Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          AppDateUtils.isSameDate(date, DateTime.now())
                              ? l10n.totalDhikrToday
                              : '${l10n.dhikr} - ${AppTimeFormatter.localizeDigits(DateFormat.MMMd(l10n.localeName).format(date), l10n.localeName)}',
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Text(
                          '${AppTimeFormatter.localizeDigits('$completedItems/$totalItems', l10n.localeName)} ${l10n.completed}',
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: width - reservedRightWidth,
                    child: _buildLeftSection(accentColor, titleColor, l10n),
                  ),
                ],
              ),
              Positioned(
                right: 4,
                top: 86,
                child: SizedBox(
                  width: ringSize,
                  height: ringSize,
                  child: _buildRightSection(
                    context,
                    accentColor,
                    progress,
                    percent,
                    ringSize,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLeftSection(
    Color accentColor,
    Color titleColor,
    AppLocalizations l10n,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            AppTimeFormatter.localizeDigits(
              '$rawCompletedCount',
              l10n.localeName,
            ),
            style: TextStyle(
              color: accentColor,
              fontSize: 48,
              fontWeight: FontWeight.w700,
              height: 1.0,
              letterSpacing: -1.0,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          targetCount == 0
              ? l10n.noTarget
              : AppTimeFormatter.localizeDigits(
                  '${l10n.targetCount}: $targetCount',
                  l10n.localeName,
                ),
          style: TextStyle(
            color: titleColor,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 18),
        Container(
          height: 1.5,
          width: 120,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [accentColor.withValues(alpha: 0.6), Colors.transparent],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRightSection(
    BuildContext context,
    Color accentColor,
    double progress,
    int percent,
    double ringSize,
  ) {
    final trackColor = context.tokens.progressTrack;
    return SizedBox(
      width: ringSize,
      height: ringSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: progress),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return SizedBox(
                width: ringSize,
                height: ringSize,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: ringSize > 100 ? 8 : 6,
                  backgroundColor: trackColor,
                  strokeCap: StrokeCap.round,
                  valueColor: AlwaysStoppedAnimation<Color>(accentColor),
                ),
              );
            },
          ),
          Text(
            targetCount == 0
                ? '—'
                : AppTimeFormatter.localizeDigits(
                    '$percent%',
                    AppLocalizations.of(context).localeName,
                  ),
            style: TextStyle(
              color: accentColor,
              fontSize: ringSize > 100 ? 20 : 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
