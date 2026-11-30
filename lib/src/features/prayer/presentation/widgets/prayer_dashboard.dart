import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_time_formatter.dart';
import '../../data/prayer_time_models.dart';
import '../kaza_screen.dart';
import '../providers/expanded_prayer_log_controller.dart';
import 'prayer_checklist_title.dart';
import '../../../stats/data/prayer_stats_rules.dart';
import '../../data/prayer_gender_service.dart';
import '../../domain/prayer_gender.dart';
import 'prayer_day_excused.dart';
import 'prayer_helpers.dart';
import 'prayer_log_card.dart';
import 'takbir_ula_card.dart';
import '../prayer_showcase.dart';
import '../../data/prayer_settings_repository.dart';
import '../../../../shared/widgets/layout/app_bottom_sheet.dart';

class PrayerDashboard extends ConsumerWidget {
  const PrayerDashboard({required this.logs, this.times, super.key});

  final List<PrayerLog> logs;
  final DailyPrayerTimes? times;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settingsAsync = ref.watch(prayerTimeSettingsProvider);
    final hasLocation = settingsAsync.value?.hasLocation ?? true;
    final selectedLogId = ref.watch(expandedPrayerLogIdProvider);
    final expandedId = effectiveExpandedId(logs, selectedLogId);
    // Excused prayers are left out of the day's progress, like in stats.
    final countable = logs.where((log) => !isPrayerExcusedLog(log)).toList();
    final completeFard = countable.where(isPrayerCompleted).length;
    final kaza = countable.where(isPrayerKaza).length;
    final missed = countable.where(isPrayerMissed).length;
    // A woman: prayed at the start of the time instead of in congregation.
    final gender = ref.watch(prayerGenderProvider).value;
    final female = gender == PrayerGender.female;
    final split = jamaatSplitApplies(
      gender,
      ref.watch(prayerJamaatSplitProvider).value ?? false,
    );
    final jamaat = female
        ? countable.where(isPrayerOnTime).length
        : countable.where(isPrayerInCongregation).length;

    double score = 0.0;
    for (final log in countable) {
      if (isPrayerCompleted(log) || isPrayerKaza(log)) {
        // The stats rule, so the page and the stats agree.
        score += prayedFardScore(
          isJumuah: log.isJumuah,
          fardStatus: log.fardStatus,
          punctualityStatus: log.punctualityStatus,
          jamaatStatus: log.jamaatStatus,
        );
      }
    }

    final progress = countable.isEmpty
        ? 0.0
        : (score / countable.length).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPrayerProgressCard(
          context,
          completed: completeFard,
          total: countable.length,
          kaza: kaza,
          missed: missed,
          jamaat: jamaat,
          female: female,
          split: split,
          progress: progress,
          hasLocation: hasLocation,
        ),
        const SizedBox(height: AppSpacing.xl),
        // Takbir-e-ula 40 days (J4): a man with the jamaat split, on today.
        if (split && logs.isNotEmpty && _isToday(logs.first.prayerDate)) ...[
          const TakbirUlaCard(),
          const SizedBox(height: AppSpacing.lg),
        ],
        PrayerChecklistTitle(title: l10n.prayerChecklist),
        const SizedBox(height: AppSpacing.md),
        if (excusedAllowedFor(gender)) ...[
          PrayerDayExcusedCard(logs: logs),
          const SizedBox(height: AppSpacing.md),
        ],
        for (final log in logs) ...[
          (() {
            final matched =
                times?.entries().where((e) => e.name == log.prayerName) ?? [];
            final timeOfDay = matched.isNotEmpty ? matched.first.time : null;
            return PrayerLogCard(
              log: log,
              timeOfDay: timeOfDay,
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
  required bool female,
  required bool split,
  required double progress,
  required bool hasLocation,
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
      color: tokens.cardBackground,
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: tokens.shadowColor.withValues(alpha: isDark ? 0.2 : 0.03),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ],
      border: Border.all(
        color: tokens.borderColor.withValues(alpha: 0.3),
        width: 1.0,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.prayerProgress,
              style: textTheme.headlineMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 22,
                height: 1.1,
              ),
            ),
            PrayerShowcase.buildTarget(
              context,
              stepIndex: 4, // 1: prayer times, 2: track, 3: missed, 4: scoring
              hasLocation: hasLocation,
              borderRadius: BorderRadius.circular(20),
              child: IconButton(
                icon: Icon(
                  Icons.info_outline_rounded,
                  color: tokens.textSecondary,
                ),
                onPressed: () => _showScoringInfoSheet(
                  context,
                  tokens,
                  female: female,
                  split: split,
                ),
                tooltip: l10n.scoringSystemTitle,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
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
                        tokens.cardBackgroundSoft,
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
                        tokens.primaryAccent,
                      ),
                    ),
                  ),
                  // Inner Labels
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        AppTimeFormatter.localizeDigits(
                          '$percent%',
                          l10n.localeName,
                        ),
                        style: textTheme.headlineMedium?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: isCompact ? 19 : 22,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        AppTimeFormatter.localizeDigits(
                          '$completed / $total',
                          l10n.localeName,
                        ),
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: isCompact ? 10 : 11,
                        ),
                      ),
                      Text(
                        l10n.completed,
                        style: textTheme.labelSmall?.copyWith(
                          color: tokens.textSecondary,
                          fontSize: isCompact ? 8 : 9,
                          fontWeight: FontWeight.w700,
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
              color: tokens.borderColor.withValues(alpha: 0.3),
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
                          value: AppTimeFormatter.localizeDigits(
                            '$kaza',
                            l10n.localeName,
                          ),
                          accentColor: tokens.primaryAccent,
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
                          value: AppTimeFormatter.localizeDigits(
                            '$missed',
                            l10n.localeName,
                          ),
                          accentColor: tokens.dangerColor,
                          isDark: isDark,
                          tokens: tokens,
                          isCompact: isCompact,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildMiniMetricCard(
                          context,
                          icon: female
                              ? Icons.schedule_rounded
                              : Icons.people_outline_rounded,
                          label: female ? l10n.awal : l10n.jamaah,
                          value: AppTimeFormatter.localizeDigits(
                            '$jamaat/$completed',
                            l10n.localeName,
                          ),
                          accentColor: tokens.primaryAccent,
                          isDark: isDark,
                          tokens: tokens,
                          isCompact: isCompact,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Kaza Manager Button
                  PrayerShowcase.buildTarget(
                    context,
                    stepIndex: 3, // Kaza manager is step 3 (Missed Prayers)
                    hasLocation: hasLocation,
                    borderRadius: BorderRadius.circular(12),
                    child: _buildKazaManagerButton(
                      context,
                      isDark: isDark,
                      tokens: tokens,
                      l10n: l10n,
                    ),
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
      horizontal: isCompact ? 4 : 8,
      vertical: isCompact ? 8 : 12,
    ),
    decoration: BoxDecoration(
      color: tokens.cardBackgroundSoft,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: tokens.borderColor.withValues(alpha: 0.3),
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
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: accentColor, size: isCompact ? 16 : 20),
        const SizedBox(height: 6),
        Text(
          value,
          maxLines: 1,
          style: textTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontSize: isCompact ? 13 : 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontSize: isCompact ? 9 : 10,
            fontWeight: FontWeight.w700,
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
    onTap: () => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const KazaScreen())),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.primaryAccent.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: tokens.primaryAccent.withValues(alpha: 0.25),
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.assignment_outlined,
            color: tokens.primaryAccent,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.kazaManager,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: tokens.primaryAccent,
            size: 16,
          ),
        ],
      ),
    ),
  );
}

/// The scores (prayer_stats_rules.dart): a woman's prayer at the start of
/// its time is 1, she has no jamaat row (gender plan, 2026-11-17).
void _showScoringInfoSheet(
  BuildContext context,
  AppThemeTokens tokens, {
  required bool female,
  required bool split,
}) {
  showAppBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: tokens.bottomSheetBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      final textTheme = Theme.of(context).textTheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.stars_rounded,
                    color: tokens.primaryAccent,
                    size: 28,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Text(
                    l10n.scoringSystemTitle,
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.scoringSystemDescription,
                style: textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                  height: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (split) ...[
                _buildScoreRow(
                  context,
                  tokens,
                  l10n.fardTakbirUla,
                  AppTimeFormatter.localizeDigits(
                    '+1.0 (20%)',
                    AppLocalizations.of(context).localeName,
                  ),
                  Icons.groups_rounded,
                  tokens.successColor,
                ),
                _buildScoreRow(
                  context,
                  tokens,
                  l10n.fardMasbuq,
                  AppTimeFormatter.localizeDigits(
                    '+0.8 (16%)',
                    AppLocalizations.of(context).localeName,
                  ),
                  Icons.group_add_rounded,
                  tokens.successColor,
                ),
              ] else if (!female)
                _buildScoreRow(
                  context,
                  tokens,
                  l10n.scoringJamaah,
                  AppTimeFormatter.localizeDigits(
                    '+1.0 (20%)',
                    AppLocalizations.of(context).localeName,
                  ),
                  Icons.groups_rounded,
                  tokens.successColor,
                ),
              _buildScoreRow(
                context,
                tokens,
                female ? l10n.scoringAwalOnTime : l10n.scoringAwalAlone,
                AppTimeFormatter.localizeDigits(
                  female ? '+1.0 (20%)' : '+0.5 (10%)',
                  AppLocalizations.of(context).localeName,
                ),
                Icons.person_outline_rounded,
                tokens.primaryAccent,
              ),
              _buildScoreRow(
                context,
                tokens,
                l10n.scoringLate,
                AppTimeFormatter.localizeDigits(
                  '+0.5 (10%)',
                  AppLocalizations.of(context).localeName,
                ),
                Icons.hourglass_bottom_rounded,
                tokens.primaryAccent,
              ),
              _buildScoreRow(
                context,
                tokens,
                l10n.scoringKaza,
                AppTimeFormatter.localizeDigits(
                  '+0.3 (6%)',
                  AppLocalizations.of(context).localeName,
                ),
                Icons.schedule_rounded,
                tokens.warning,
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.primaryAccent,
                    foregroundColor: tokens.textInverse,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: Text(
                    l10n.scoringGotIt,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

Widget _buildScoreRow(
  BuildContext context,
  AppThemeTokens tokens,
  String label,
  String value,
  IconData icon,
  Color iconColor,
) {
  final textTheme = Theme.of(context).textTheme;
  return Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            label,
            style: textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
        ),
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: tokens.textPrimary,
          ),
        ),
      ],
    ),
  );
}

bool _isToday(DateTime day) {
  final now = DateTime.now();
  return day.year == now.year && day.month == now.month && day.day == now.day;
}
