import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import 'reminder_schedule_helpers.dart';

class ReminderHeroPanel extends StatelessWidget {
  const ReminderHeroPanel({
    required this.activeCount,
    required this.todayCount,
    required this.notificationsEnabled,
    required this.onNewReminder,
    required this.onQuickPresets,
    this.nextReminder,
    super.key,
  });

  final int activeCount;
  final int todayCount;
  final bool notificationsEnabled;
  final ReminderRule? nextReminder;
  final VoidCallback onNewReminder;
  final VoidCallback onQuickPresets;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = tokens.settingsAccent;
    final gold = tokens.primaryAccent;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            gold.withValues(alpha: isDark ? 0.14 : 0.08),
            accent.withValues(alpha: isDark ? 0.2 : 0.1),
            tokens.cardBackground,
            tokens.cardBackgroundSoft,
          ],
          stops: const [0, 0.25, 0.65, 1],
        ),
        border: Border.all(
          color: gold.withValues(alpha: isDark ? 0.32 : 0.22),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: gold.withValues(alpha: 0.1),
            blurRadius: 28,
            spreadRadius: 0,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: accent.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          IgnorePointer(
            ignoring: true,
            child: Positioned.fill(
              child: CustomPaint(
                painter: _NoorOrbitPainter(
                  accent: accent,
                  gold: gold,
                  isDark: isDark,
                ),
              ),
            ),
          ),
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              right: -20,
              top: -32,
              child: Icon(
                Icons.notifications_active_rounded,
                size: 140,
                color: accent.withValues(alpha: isDark ? 0.1 : 0.05),
              ),
            ),
          ),
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              left: -14,
              bottom: -18,
              child: Icon(
                Icons.nightlight_round,
                size: 96,
                color: gold.withValues(alpha: 0.1),
              ),
            ),
          ),
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              right: 28,
              top: 22,
              child: _OrbitRing(
                size: 76,
                color: gold.withValues(alpha: 0.18),
                strokeWidth: 1.5,
              ),
            ),
          ),
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              right: 46,
              top: 40,
              child: _OrbitRing(size: 40, color: accent.withValues(alpha: 0.2)),
            ),
          ),
          IgnorePointer(
            ignoring: true,
            child: Positioned(
              right: 14,
              bottom: 14,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      gold.withValues(alpha: 0.2),
                      gold.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.noorReminderHub,
                            style: textTheme.headlineSmall?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.remindersActiveToday(todayCount),
                            style: textTheme.bodyMedium?.copyWith(
                              color: tokens.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Container(
                            height: 2,
                            width: 72,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  gold.withValues(alpha: 0.7),
                                  accent.withValues(alpha: 0.2),
                                  Colors.transparent,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            children: [
                              _StatusPill(
                                icon: Icons.notifications_active_rounded,
                                label: l10n.activeReminders,
                                value: activeCount.toString(),
                                accent: accent,
                              ),
                              _StatusPill(
                                icon: notificationsEnabled
                                    ? Icons.check_circle_rounded
                                    : Icons.notifications_off_rounded,
                                label: notificationsEnabled
                                    ? l10n.notificationsReady
                                    : l10n.notificationsBlocked,
                                accent: notificationsEnabled
                                    ? tokens.successColor
                                    : tokens.dangerColor,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            gold.withValues(alpha: 0.22),
                            accent.withValues(alpha: 0.14),
                          ],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(color: gold.withValues(alpha: 0.35)),
                        boxShadow: [
                          BoxShadow(
                            color: gold.withValues(alpha: 0.2),
                            blurRadius: 14,
                            spreadRadius: 0,
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.notifications_active_rounded,
                        color: gold,
                        size: 28,
                      ),
                    ),
                  ],
                ),
                if (nextReminder != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  _NextMiniPreview(reminder: nextReminder!, accent: accent),
                ],
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: PremiumPillButton(
                        label: l10n.newReminder,
                        leadingIcon: Icons.add_rounded,
                        accentColor: accent,
                        onPressed: onNewReminder,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: PremiumPillButton(
                        label: l10n.quickPresets,
                        leadingIcon: Icons.auto_awesome_rounded,
                        accentColor: gold,
                        onPressed: onQuickPresets,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OrbitRing extends StatelessWidget {
  const _OrbitRing({
    required this.size,
    required this.color,
    this.strokeWidth = 1,
  });

  final double size;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: strokeWidth),
      ),
    );
  }
}

class _NoorOrbitPainter extends CustomPainter {
  _NoorOrbitPainter({
    required this.accent,
    required this.gold,
    required this.isDark,
  });

  final Color accent;
  final Color gold;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.82, size.height * 0.28);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (var i = 0; i < 3; i++) {
      final radius = 36.0 + i * 22;
      paint.color = (i.isEven ? gold : accent).withValues(
        alpha: isDark ? 0.08 - i * 0.015 : 0.05 - i * 0.01,
      );
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi * 0.15,
        math.pi * 0.55,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _NoorOrbitPainter oldDelegate) => false;
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.label,
    required this.accent,
    this.value,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            accent.withValues(alpha: 0.12),
            accent.withValues(alpha: 0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(tokens.pillRadius),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: accent),
          const SizedBox(width: 4),
          if (value != null) ...[
            Text(
              value!,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: tokens.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NextMiniPreview extends StatelessWidget {
  const _NextMiniPreview({required this.reminder, required this.accent});

  final ReminderRule reminder;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final schedule = formatReminderFullScheduleSummary(context, reminder);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            accent.withValues(alpha: 0.08),
            tokens.elevatedCardBackground,
          ],
        ),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [accent, accent.withValues(alpha: 0.4)],
                ),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(tokens.cardRadius),
                  bottomLeft: Radius.circular(tokens.cardRadius),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Icon(
                      Icons.access_time_filled_rounded,
                      size: 18,
                      color: accent,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.nextReminder,
                            style: TextStyle(
                              color: accent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            reminder.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (schedule.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              schedule,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: tokens.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
