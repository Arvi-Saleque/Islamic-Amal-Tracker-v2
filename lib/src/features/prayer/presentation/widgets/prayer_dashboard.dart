import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/prayer_time_models.dart';
import '../kaza_screen.dart';
import '../providers/expanded_prayer_log_controller.dart';
import 'prayer_checklist_title.dart';
import 'prayer_helpers.dart';
import 'prayer_log_card.dart';

class PrayerDashboard extends ConsumerWidget {
  const PrayerDashboard({
    required this.logs,
    required this.times,
    super.key,
  });

  final List<PrayerLog> logs;
  final DailyPrayerTimes times;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selectedLogId = ref.watch(expandedPrayerLogIdProvider);
    final expandedId = effectiveExpandedId(logs, selectedLogId);
    final completeFard = logs.where(isPrayerCompleted).length;
    final kaza = logs.where(isPrayerKaza).length;
    final missed = logs.where(isPrayerMissed).length;
    final jamaat = logs.where(isPrayerInCongregation).length;
    final progress = logs.isEmpty ? 0.0 : completeFard / logs.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPrayerProgressCard(
          context,
          completed: completeFard,
          total: logs.length,
          kaza: kaza,
          missed: missed,
          jamaat: jamaat,
          progress: progress,
        ),
        const SizedBox(height: AppSpacing.xl),
        PrayerChecklistTitle(title: l10n.prayerChecklist),
        const SizedBox(height: AppSpacing.md),
        for (final log in logs) ...[
          (() {
            final timeEntry = times.entries().firstWhere(
                  (e) => e.name == log.prayerName,
                  orElse: () => PrayerTimeEntry(
                    name: log.prayerName,
                    time: const TimeOfDay(hour: 0, minute: 0),
                  ),
                );
            return PrayerLogCard(
              log: log,
              timeOfDay: timeEntry.time,
              isExpanded: log.id == expandedId,
              onSelected: () =>
                  ref.read(expandedPrayerLogIdProvider.notifier).select(log.id),
            );
          })(),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

Widget _buildPrayerProgressCard(
  BuildContext context, {
  required int completed,
  required int total,
  required int kaza,
  required int missed,
  required int jamaat,
  required double progress,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final textTheme = Theme.of(context).textTheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final percent = (progress * 100).round();
  final screenWidth = MediaQuery.of(context).size.width;
  final isCompact = screenWidth < 380;

  return Container(
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: isDark ? tokens.cardBackground : const Color(0xFFFCFAF5),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.03),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ],
      border: Border.all(
        color: isDark ? tokens.borderColor : const Color(0xFFF3EAD1).withValues(alpha: 0.4),
        width: 1.0,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title
        Text(
          l10n.prayerProgress,
          style: textTheme.headlineMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w900,
            fontFamily: 'serif',
            fontSize: 22,
            height: 1.1,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Split Layout: Circular indicator on left, metrics and button on right
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left side: Premium Circular Progress Ring
            SizedBox(
              width: isCompact ? 86 : 100,
              height: isCompact ? 86 : 100,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Track
                  SizedBox(
                    width: isCompact ? 86 : 100,
                    height: isCompact ? 86 : 100,
                    child: CircularProgressIndicator(
                      value: 1.0,
                      strokeWidth: isCompact ? 7 : 8,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isDark ? tokens.cardBackgroundSoft : const Color(0xFFECE9E0),
                      ),
                    ),
                  ),
                  // Progress Ring with Rounded Cap
                  SizedBox(
                    width: isCompact ? 86 : 100,
                    height: isCompact ? 86 : 100,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: isCompact ? 7 : 8,
                      strokeCap: StrokeCap.round,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isDark ? tokens.primaryAccent : const Color(0xFFDCA100),
                      ),
                    ),
                  ),
                  // Inner Labels
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$percent%',
                        style: textTheme.headlineMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: isCompact ? 19 : 22,
                          fontFamily: 'serif',
                          height: 1.1,
                        ),
                      ),
                      Text(
                        '$completed / $total',
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: isCompact ? 10 : 11,
                        ),
                      ),
                      Text(
                        l10n.completed,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.textSecondary,
                          fontSize: isCompact ? 8 : 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(width: 14),

            // Middle Thin Divider
            Container(
              width: 1.0,
              height: 90,
              color: isDark ? tokens.borderColor : const Color(0xFFE6E3DA).withValues(alpha: 0.6),
            ),

            const SizedBox(width: 14),

            // Right side: 3 Metrics and Kaza Manager Button
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row of 3 mini metric cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildMiniMetricCard(
                          context,
                          icon: Icons.edit_calendar_outlined,
                          label: l10n.kaza,
                          value: '$kaza',
                          accentColor: const Color(0xFFC59B27),
                          isDark: isDark,
                          tokens: tokens,
                          isCompact: isCompact,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildMiniMetricCard(
                          context,
                          icon: Icons.error_outline_rounded,
                          label: l10n.missed,
                          value: '$missed',
                          accentColor: const Color(0xFFD35400),
                          isDark: isDark,
                          tokens: tokens,
                          isCompact: isCompact,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildMiniMetricCard(
                          context,
                          icon: Icons.people_outline_rounded,
                          label: l10n.congregation,
                          value: '$jamaat/$completed',
                          accentColor: const Color(0xFF486B5A),
                          isDark: isDark,
                          tokens: tokens,
                          isCompact: isCompact,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Kaza Manager Button
                  _buildKazaManagerButton(
                    context,
                    isDark: isDark,
                    tokens: tokens,
                    l10n: l10n,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget _buildMiniMetricCard(
  BuildContext context, {
  required IconData icon,
  required String label,
  required String value,
  required Color accentColor,
  required bool isDark,
  required AppThemeTokens tokens,
  required bool isCompact,
}) {
  final textTheme = Theme.of(context).textTheme;
  return Container(
    padding: EdgeInsets.symmetric(
      horizontal: isCompact ? 4 : 6,
      vertical: isCompact ? 8 : 10,
    ),
    decoration: BoxDecoration(
      color: isDark ? tokens.cardBackgroundSoft : Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: isDark ? tokens.borderColor : const Color(0xFFE6E3DA).withValues(alpha: 0.6),
        width: 1.0,
      ),
      boxShadow: [
        BoxShadow(
          color: tokens.shadowColor.withValues(alpha: isDark ? 0.05 : 0.02),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: Row(
      children: [
        Icon(
          icon,
          color: accentColor,
          size: isCompact ? 18 : 22,
        ),
        SizedBox(width: isCompact ? 4 : 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontSize: isCompact ? 9 : 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleMedium?.copyWith(
                  color: accentColor,
                  fontSize: isCompact ? 12 : 13.5,
                  fontWeight: FontWeight.w900,
                  fontFamily: 'serif',
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Widget _buildKazaManagerButton(
  BuildContext context, {
  required bool isDark,
  required AppThemeTokens tokens,
  required AppLocalizations l10n,
}) {
  return GestureDetector(
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const KazaScreen()),
    ),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isDark
            ? tokens.primaryAccent.withValues(alpha: 0.05)
            : const Color(0xFFFFFDF5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark
              ? tokens.primaryAccent.withValues(alpha: 0.25)
              : const Color(0xFFF3EAD1).withValues(alpha: 0.8),
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.assignment_outlined,
            color: isDark ? tokens.primaryAccent : const Color(0xFFC59B27),
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.kazaManager,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: isDark ? tokens.primaryAccent : const Color(0xFFC59B27),
            size: 16,
          ),
        ],
      ),
    ),
  );
}
