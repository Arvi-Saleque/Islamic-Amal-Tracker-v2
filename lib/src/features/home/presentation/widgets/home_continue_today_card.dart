import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/prayer_name_localizer.dart';
import '../../../prayer/domain/prayer_window_resolver.dart';
import '../models/home_dashboard_data.dart';
import '../providers/home_dashboard_provider.dart';

class HomeContinueTodayCard extends ConsumerWidget {
  const HomeContinueTodayCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    final prayer = ref.watch(homePrayerSummaryProvider).asData?.value;
    final prayerHero = ref.watch(homePrayerHeroProvider);
    final amal = ref.watch(homeAmalSummaryProvider).asData?.value;
    final dhikr = ref.watch(homeDhikrSummaryProvider).asData?.value;

    final action = _resolveAction(
      context,
      prayer,
      prayerHero,
      amal,
      dhikr,
      l10n,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go(action.route),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: Ink(
          decoration: BoxDecoration(
            color: tokens.homeContinueCardBackground,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: tokens.borderColor, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: tokens.shadowColor.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              // Left Icon Frame (Prayer Mat inside double circle)
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: tokens.cardBackground,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: tokens.shadowColor.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const PrayerMatIcon(size: 26),
              ),
              const SizedBox(width: 16),

              // Text Description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.homeContinueTodayTitle.toUpperCase(),
                      style: TextStyle(
                        color: tokens.primaryAccent,
                        fontWeight: FontWeight.w800,
                        fontSize: 10.5,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      action.title,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15.5,
                        letterSpacing: -0.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 1),
                    Text(
                      action.subtitle,
                      style: TextStyle(
                        color: tokens.textSecondary,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),

              // Right Chevron Gold Round Action Button
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tokens.primaryAccent,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: tokens.primaryAccent.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.arrow_forward_rounded,
                  color: tokens.textInverse,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PrayerMatIcon extends StatelessWidget {
  const PrayerMatIcon({super.key, this.size = 24, this.color});
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final finalColor = color ?? context.tokens.primaryAccent;
    return CustomPaint(
      size: Size(size, size),
      painter: _PrayerMatPainter(color: finalColor),
    );
  }
}

class _PrayerMatPainter extends CustomPainter {
  const _PrayerMatPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    // Draw main mat rectangle in the center
    final matRect = Rect.fromLTWH(w * 0.18, h * 0.1, w * 0.64, h * 0.8);
    canvas.drawRRect(
      RRect.fromRectAndRadius(matRect, const Radius.circular(3.5)),
      fillPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(matRect, const Radius.circular(3.5)),
      paint,
    );

    // Draw arch/mihrab inside
    final archPath = Path()
      ..moveTo(w * 0.34, h * 0.72)
      ..lineTo(w * 0.34, h * 0.38)
      ..cubicTo(w * 0.34, h * 0.24, w * 0.66, h * 0.24, w * 0.66, h * 0.38)
      ..lineTo(w * 0.66, h * 0.72)
      ..close();
    canvas.drawPath(archPath, paint);

    // Draw fringed details at top & bottom margins
    for (double x = w * 0.24; x <= w * 0.76; x += w * 0.12) {
      canvas.drawLine(Offset(x, h * 0.04), Offset(x, h * 0.1), paint);
      canvas.drawLine(Offset(x, h * 0.9), Offset(x, h * 0.96), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ContinueAction {
  const _ContinueAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.route,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;
}

_ContinueAction _resolveAction(
  BuildContext context,
  HomePrayerSummary? prayer,
  HomePrayerHeroState prayerHero,
  HomeAmalSummary? amal,
  HomeDhikrSummary? dhikr,
  AppLocalizations l10n,
) {
  final prayerItem = _nextPrayerCandidate(prayer, prayerHero);
  if (prayerItem != null) {
    final prayerName = PrayerNameLocalizer.localize(
      context,
      prayerItem.type.name,
    );
    return _ContinueAction(
      icon: Icons.mosque_outlined,
      title: l10n.homeContinueCompletePrayer(prayerName),
      subtitle: l10n.homeContinuePrayerSubtitle,
      route: '/prayer',
    );
  }

  final amalItem = _nextAmalCandidate(amal);
  if (amalItem != null) {
    return _ContinueAction(
      icon: Icons.checklist_rounded,
      title: amalItem.isPartial
          ? l10n.homeContinueItem(amalItem.name)
          : l10n.homeContinueCompleteItem(amalItem.name),
      subtitle: l10n.homeContinueAmalSubtitle,
      route: '/amal',
    );
  }

  final dhikrItem = _nextDhikrCandidate(dhikr);
  if (dhikrItem != null) {
    return _ContinueAction(
      icon: Icons.repeat_rounded,
      title: l10n.homeContinueItem(dhikrItem.name),
      subtitle: l10n.homeContinueDhikrSubtitle,
      route: '/dhikr',
    );
  }

  return _ContinueAction(
    icon: Icons.check_circle_outline_rounded,
    title: l10n.homeContinueDoneTitle,
    subtitle: l10n.homeContinueDoneSubtitle,
    route: '/',
  );
}

HomePrayerItem? _nextPrayerCandidate(
  HomePrayerSummary? prayer,
  HomePrayerHeroState prayerHero,
) {
  if (prayer == null) return null;

  final currentWindow = prayerHero.currentWindowType;
  if (currentWindow == null) return null;

  final fardType = _fardTypeFromWindowType(currentWindow);
  if (fardType == null) return null;

  for (final item in prayer.prayers) {
    final matchesName =
        item.type == fardType ||
        (fardType == HomePrayerType.dhuhr &&
            item.type == HomePrayerType.jumuah);
    if (matchesName && item.status == FardStatus.notMarked) {
      return item;
    }
  }

  return null;
}

HomePrayerType? _fardTypeFromWindowType(PrayerWindowType type) {
  switch (type) {
    case PrayerWindowType.fajr:
      return HomePrayerType.fajr;
    case PrayerWindowType.dhuhr:
      return HomePrayerType.dhuhr;
    case PrayerWindowType.asr:
      return HomePrayerType.asr;
    case PrayerWindowType.maghrib:
      return HomePrayerType.maghrib;
    case PrayerWindowType.isha:
      return HomePrayerType.isha;
    default:
      return null;
  }
}

HomeAmalItem? _nextAmalCandidate(HomeAmalSummary? amal) {
  if (amal == null || amal.completed >= amal.total) return null;
  return amal.topItems.firstOrNull;
}

HomeDhikrItem? _nextDhikrCandidate(HomeDhikrSummary? dhikr) {
  if (dhikr == null || dhikr.allItemsCompleted || dhikr.totalItems == 0) {
    return null;
  }
  return dhikr.topActiveItems.firstOrNull;
}
