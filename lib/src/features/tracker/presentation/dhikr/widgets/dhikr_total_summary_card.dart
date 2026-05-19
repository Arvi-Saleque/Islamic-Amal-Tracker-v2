import 'package:flutter/material.dart';

import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/theme/app_theme_tokens.dart';

class DhikrTotalSummaryCard extends StatelessWidget {
  const DhikrTotalSummaryCard({
    required this.completedCount,
    required this.targetCount,
    required this.completedItems,
    required this.totalItems,
    super.key,
  });

  final int completedCount;
  final int targetCount;
  final int completedItems;
  final int totalItems;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);

    final progress = targetCount == 0 ? 0.0 : (completedCount / targetCount).clamp(0.0, 1.0);
    final percent = (progress * 100).toInt();

    // Map to old style premium dark/light appearance using IAM tokens
    final cardColor = isDark ? const Color(0xFF161618) : const Color(0xFFFCFAF5); // Charcoal / Ivory
    final accentColor = isDark ? const Color(0xFFD4AF37) : const Color(0xFFB8860B); // Gold accents
    final titleColor = isDark ? Colors.white70 : const Color(0xFF5D4037);
    final border = isDark ? accentColor.withValues(alpha: 0.15) : accentColor.withValues(alpha: 0.3);
    final shadowColor = isDark ? Colors.black54 : accentColor.withValues(alpha: 0.1);

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 250),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: shadowColor,
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isExtremelyTiny = constraints.maxWidth < 280;
          final isNarrow = constraints.maxWidth < 340;
          final ringSize = isExtremelyTiny ? 82.0 : (isNarrow ? 92.0 : 108.0);

          if (isExtremelyTiny) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.totalDhikrToday,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'HindSiliguri',
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                      ),
                      child: Text(
                        '$completedItems/$totalItems ${l10n.completed}',
                        style: TextStyle(
                          color: accentColor,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'HindSiliguri',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                _buildLeftSection(accentColor, titleColor, l10n),
                const SizedBox(height: AppSpacing.lg),
                Center(child: _buildRightSection(accentColor, isDark, progress, percent, ringSize)),
              ],
            );
          }

          return Stack(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          l10n.totalDhikrToday,
                          style: TextStyle(
                            color: titleColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'HindSiliguri',
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          '$completedItems/$totalItems ${l10n.completed}',
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'HindSiliguri',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 36),
                  SizedBox(
                    width: constraints.maxWidth - ringSize - 24,
                    child: _buildLeftSection(accentColor, titleColor, l10n),
                  ),
                ],
              ),
              Positioned(
                right: 0,
                top: 88,
                child: SizedBox(
                  width: ringSize,
                  height: ringSize,
                  child: _buildRightSection(accentColor, isDark, progress, percent, ringSize),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLeftSection(Color accentColor, Color titleColor, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '$completedCount',
            style: TextStyle(
              color: accentColor,
              fontSize: 48,
              fontWeight: FontWeight.w900,
              height: 1.0,
              letterSpacing: -1.0,
              fontFamily: 'HindSiliguri',
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${l10n.targetCount}: $targetCount',
          style: TextStyle(
            color: titleColor,
            fontSize: 15,
            fontWeight: FontWeight.w600,
            fontFamily: 'HindSiliguri',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          height: 1.5,
          width: 120,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                accentColor.withValues(alpha: 0.6),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRightSection(Color accentColor, bool isDark, double progress, int percent, double ringSize) {
    final trackColor = isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05);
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
            '$percent%',
            style: TextStyle(
              color: accentColor,
              fontSize: ringSize > 100 ? 20 : 16,
              fontWeight: FontWeight.w800,
              fontFamily: 'HindSiliguri',
            ),
          ),
        ],
      ),
    );
  }
}
