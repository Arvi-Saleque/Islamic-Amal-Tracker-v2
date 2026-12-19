import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_enums.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../prayer/domain/takbir_ula_streak.dart';
import '../../stats/data/prayer_stats_rules.dart';
import '../../stats/data/stats_models.dart';
import '../../stats/presentation/stats_screen.dart';
import '../data/partner_access_models.dart';
import '../data/partner_sharing_repository.dart';
import '../domain/shared_day_report.dart';
import 'partner_access_format.dart';
import 'providers/partner_access_providers.dart';
import 'widgets/access_choice_editor.dart';

/// Days a friend can see at once: today and the 30 before (one request).
const sharedDaysWindow = 31;

/// A friend's day in detail, read-only: "দিন" (one day) and "সপ্তাহ ও মাস".
/// With [previewViewerId] it shows the user's own days the way that friend
/// sees them (the owner's "প্রিভিউ").
class SharedDayScreen extends ConsumerStatefulWidget {
  const SharedDayScreen({
    required this.ownerId,
    required this.ownerName,
    this.previewViewerId,
    this.initialDay,
    super.key,
  });

  final String ownerId;

  /// The friend's name (in a preview: the friend who would look).
  final String ownerName;
  final String? previewViewerId;
  final DateTime? initialDay;

  bool get isPreview => previewViewerId != null;

  @override
  ConsumerState<SharedDayScreen> createState() => _SharedDayScreenState();
}

class _SharedDayScreenState extends ConsumerState<SharedDayScreen> {
  late final DateTime _today = AppDateUtils.dateOnly(DateTime.now());
  late DateTime _day = AppDateUtils.dateOnly(widget.initialDay ?? _today);
  bool _weekTab = false;

  SharedDaysQuery get _query => (
    ownerId: widget.ownerId,
    from: AppDateUtils.addCalendarDays(_today, -(sharedDaysWindow - 1)),
    to: _today,
    previewViewerId: widget.previewViewerId,
  );

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final shared = ref.watch(sharedDaysProvider(_query));

    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: Colors.transparent,
        title: Text(
          widget.isPreview
              ? l10n.partnerAccessPreviewTitle(widget.ownerName)
              : l10n.partnerAccessDayTitle(widget.ownerName),
        ),
      ),
      body: RefreshIndicator(
        color: tokens.primaryAccent,
        onRefresh: () => ref.refresh(sharedDaysProvider(_query).future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          children: [
            PremiumSegmentedControl<bool>(
              value: _weekTab,
              accent: tokens.primaryAccent,
              options: [
                PremiumSegmentedOption(
                  value: false,
                  label: l10n.partnerAccessTabDay,
                ),
                PremiumSegmentedOption(
                  value: true,
                  label: l10n.partnerAccessTabWeek,
                ),
              ],
              onChanged: (value) => setState(() => _weekTab = value),
            ),
            const SizedBox(height: AppSpacing.md),
            ...shared.when(
              skipLoadingOnRefresh: true,
              loading: () => const [
                Padding(
                  padding: EdgeInsets.all(AppSpacing.xxl),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (error, _) => [
                _SharedErrorState(
                  error: error,
                  name: widget.ownerName,
                  onRetry: () => ref.invalidate(sharedDaysProvider(_query)),
                ),
              ],
              data: (days) => [
                _ReadOnlyBanner(shared: days),
                const SizedBox(height: AppSpacing.md),
                if (_weekTab)
                  _SharedWeekView(
                    shared: days,
                    today: _today,
                    onOpenDay: (day) => setState(() {
                      _day = day;
                      _weekTab = false;
                    }),
                  )
                else ...[
                  _DayStrip(
                    shared: days,
                    today: _today,
                    selected: _day,
                    onSelected: (day) => setState(() => _day = day),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _SharedDayView(
                    shared: days,
                    date: _day,
                    name: widget.ownerName,
                    isPreview: widget.isPreview,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SharedErrorState extends StatelessWidget {
  const _SharedErrorState({
    required this.error,
    required this.name,
    required this.onRetry,
  });

  final Object error;
  final String name;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final reason = error is PartnerSharingException
        ? (error as PartnerSharingException).reason
        : null;
    final (text, retry) = switch (reason) {
      PartnerSharingFailureReason.fullAccessNotGranted => (
        l10n.partnerAccessRevoked(name),
        false,
      ),
      PartnerSharingFailureReason.accessBlocked => (
        l10n.partnerAccessBlockedError,
        false,
      ),
      PartnerSharingFailureReason.noInternet => (
        l10n.partnerAccessOffline,
        true,
      ),
      _ => (l10n.partnerAccessLoadError, true),
    };
    final detail = sharedDaysErrorDetail(error);
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Icon(
            retry ? Icons.cloud_off_rounded : Icons.lock_outline_rounded,
            color: tokens.textMuted,
            size: AppIconSizes.lg,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            text,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: tokens.textSecondary),
          ),
          if (detail != null) ...[
            const SizedBox(height: AppSpacing.xs),
            SelectableText(
              detail,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: tokens.textMuted),
            ),
          ],
          if (retry) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: onRetry,
              child: Text(l10n.partnerAccessRetry),
            ),
          ],
        ],
      ),
    );
  }
}

/// The server's own words for an unexpected failure (a database error, a
/// bad answer), small under the message, so a report can say what went
/// wrong. Known reasons (offline, not shared, blocked) need none.
@visibleForTesting
String? sharedDaysErrorDetail(Object error) {
  if (error is! PartnerSharingException) return null;
  if (error.reason != PartnerSharingFailureReason.rpcError &&
      error.reason != PartnerSharingFailureReason.invalidResponse) {
    return null;
  }
  final text = (error.cause ?? error.message).toString().trim();
  if (text.isEmpty) return null;
  return text.length > 200 ? '${text.substring(0, 200)}…' : text;
}

class _ReadOnlyBanner extends StatelessWidget {
  const _ReadOnlyBanner({required this.shared});

  final SharedDays shared;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final last = shared.lastUpdate;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tokens.infoColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.infoColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.visibility_outlined,
            size: AppIconSizes.sm,
            color: tokens.infoColor,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              last == null
                  ? l10n.partnerAccessReadOnlyNoTime
                  : l10n.partnerAccessReadOnly(
                      l10n.whenLabel(last, DateTime.now()),
                    ),
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Seven days to pick from; the picked one is always in the strip.
class _DayStrip extends StatelessWidget {
  const _DayStrip({
    required this.shared,
    required this.today,
    required this.selected,
    required this.onSelected,
  });

  final SharedDays shared;
  final DateTime today;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final last = today.difference(selected).inDays > 6
        ? AppDateUtils.addCalendarDays(selected, 3)
        : today;
    final days = [
      for (var i = 6; i >= 0; i--) AppDateUtils.addCalendarDays(last, -i),
    ];
    return Row(
      children: [
        for (final day in days)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Builder(
                builder: (context) {
                  final isSelected = AppDateUtils.isSameDate(day, selected);
                  final locked = shared.dayOf(day)?.locked ?? true;
                  final color = isSelected
                      ? tokens.textInverse
                      : locked
                      ? tokens.textMuted
                      : tokens.textPrimary;
                  return Material(
                    color: isSelected
                        ? tokens.primaryAccent
                        : tokens.cardBackground,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      side: BorderSide(
                        color: isSelected
                            ? tokens.primaryAccent
                            : tokens.borderColor,
                      ),
                    ),
                    child: InkWell(
                      key: ValueKey('shared-day-${formatPartnerDate(day)}'),
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      onTap: () => onSelected(day),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Column(
                          children: [
                            Text(
                              l10n.weekdayShort(day),
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: textTheme.labelMedium?.copyWith(
                                color: color,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.digits(day.day),
                              style: textTheme.titleSmall?.copyWith(
                                color: color,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _SharedDayView extends StatelessWidget {
  const _SharedDayView({
    required this.shared,
    required this.date,
    required this.name,
    required this.isPreview,
  });

  final SharedDays shared;
  final DateTime date;
  final String name;
  final bool isPreview;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final day = shared.dayOf(date);
    if (day == null || day.locked) {
      final from = shared.shareFrom;
      return PartnerAccessNeverNote(
        text: from == null || isPreview
            ? l10n.partnerAccessLegendNotShared
            : l10n.partnerAccessLockedDay(
                l10n.dayMonth(date),
                name,
                l10n.dayMonth(from),
              ),
      );
    }
    final report = sharedDayReport(day, shared);
    final counts = SharedDayCounts.of(report);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.weekdayDayMonth(date),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _SummaryCard(shared: shared, report: report, counts: counts),
        if (shared.shares(PartnerAccessScope.prayer)) ...[
          const SizedBox(height: AppSpacing.md),
          _PrayerCard(shared: shared, day: day),
        ],
        if (shared.shares(PartnerAccessScope.amal))
          DayDetailSection(
            title: l10n.statsAccordionAmal,
            icon: StatsSectionType.dailyAmal.icon,
            accent: tokens.amalAccent,
            initiallyExpanded: true,
            children: report.amals.isEmpty
                ? [
                    DayDetailEmptyRow(
                      message: l10n.partnerAccessNothingRecorded,
                    ),
                  ]
                : [
                    for (final record in report.amals)
                      DayAmalRecordCard(record: record),
                  ],
          ),
        if (shared.shares(PartnerAccessScope.dhikr))
          DayDetailSection(
            title: l10n.statsAccordionDhikr,
            icon: StatsSectionType.dhikr.icon,
            accent: tokens.dhikrAccent,
            children: report.dhikrs.isEmpty
                ? [
                    DayDetailEmptyRow(
                      message: l10n.partnerAccessNothingRecorded,
                    ),
                  ]
                : [
                    for (final record in report.dhikrs)
                      DayDhikrRecordCard(record: record),
                  ],
          ),
        if (shared.shares(PartnerAccessScope.reading))
          DayDetailSection(
            title: l10n.statsAccordionReading,
            icon: StatsSectionType.reading.icon,
            accent: tokens.readingAccent,
            children: report.readings.isEmpty
                ? [
                    DayDetailEmptyRow(
                      message: l10n.partnerAccessNothingRecorded,
                    ),
                  ]
                : [
                    for (final record in report.readings)
                      DayReadingRecordCard(record: record),
                  ],
          ),
        if (shared.shares(PartnerAccessScope.kaza))
          DayDetailSection(
            title: StatsSectionType.kaza.label(l10n),
            icon: StatsSectionType.kaza.icon,
            accent: tokens.warningColor,
            children: [
              _InfoLine(
                icon: Icons.history_rounded,
                text: l10n.partnerAccessKazaLeft(
                  l10n.digits(
                    shared.kazaBalance.fold<int>(0, (sum, k) => sum + k.count),
                  ),
                ),
              ),
              if (report.kazaLogs.isNotEmpty)
                for (final record in report.kazaLogs)
                  DayKazaRecordCard(record: record),
            ],
          ),
        if (shared.shares(PartnerAccessScope.routine))
          DayDetailSection(
            title: l10n.partnerScopeRoutine,
            icon: Icons.view_timeline_outlined,
            accent: tokens.primaryAccent,
            children: [
              if (day.blocks.isEmpty && day.habits.isEmpty)
                DayDetailEmptyRow(message: l10n.partnerAccessNothingRecorded),
              for (final block in day.blocks)
                _StatusLine(title: block.title, status: block.status),
              if (day.habits.isNotEmpty) ...[
                _SubHeader(text: l10n.partnerAccessHabits),
                for (final habit in day.habits)
                  _StatusLine(
                    title: habit.title,
                    status: habit.done ? 'done' : null,
                  ),
              ],
            ],
          ),
        if (shared.shares(PartnerAccessScope.goals))
          DayDetailSection(
            title: l10n.partnerScopeGoals,
            icon: Icons.flag_outlined,
            accent: tokens.secondaryAccent,
            children: [
              _InfoLine(
                icon: Icons.timer_outlined,
                text: l10n.partnerAccessFocusMinutes(
                  l10n.digits(day.focusMinutes),
                ),
              ),
              for (final goal in shared.goals)
                _StatusLine(
                  title: goal.title,
                  status: goal.done ? 'done' : null,
                  trailing: l10n.partnerAccessGoalTasks(
                    l10n.digits(goal.tasksDone),
                    l10n.digits(goal.tasksTotal),
                  ),
                ),
              if (day.tasks.isNotEmpty) ...[
                _SubHeader(text: l10n.partnerAccessTodayTasks),
                for (final task in day.tasks)
                  _StatusLine(
                    title: task.title,
                    status: task.done ? 'done' : null,
                  ),
              ],
            ],
          ),
        const SizedBox(height: AppSpacing.md),
        if (shared.shares(PartnerAccessScope.mood))
          _MoodCard(day: day)
        else if (!isPreview)
          PartnerAccessNeverNote(text: l10n.partnerAccessMoodNotShared(name)),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.shared,
    required this.report,
    required this.counts,
  });

  final SharedDays shared;
  final DayDetailReport report;
  final SharedDayCounts counts;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final summary = report.summary;
    final tiles = <Widget>[
      if (shared.shares(PartnerAccessScope.prayer))
        _Tile(
          label: StatsSectionType.prayer.label(l10n),
          value:
              '${l10n.digits(counts.prayersDone)}/${l10n.digits(counts.prayersCounted)}',
          accent: tokens.prayerAccent,
        ),
      if (shared.shares(PartnerAccessScope.amal))
        _Tile(
          label: StatsSectionType.dailyAmal.label(l10n),
          value:
              '${l10n.digits(counts.amalDone)}/${l10n.digits(counts.amalTotal)}',
          accent: tokens.amalAccent,
        ),
      if (shared.shares(PartnerAccessScope.dhikr))
        _Tile(
          label: StatsSectionType.dhikr.label(l10n),
          value:
              '${l10n.digits(counts.dhikrDone)}/${l10n.digits(counts.dhikrTotal)}',
          accent: tokens.dhikrAccent,
        ),
      if (shared.shares(PartnerAccessScope.reading))
        _Tile(
          label: l10n.partnerAccessTileQuran,
          value: l10n.partnerAccessMinutes(l10n.digits(counts.readingMinutes)),
          accent: tokens.readingAccent,
        ),
    ];
    return PremiumCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                summary.targetCount == 0
                    ? '–'
                    : l10n.digits('${summary.progressPercent}%'),
                style: textTheme.headlineMedium?.copyWith(
                  color: tokens.primaryAccent,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: LinearProgressIndicator(
                    value: summary.overallProgress.clamp(0.0, 1.0),
                    minHeight: 8,
                    color: tokens.progressFill,
                    backgroundColor: tokens.progressTrack,
                  ),
                ),
              ),
            ],
          ),
          if (tiles.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < tiles.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.sm),
                  Expanded(child: tiles[i]),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, required this.accent});

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelMedium?.copyWith(color: tokens.textMuted),
          ),
        ],
      ),
    );
  }
}

/// The five prayers, one line each; a sister's excused prayer is only
/// "হিসাবে নেই" (no reason shown).
class _PrayerCard extends StatelessWidget {
  const _PrayerCard({required this.shared, required this.day});

  final SharedDays shared;
  final SharedDay day;

  @override
  Widget build(BuildContext context) {
    final byKey = {for (final prayer in day.prayers) prayer.key: prayer};
    return PremiumCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Column(
        children: [
          for (var i = 0; i < sharedPrayerKeys.length; i++) ...[
            if (i > 0) Divider(height: 1, color: context.tokens.dividerColor),
            _PrayerRow(
              prayerKey: sharedPrayerKeys[i],
              prayer: byKey[sharedPrayerKeys[i]],
              shared: shared,
            ),
          ],
        ],
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.prayerKey,
    required this.prayer,
    required this.shared,
  });

  final String prayerKey;
  final SharedPrayer? prayer;
  final SharedDays shared;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final prayer = this.prayer;
    final status = prayer?.mainStatus ?? FardStatus.notMarked.value;
    final jamaatShared = shared.shares(PartnerAccessScope.jamaat);
    final chips = <(String, Color)>[];
    var icon = Icons.radio_button_unchecked_rounded;
    var iconColor = tokens.textMuted;

    final prayed =
        status == FardStatus.prayed.value ||
        status == JumuahStatus.prayedJumuah.value ||
        status == JumuahStatus.prayedDhuhrInstead.value;
    if (status == FardStatus.excused.value) {
      chips.add((l10n.partnerAccessNotCounted, tokens.textMuted));
      icon = Icons.remove_circle_outline_rounded;
    } else if (status == FardStatus.missed.value) {
      chips.add((l10n.missed, tokens.dangerColor));
      icon = Icons.cancel_outlined;
      iconColor = tokens.dangerColor;
    } else if (status == FardStatus.kaza.value) {
      chips.add((l10n.partnerAccessLateMadeUp, tokens.warningColor));
      icon = Icons.check_circle_outline_rounded;
      iconColor = tokens.warningColor;
    } else if (prayed && prayer != null) {
      icon = Icons.check_circle_rounded;
      iconColor = tokens.successColor;
      final late = prayer.punctuality == PunctualityStatus.lateWithinTime.value;
      if (prayer.isJumuah && status == JumuahStatus.prayedJumuah.value) {
        chips.add((l10n.jumuahWithCongregation, tokens.successColor));
      } else if (prayer.isJumuah) {
        chips.add((l10n.dhuhrPrayedInstead, tokens.textSecondary));
      } else if (jamaatShared &&
          prayer.jamaat == JamaatStatus.congregation.value) {
        chips.add((l10n.partnerAccessInJamaat, tokens.successColor));
        if (shared.jamaatSplit &&
            isTakbirUlaMark(
              isJumuah: false,
              jumuahStatus: null,
              fardStatus: prayer.fard,
              jamaatStatus: prayer.jamaat!,
              punctualityStatus:
                  prayer.punctuality ?? PunctualityStatus.onTime.value,
            )) {
          chips.add((l10n.fardTakbirUla, tokens.primaryAccent));
        }
      } else if (jamaatShared &&
          prayer.jamaat == JamaatStatus.congregationMasbuq.value) {
        chips.add((l10n.fardMasbuq, tokens.successColor));
      } else if (late) {
        chips.add((l10n.late, tokens.warningColor));
      } else {
        chips.add((
          jamaatShared && prayer.jamaat == JamaatStatus.alone.value
              ? l10n.partnerAccessOnTimeAlone
              : l10n.onTime,
          tokens.textSecondary,
        ));
      }
    } else {
      chips.add((l10n.statsNotMarked, tokens.textMuted));
    }

    final sunnah = shared.shares(PartnerAccessScope.sunnah) && prayer != null
        ? _sunnahText(l10n, prayer)
        : null;
    final at = prayer?.at;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: AppIconSizes.md, color: iconColor),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      _prayerName(l10n, prayerKey),
                      style: textTheme.bodyLarge?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (at != null && prayed) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        l10n.clock(at),
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final (text, color) in chips)
                      _Chip(text: text, color: color),
                  ],
                ),
                if (sunnah != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    sunnah,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _sunnahText(AppLocalizations l10n, SharedPrayer prayer) {
    var done = 0;
    var total = 0;
    void add(String? status, int? rakat) {
      if (status == null || status == SunnahStatus.notApplicable.value) {
        return;
      }
      final count = rakat ?? 0;
      total += count;
      if (status == SunnahStatus.prayed.value) done += count;
    }

    add(prayer.sunnahBefore, prayer.sunnahBeforeRakat);
    add(prayer.sunnahAfter, prayer.sunnahAfterRakat);
    final parts = <String>[
      if (total > 0)
        l10n.partnerAccessSunnahLine(l10n.digits(done), l10n.digits(total)),
      if (prayerKey == 'isha' &&
          prayer.witr != null &&
          prayer.witr != SunnahStatus.notApplicable.value)
        prayer.witr == SunnahStatus.prayed.value
            ? l10n.partnerAccessWitrDone
            : l10n.partnerAccessWitrNotDone,
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

String _prayerName(AppLocalizations l10n, String key) => switch (key) {
  'fajr' => l10n.fajr,
  'dhuhr' => l10n.dhuhr,
  'asr' => l10n.asr,
  'maghrib' => l10n.maghrib,
  _ => l10n.isha,
};

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SubHeader extends StatelessWidget {
  const _SubHeader({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xs),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: context.tokens.textMuted,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(icon, size: AppIconSizes.sm, color: tokens.textMuted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

/// A routine time, habit, goal or task with its mark.
class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.title, this.status, this.trailing});

  final String title;

  /// done / partial / skipped / null (nothing marked).
  final String? status;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final (icon, color, label) = switch (status) {
      'done' => (
        Icons.check_circle_rounded,
        tokens.successColor,
        l10n.statsCompleted,
      ),
      'partial' => (
        Icons.timelapse_rounded,
        tokens.warningColor,
        l10n.statsPartial,
      ),
      'skipped' => (
        Icons.do_not_disturb_on_outlined,
        tokens.textMuted,
        l10n.partnerAccessSkipped,
      ),
      _ => (
        Icons.radio_button_unchecked_rounded,
        tokens.textMuted,
        l10n.statsNotMarked,
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(icon, size: AppIconSizes.sm, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            trailing ?? label,
            style: textTheme.bodySmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _MoodCard extends StatelessWidget {
  const _MoodCard({required this.day});

  final SharedDay day;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final mood = day.mood;
    final intention = day.intention;
    return PremiumCard(
      accent: tokens.reflectionAccent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.partnerAccessMoodTitle,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.reflectionAccent,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (mood == null && intention == null)
            Text(
              l10n.partnerAccessNothingRecorded,
              style: textTheme.bodyMedium?.copyWith(color: tokens.textMuted),
            ),
          if (mood != null)
            Text(
              l10n.partnerAccessMoodLabel(mood),
              style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
          if (intention != null)
            Text(
              l10n.partnerAccessIntentionLabel(intention),
              style: textTheme.bodyMedium?.copyWith(color: tokens.textPrimary),
            ),
        ],
      ),
    );
  }
}

/// This week's prayers as a grid, a few numbers, and the month's days.
class _SharedWeekView extends StatelessWidget {
  const _SharedWeekView({
    required this.shared,
    required this.today,
    required this.onOpenDay,
  });

  final SharedDays shared;
  final DateTime today;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final week = [
      for (var i = 6; i >= 0; i--) AppDateUtils.addCalendarDays(today, -i),
    ];
    final reports = <DateTime, DayDetailReport>{
      for (final day in shared.days)
        if (!day.locked)
          AppDateUtils.dateOnly(day.date): sharedDayReport(day, shared),
    };

    // Week average (shared days only), prayer days in a row, jamaat count.
    final weekReports = [for (final day in week) ?reports[day]];
    final average = weekReports.isEmpty
        ? null
        : weekReports.fold<double>(
                0,
                (sum, r) => sum + r.summary.overallProgress,
              ) /
              weekReports.length;
    var streak = 0;
    for (var i = 0; i < sharedDaysWindow; i++) {
      final report = reports[AppDateUtils.addCalendarDays(today, -i)];
      final full = report != null && _allPrayersDone(report);
      if (full) {
        streak++;
      } else if (i > 0) {
        break; // today still open does not break it
      }
    }
    var jamaat = 0;
    for (final day in week) {
      for (final prayer in shared.dayOf(day)?.prayers ?? const []) {
        if (prayer.jamaat == JamaatStatus.congregation.value ||
            prayer.jamaat == JamaatStatus.congregationMasbuq.value ||
            prayer.jumuah == JumuahStatus.prayedJumuah.value) {
          jamaat++;
        }
      }
    }

    final numbers = <Widget>[
      _Tile(
        label: l10n.partnerAccessThisWeek,
        value: average == null
            ? '–'
            : l10n.digits('${(average * 100).round()}%'),
        accent: tokens.primaryAccent,
      ),
      if (shared.shares(PartnerAccessScope.prayer))
        _Tile(
          label: l10n.partnerAccessInARow,
          value: l10n.partnerAccessDays(l10n.digits(streak)),
          accent: tokens.prayerAccent,
        ),
      if (shared.shares(PartnerAccessScope.jamaat))
        _Tile(
          label: l10n.partnerAccessInJamaat,
          value: l10n.digits(jamaat),
          accent: tokens.successColor,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (var i = 0; i < numbers.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              Expanded(child: numbers[i]),
            ],
          ],
        ),
        if (shared.shares(PartnerAccessScope.prayer)) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.partnerAccessWeekPrayers,
            style: textTheme.titleSmall?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          PremiumCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: _PrayerGrid(shared: shared, week: week),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          l10n.partnerAccessMonthTitle,
          style: textTheme.titleSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumCard(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(
            children: [
              for (var i = 0; i < sharedDaysWindow; i++)
                Builder(
                  builder: (context) {
                    final day = AppDateUtils.addCalendarDays(today, -i);
                    final report = reports[day];
                    return ListTile(
                      dense: true,
                      onTap: report == null ? null : () => onOpenDay(day),
                      title: Text(
                        l10n.weekdayDayMonth(day),
                        style: textTheme.bodyMedium?.copyWith(
                          color: report == null
                              ? tokens.textMuted
                              : tokens.textPrimary,
                        ),
                      ),
                      trailing: report == null
                          ? Text(
                              l10n.partnerAccessLegendNotShared,
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.textMuted,
                              ),
                            )
                          : SizedBox(
                              width: 120,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.sm,
                                      ),
                                      child: LinearProgressIndicator(
                                        value: report.summary.overallProgress
                                            .clamp(0.0, 1.0),
                                        minHeight: 6,
                                        color: tokens.progressFill,
                                        backgroundColor: tokens.progressTrack,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  SizedBox(
                                    width: 40,
                                    child: Text(
                                      l10n.digits(
                                        '${report.summary.progressPercent}%',
                                      ),
                                      textAlign: TextAlign.end,
                                      style: textTheme.bodySmall?.copyWith(
                                        color: tokens.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    );
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }

  bool _allPrayersDone(DayDetailReport report) {
    final counted = countablePrayers(report.prayers);
    return counted.isNotEmpty && counted.every(isPrayerCompletedForStats);
  }
}

class _PrayerGrid extends StatelessWidget {
  const _PrayerGrid({required this.shared, required this.week});

  final SharedDays shared;
  final List<DateTime> week;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Row(
          children: [
            const SizedBox(width: 56),
            for (final day in week)
              Expanded(
                child: Text(
                  l10n.weekdayShort(day),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: textTheme.labelMedium?.copyWith(
                    color: tokens.textMuted,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final key in sharedPrayerKeys)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: 56,
                  child: Text(
                    _prayerName(l10n, key),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
                for (final day in week)
                  Expanded(child: Center(child: _cell(context, day, key))),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            _dot(tokens.borderColor, filled: false),
            const SizedBox(width: AppSpacing.xs),
            Text(
              l10n.partnerAccessLegendNotShared,
              style: textTheme.labelMedium?.copyWith(color: tokens.textMuted),
            ),
          ],
        ),
      ],
    );
  }

  Widget _cell(BuildContext context, DateTime date, String key) {
    final tokens = context.tokens;
    final day = shared.dayOf(date);
    if (day == null || day.locked) {
      return _dot(tokens.borderColor, filled: false);
    }
    SharedPrayer? prayer;
    for (final item in day.prayers) {
      if (item.key == key) prayer = item;
    }
    final status = prayer?.mainStatus ?? FardStatus.notMarked.value;
    if (status == FardStatus.prayed.value ||
        status == JumuahStatus.prayedJumuah.value ||
        status == JumuahStatus.prayedDhuhrInstead.value) {
      return _dot(tokens.successColor);
    }
    if (status == FardStatus.kaza.value) return _dot(tokens.warningColor);
    if (status == FardStatus.missed.value) return _dot(tokens.dangerColor);
    if (status == FardStatus.excused.value) {
      return _dot(tokens.textMuted, filled: false);
    }
    return _dot(tokens.progressTrack);
  }

  Widget _dot(Color color, {bool filled = true}) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? color : null,
        border: filled ? null : Border.all(color: color, width: 1.5),
      ),
    );
  }
}
