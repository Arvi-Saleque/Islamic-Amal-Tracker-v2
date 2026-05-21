import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';
import '../providers/home_insight_provider.dart';

/// Redesigned rule-based daily insight card with custom left gold stripe,
/// gold quote chip, and a premium custom painted leaf background decoration.
class HomeInsightCard extends ConsumerWidget {
  const HomeInsightCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    final prayerAsync = ref.watch(homePrayerSummaryProvider);
    final amalAsync = ref.watch(homeAmalSummaryProvider);
    final dhikrAsync = ref.watch(homeDhikrSummaryProvider);
    final fallbackQuoteIndex = ref.watch(homeInsightProvider);

    final insightText = _resolveInsight(
      prayerAsync,
      amalAsync,
      dhikrAsync,
      homeInsightText(l10n, fallbackQuoteIndex),
      l10n,
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Stack(
        alignment: Alignment.centerRight,
        children: [
          // Main Container
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFCFAF3), // Premium soft card ivory
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFFE6E3DA), // Soft warm border
                width: 1,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x05000000),
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  // Beautiful Custom Painted Botanical Leaves on the right side
                  const Positioned(
                    right: 8,
                    bottom: 0,
                    top: 0,
                    width: 72,
                    child: CustomPaint(
                      painter: _BotanicalLeavesPainter(
                        color: Color(0xFF4E7D59), // Soft green leaf color
                      ),
                    ),
                  ),

                  // Left Gold Stripe Accent
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: 4.5,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFD4A325), // Solid Gold Accent
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(20),
                          bottomLeft: Radius.circular(20),
                        ),
                      ),
                    ),
                  ),

                  // Content Row
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 68, 16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Circular Quote Chip
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFAF3E0), // Soft gold/cream circle
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.format_quote_rounded,
                            color: Color(0xFFD4A325), // Gold Accent
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Text Column
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                "DAILY INSIGHT",
                                style: TextStyle(
                                  color: Color(0xFFC5952B), // Gold Title
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10.5,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                insightText,
                                style: const TextStyle(
                                  color: Color(0xFF2E2D2A),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BotanicalLeavesPainter extends CustomPainter {
  const _BotanicalLeavesPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.08)
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;

    // We draw a stem curving from bottom right up towards left
    final stem = Path()
      ..moveTo(w * 0.9, h * 0.9)
      ..cubicTo(w * 0.7, h * 0.75, w * 0.4, h * 0.5, w * 0.15, h * 0.45);
    canvas.drawPath(stem, linePaint);

    // Leaf 1: Large top leaf pointing up-left
    final leaf1 = Path()
      ..moveTo(w * 0.35, h * 0.48)
      ..cubicTo(w * 0.25, h * 0.22, w * 0.55, h * 0.12, w * 0.75, h * 0.32)
      ..cubicTo(w * 0.72, h * 0.55, w * 0.48, h * 0.58, w * 0.35, h * 0.48)
      ..close();
    canvas.drawPath(leaf1, paint);
    canvas.drawPath(leaf1, linePaint);

    // Vein 1
    final vein1 = Path()
      ..moveTo(w * 0.35, h * 0.48)
      ..lineTo(w * 0.68, h * 0.36);
    canvas.drawPath(vein1, linePaint);

    // Leaf 2: Smaller lower leaf pointing down-left
    final leaf2 = Path()
      ..moveTo(w * 0.55, h * 0.58)
      ..cubicTo(w * 0.45, h * 0.38, w * 0.75, h * 0.36, w * 0.85, h * 0.54)
      ..cubicTo(w * 0.80, h * 0.72, w * 0.62, h * 0.72, w * 0.55, h * 0.58)
      ..close();
    canvas.drawPath(leaf2, paint);
    canvas.drawPath(leaf2, linePaint);

    // Vein 2
    final vein2 = Path()
      ..moveTo(w * 0.55, h * 0.58)
      ..lineTo(w * 0.82, h * 0.56);
    canvas.drawPath(vein2, linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Applies priority-ordered rules against today's progress data to produce a
/// contextual motivational message. Falls back to [fallback] if all data
/// providers are still loading.
String _resolveInsight(
  AsyncValue<HomePrayerSummary> prayerAsync,
  AsyncValue<HomeAmalSummary> amalAsync,
  AsyncValue<HomeDhikrSummary> dhikrAsync,
  String fallback,
  AppLocalizations l10n,
) {
  final prayer = prayerAsync.asData?.value;
  final amal = amalAsync.asData?.value;
  final dhikr = dhikrAsync.asData?.value;

  // All providers still loading — show static quote.
  if (prayer == null && amal == null && dhikr == null) return fallback;

  // Rule 1: All prayers completed.
  if (prayer != null && prayer.total > 0 && prayer.completed == prayer.total) {
    return l10n.homeAllPrayersCompleted;
  }

  // Rule 2: Prayers still remaining.
  if (prayer != null && prayer.total > 0 && prayer.completed < prayer.total) {
    final remaining = prayer.total - prayer.completed;
    return l10n.homePrayersRemainingInsight(remaining);
  }

  // Rule 3: Amal >= 70% complete.
  if (amal != null &&
      amal.total > 0 &&
      amal.completed >= (amal.total * 0.7).round()) {
    final left = amal.total - amal.completed;
    if (left == 0) return l10n.homeAllAmalCompleted;
    return l10n.homeAmalAlmostDoneInsight(left);
  }

  // Rule 4: All dhikr items finished.
  if (dhikr != null && dhikr.allItemsCompleted) {
    return l10n.homeDhikrDoneInsight;
  }

  // Rule 5: Nothing started at all.
  final prayerDone = prayer?.completed ?? 0;
  final amalDone = amal?.completed ?? 0;
  final dhikrDone = dhikr?.completedCount ?? 0;
  if (prayerDone == 0 && amalDone == 0 && dhikrDone == 0) {
    return l10n.homeStartWithSincerityInsight;
  }

  // Rule 6: Generic fallback — rotating static quote.
  return fallback;
}
