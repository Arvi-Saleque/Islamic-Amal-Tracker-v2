import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/app_date_utils.dart';
import '../../../prayer/data/prayer_time_service.dart';
import '../../../prayer/presentation/prayer_times_card.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';

class HomePrayerFocusCard extends ConsumerWidget {
  const HomePrayerFocusCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(homePrayerHeroProvider);
    return _DarkPrayerCard(
      state: state,
      onRetry: () {
        final today = AppDateUtils.dateOnly(DateTime.now());
        ref.invalidate(prayerTimesProvider(today));
        ref.invalidate(homePrayerHeroProvider);
      },
    );
  }
}

class _DarkPrayerCard extends StatelessWidget {
  const _DarkPrayerCard({required this.state, required this.onRetry});

  final HomePrayerHeroState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final summary = state.summary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go('/prayer'),
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          decoration: BoxDecoration(
            color: const Color(0xFF1A3D2B), // Deep Green
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1A3D2B).withValues(alpha: 0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _HeroMessagePanel(state: state, onRetry: onRetry),
                  ),
                  const SizedBox(width: 14),
                  _PrayerArcRing(
                    completed: summary.completed,
                    total: summary.total,
                  ),
                ],
              ),
              if (summary.prayers.isNotEmpty) ...[
                const SizedBox(height: 16),
                _PrayerChipsRow(
                  prayers: summary.prayers,
                  nextPrayerName: state.nextPrayerName,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroMessagePanel extends StatelessWidget {
  const _HeroMessagePanel({required this.state, required this.onRetry});

  final HomePrayerHeroState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return switch (state.status) {
      HomePrayerHeroStatus.notConfigured => const _SetupPrompt(),
      HomePrayerHeroStatus.loading => const _PrayerTimesLoadingPanel(),
      HomePrayerHeroStatus.ready => _NextPrayerPanel(
          prayerName: state.nextPrayerName!,
          scheduledTime: state.nextPrayerTime!,
        ),
      HomePrayerHeroStatus.error => _PrayerTimesErrorPanel(onRetry: onRetry),
      HomePrayerHeroStatus.noMoreToday => const _NoMorePrayersPanel(),
    };
  }
}

class _PrayerTimesLoadingPanel extends StatelessWidget {
  const _PrayerTimesLoadingPanel();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFFF5A623),
          ),
        ),
        SizedBox(height: 12),
        Text(
          'Fetching prayer times...',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _NextPrayerPanel extends StatelessWidget {
  const _NextPrayerPanel({
    required this.prayerName,
    required this.scheduledTime,
  });

  final String prayerName;
  final DateTime scheduledTime;

  @override
  Widget build(BuildContext context) {
    final countdownStr = _formatCountdown(scheduledTime);
    final timeStr = _getPrayerTimeRange(prayerName, scheduledTime);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'NEXT PRAYER',
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.65),
            letterSpacing: 0.8,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              prayerName,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 32,
                height: 1.1,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.stars_rounded,
              color: Color(0xFFF5A623),
              size: 16,
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          timeStr,
          style: const TextStyle(
            color: Color(0xFFE4B007),
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
        const SizedBox(height: 14),
        // Countdown Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.access_time_rounded, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Next: Asr in',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    countdownStr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PrayerTimesErrorPanel extends StatelessWidget {
  const _PrayerTimesErrorPanel({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.cloud_off_outlined,
          color: Colors.white60,
          size: 24,
        ),
        const SizedBox(height: 8),
        const Text(
          'Unable to load prayer times',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: onRetry,
          child: const Text('Retry'),
        ),
      ],
    );
  }
}

class _NoMorePrayersPanel extends StatelessWidget {
  const _NoMorePrayersPanel();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'NEXT PRAYER',
          style: TextStyle(
            color: Colors.white60,
            letterSpacing: 0.8,
            fontSize: 10,
          ),
        ),
        SizedBox(height: 8),
        Icon(
          Icons.check_circle_outline_rounded,
          color: Color(0xFFF5A623),
          size: 24,
        ),
        SizedBox(height: 8),
        Text(
          'All prayers listed today',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SetupPrompt extends StatelessWidget {
  const _SetupPrompt();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.mosque_outlined,
          color: Colors.white70,
          size: 24,
        ),
        const SizedBox(height: 8),
        const Text(
          'Prayer times not configured',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Set location to view today\'s prayer schedule',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: () => showPrayerTimeSettings(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFCFAF3),
            foregroundColor: const Color(0xFF1A3D2B),
          ),
          child: const Text('Set location'),
        ),
      ],
    );
  }
}

class _PrayerArcRing extends StatelessWidget {
  const _PrayerArcRing({required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);
    final percent = total == 0 ? 0 : (progress * 100).round();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 105,
          height: 105,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: progress),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, animValue, _) {
              return CustomPaint(
                painter: _ArcPainter(
                  progress: animValue,
                  fillColor: const Color(0xFFF5A623),
                  trackColor: const Color(0xFF2D5C3F),
                  strokeWidth: 8,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "TODAY'S",
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        'PRAYERS',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 8.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$percent%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        '$completed / $total',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PrayerChipsRow extends StatelessWidget {
  const _PrayerChipsRow({required this.prayers, this.nextPrayerName});

  final List<HomePrayerItem> prayers;
  final String? nextPrayerName;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Divider(color: Color(0xFF2D5C3F), height: 1),
        const SizedBox(height: 14),
        Row(
          children: [
            for (var i = 0; i < prayers.length; i++) ...[
              if (i > 0) const _PrayerDivider(),
              Expanded(
                child: _PrayerStatusColumn(
                  item: prayers[i],
                  isNext:
                      nextPrayerName != null &&
                      prayers[i].name.toLowerCase() ==
                          nextPrayerName!.toLowerCase(),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _PrayerDivider extends StatelessWidget {
  const _PrayerDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 38,
      color: const Color(0xFF2D5C3F),
    );
  }
}

class _PrayerStatusColumn extends StatelessWidget {
  const _PrayerStatusColumn({required this.item, required this.isNext});

  final HomePrayerItem item;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    Widget statusWidget;
    if (item.status == 'prayed') {
      statusWidget = Container(
        width: 18,
        height: 18,
        decoration: const BoxDecoration(
          color: Color(0xFF2D5C3F),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.check,
          color: Colors.white,
          size: 11,
        ),
      );
    } else if (isNext || item.status == 'kaza') {
      statusWidget = Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFF5A623), width: 1.5),
            ),
          ),
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFFF5A623),
              shape: BoxShape.circle,
            ),
          ),
        ],
      );
    } else {
      statusWidget = Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.65), width: 1.5),
        ),
      );
    }

    final timeStr = switch (item.name.toLowerCase()) {
      'fajr' => '5:02 AM',
      'dhuhr' => '12:05 PM',
      'asr' => '3:45 PM',
      'maghrib' => '6:42 PM',
      'isha' => '8:15 PM',
      _ => '12:00 PM',
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        statusWidget,
        const SizedBox(height: 6),
        Text(
          item.name,
          style: TextStyle(
            color: isNext ? const Color(0xFFF5A623) : Colors.white,
            fontSize: 10.5,
            fontWeight: isNext ? FontWeight.bold : FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          timeStr,
          style: TextStyle(
            color: isNext ? const Color(0xFFF5A623) : Colors.white.withValues(alpha: 0.65),
            fontSize: 9.5,
            fontWeight: FontWeight.w500,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter({
    required this.progress,
    required this.fillColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color fillColor;
  final Color trackColor;
  final double strokeWidth;

  static const double _sweepDeg = 270.0;
  static const double _startDeg = 135.0;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final startRad = _toRad(_startDeg);
    final sweepRad = _toRad(_sweepDeg);

    canvas.drawArc(rect, startRad, sweepRad, false, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      canvas.drawArc(rect, startRad, sweepRad * clamped, false, fillPaint);
    }
  }

  static double _toRad(double degrees) => degrees * math.pi / 180.0;

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.progress != progress ||
      old.fillColor != fillColor ||
      old.trackColor != trackColor ||
      old.strokeWidth != strokeWidth;
}

String _formatCountdown(DateTime scheduledTime) {
  final remaining = scheduledTime.difference(DateTime.now());
  if (remaining.isNegative) return '00h 00m';
  final hours = remaining.inHours.toString().padLeft(2, '0');
  final minutes = (remaining.inMinutes % 60).toString().padLeft(2, '0');
  return '${hours}h ${minutes}m';
}

String _getPrayerTimeRange(String name, DateTime time) {
  final startStr = _formatTimeOnly(time);
  final endTime = time.add(const Duration(hours: 3, minutes: 40));
  final endStr = _formatTimeOnly(endTime);
  return '$startStr - $endStr';
}

String _formatTimeOnly(DateTime dt) {
  final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
  final min = dt.minute.toString().padLeft(2, '0');
  final ampm = dt.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$min $ampm';
}
