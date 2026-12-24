import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../quran/data/quran_repository.dart';
import '../../quran/presentation/widgets/quran_look.dart';
import '../application/journey_controller.dart';
import '../domain/journey_engine.dart';
import '../domain/journey_models.dart';
import '../domain/journey_pace.dart';
import '../domain/journey_stats.dart';
import 'journey_home_card.dart';
import 'journey_session_screen.dart';
import 'journey_texts.dart';
import 'journey_widgets.dart';

Future<void> openJourneyPage(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push<void>(MaterialPageRoute(builder: (_) => const JourneyScreen()));

/// The journey's own page (J5, প৮ + প৯): today, the streak, how far
/// along the path, the last 30 days, and its settings.
class JourneyScreen extends ConsumerStatefulWidget {
  const JourneyScreen({super.key});

  @override
  ConsumerState<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends ConsumerState<JourneyScreen> {
  JourneyController get _ctl => ref.read(journeyControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    unawaited(_ctl.load());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final t = JourneyTexts.of(context);
    final view = ref.watch(journeyControllerProvider);
    final j = view.journey;
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: tokens.pageBackground,
        title: Text(t.title),
      ),
      body: !view.loaded
          ? Center(child: CircularProgressIndicator(color: tokens.quranAccent))
          : j == null
          ? _Empty(t: t)
          : _body(context, t, j),
    );
  }

  Widget _body(BuildContext context, JourneyTexts t, JourneyState j) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    final pace = ref.watch(journeyControllerProvider).pace;
    final now = DateTime.now();
    final today = journeyDayOf(j, journeyDayKey(now));
    final streak = journeyStreak(j, now);
    final total = journeyTotalSeconds(j);
    final paused = j.config.status == JourneyStatus.paused;
    final pos = j.position;
    final covered = data == null ? 0 : journeyCoveredInRange(data, j);
    final percent = data == null
        ? 0
        : (journeyRangeProgress(data, j) * 100).floor();
    String? finish;
    if (data != null && !j.isCompleted) {
      final left = journeySecondsToEnd(
        data: data,
        range: j.config.range,
        from: pos,
        model: pace,
        kind: journeyPaceKindOf(j.config.mode),
        reciterId: j.config.reciterId,
      );
      final f = journeyFinishEstimate(
        secondsLeft: left,
        dailySeconds: j.config.dailySeconds,
        today: now,
        doneToday: today.activeSeconds,
      ).rounded();
      finish = t.finishBy(_rounded(t, f.unit, f.amount));
    }
    final minutes = (j.config.dailySeconds / 60).round();
    final pref = j.config.reminder;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.sm,
        tokens.pagePadding,
        AppSpacing.xxl,
      ),
      children: [
        const JourneyHomeCard(),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                key: const Key('journey-stat-streak'),
                icon: Icons.local_fire_department_rounded,
                value: t.n(streak),
                label: t.dayStreak,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatTile(
                icon: Icons.timer_outlined,
                value: t.minutes((total / 60).round()),
                label: t.totalTime,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatTile(
                icon: Icons.format_list_numbered_rounded,
                value: t.n(covered),
                label: t.ayahs,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _Section(
          title: t.path,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      t.scopeName(j.config.scope, j.config.scopeNumber),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    t.percentDone(percent),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: tokens.quranInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: percent / 100,
                  minHeight: 10,
                  color: tokens.quranAccent,
                  backgroundColor: tokens.progressTrack,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                j.isCompleted
                    ? t.completedJourney
                    : t.nowAt(pos.surah, pos.ayah),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              if (finish != null)
                Text(
                  finish,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _Section(
          title: t.last30,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              JourneyWeekStrip(
                key: const Key('journey-30-days'),
                days: journeyRecentDays(j, now),
                columns: 10,
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.xs,
                children: [
                  _Legend(color: tokens.quranAccent, label: t.legendDone),
                  _Legend(
                    color: tokens.quranAccent.withValues(alpha: 0.4),
                    label: t.legendPartial,
                  ),
                  _Legend(
                    color: tokens.cardBackgroundSoft,
                    label: t.legendPause,
                    border: true,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _Section(
          title: t.settings,
          child: Column(
            children: [
              _SettingRow(
                key: const Key('journey-setting-minutes'),
                icon: Icons.timer_outlined,
                title: t.daily,
                value: t.minutes(minutes),
                onTap: () => _pickMinutes(t, minutes),
              ),
              _SettingRow(
                key: const Key('journey-setting-mode'),
                icon: journeyModeIcon(j.config.mode),
                title: t.mode,
                value: t.modeName(j.config.mode),
                onTap: () => _pickMode(t, j.config.mode),
              ),
              _SettingRow(
                key: const Key('journey-setting-reminder'),
                icon: Icons.notifications_active_outlined,
                title: t.reminder,
                value: _reminderText(context, t, pref),
                onTap: () => _editReminder(pref),
              ),
              SwitchListTile(
                key: const Key('journey-setting-break'),
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  Icons.pause_circle_outline_rounded,
                  color: tokens.quranInk,
                ),
                title: Text(
                  t.takeBreak,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: tokens.textPrimary,
                  ),
                ),
                subtitle: Text(
                  t.breakHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
                value: paused,
                onChanged: j.isCompleted ? null : (v) => _ctl.setPaused(v),
              ),
              const Divider(),
              ListTile(
                key: const Key('journey-setting-delete'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.delete_outline_rounded,
                  color: tokens.dangerColor,
                ),
                title: Text(
                  t.endJourney,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: tokens.dangerColor,
                  ),
                ),
                onTap: () => _delete(t),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickMinutes(JourneyTexts t, int current) async {
    final picked = await showModalBottomSheetSafe<int>(
      context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(c.tokens.pagePadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.howLong,
                style: Theme.of(c).textTheme.titleMedium?.copyWith(
                  color: c.tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final m in journeyPresetMinutes)
                    JourneyMinuteChip(
                      label: t.minutes(m),
                      selected: current == m,
                      onTap: () => Navigator.of(c).pop(m),
                    ),
                  JourneyMinuteChip(
                    label: journeyPresetMinutes.contains(current)
                        ? t.custom
                        : t.minutes(current),
                    selected: !journeyPresetMinutes.contains(current),
                    onTap: () async {
                      final m = await pickJourneyMinutes(c, current);
                      if (m != null && c.mounted) Navigator.of(c).pop(m);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) await _ctl.updateSettings(minutes: picked);
  }

  Future<void> _pickMode(JourneyTexts t, JourneyMode current) async {
    final picked = await showModalBottomSheetSafe<JourneyMode>(
      context,
      builder: (c) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(c.tokens.pagePadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.howTo,
                style: Theme.of(c).textTheme.titleMedium?.copyWith(
                  color: c.tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              for (final m in const [
                JourneyMode.listenAlong,
                JourneyMode.read,
                JourneyMode.listen,
                JourneyMode.readTranslation,
              ]) ...[
                JourneyChoiceTile(
                  icon: journeyModeIcon(m),
                  title: t.modeName(m),
                  subtitle: t.modeHint(m),
                  selected: current == m,
                  dense: true,
                  onTap: () => Navigator.of(c).pop(m),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ),
        ),
      ),
    );
    if (picked != null) await _ctl.updateSettings(mode: picked);
  }

  Future<void> _editReminder(JourneyReminderPref pref) async {
    final picked = await showModalBottomSheetSafe<JourneyReminderPref>(
      context,
      builder: (_) => JourneyReminderSheet(initial: pref),
    );
    if (picked != null) await _ctl.updateSettings(reminder: picked);
  }

  Future<void> _delete(JourneyTexts t) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.endJourney),
        content: Text(t.endJourneyAsk),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(t.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: c.tokens.dangerColor,
            ),
            onPressed: () => Navigator.pop(c, true),
            child: Text(t.delete),
          ),
        ],
      ),
    );
    if (yes != true) return;
    await _ctl.deleteJourney();
    if (mounted) Navigator.of(context).pop();
  }
}

String journeyReminderText(
  BuildContext context,
  JourneyTexts t,
  JourneyReminderPref pref,
) => _reminderText(context, t, pref);

String _reminderText(
  BuildContext context,
  JourneyTexts t,
  JourneyReminderPref pref,
) {
  if (!pref.enabled) return t.reminderOff;
  final prayer = pref.prayer;
  if (prayer != null) {
    return switch (prayer) {
      'fajr' => t.afterFajr,
      'maghrib' => t.afterMaghrib,
      'isha' => t.afterIshaChoice,
      _ => prayer,
    };
  }
  final m = pref.minuteOfDay;
  if (m == null) return t.reminderOff;
  return TimeOfDay(hour: m ~/ 60, minute: m % 60).format(context);
}

String _rounded(JourneyTexts t, String unit, int amount) {
  if (t.bn) {
    final word = switch (unit) {
      'weeks' => 'সপ্তাহে',
      'months' => 'মাসে',
      _ => 'দিনে',
    };
    return '${t.n(amount)} $word';
  }
  return 'in about $amount $unit';
}

/// The reminder's settings (প৯): when, which days, how it sounds, and the
/// second one after Isha.
class JourneyReminderSheet extends StatefulWidget {
  const JourneyReminderSheet({required this.initial, super.key});

  final JourneyReminderPref initial;

  @override
  State<JourneyReminderSheet> createState() => _JourneyReminderSheetState();
}

class _JourneyReminderSheetState extends State<JourneyReminderSheet> {
  late JourneyReminderPref _p = widget.initial;

  String _when() {
    if (!_p.enabled) return 'none';
    if (_p.prayer != null) return _p.prayer!;
    return 'time';
  }

  Future<void> _set(String when) async {
    switch (when) {
      case 'none':
        setState(() => _p = _p.copyWith(enabled: false));
      case 'time':
        final m = _p.minuteOfDay ?? 7 * 60;
        final picked = await showTimePicker(
          context: context,
          initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
        );
        if (picked == null || !mounted) return;
        setState(
          () => _p = _p.copyWith(
            enabled: true,
            minuteOfDay: picked.hour * 60 + picked.minute,
            clearPrayer: true,
          ),
        );
      default:
        setState(
          () => _p = _p.copyWith(
            enabled: true,
            prayer: when,
            offsetMinutes: when == 'fajr' ? 15 : 10,
            clearMinute: true,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final t = JourneyTexts.of(context);
    final when = _when();
    final choices = <(String, IconData, String)>[
      ('fajr', Icons.wb_twilight_rounded, t.afterFajr),
      ('maghrib', Icons.nights_stay_outlined, t.afterMaghrib),
      ('isha', Icons.dark_mode_outlined, t.afterIshaChoice),
      (
        'time',
        Icons.schedule_rounded,
        when == 'time' && _p.minuteOfDay != null
            ? '${t.atTime} · ${TimeOfDay(hour: _p.minuteOfDay! ~/ 60, minute: _p.minuteOfDay! % 60).format(context)}'
            : t.atTime,
      ),
      ('none', Icons.notifications_off_outlined, t.noReminder),
    ];
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.all(tokens.pagePadding),
          children: [
            Text(
              t.whenRemind,
              style: theme.textTheme.titleMedium?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            for (final c in choices) ...[
              JourneyChoiceTile(
                key: Key('journey-reminder-sheet-${c.$1}'),
                icon: c.$2,
                title: c.$3,
                selected: when == c.$1,
                dense: true,
                onTap: () => _set(c.$1),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (_p.enabled) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                t.days,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final d in const [6, 7, 1, 2, 3, 4, 5])
                    FilterChip(
                      label: Text(t.weekday(d)),
                      selected: _p.weekdays.contains(d),
                      onSelected: (on) {
                        final days = {..._p.weekdays};
                        on ? days.add(d) : days.remove(d);
                        if (days.isEmpty) return;
                        setState(
                          () =>
                              _p = _p.copyWith(weekdays: days.toList()..sort()),
                        );
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                t.style,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              SegmentedButton<String>(
                segments: [
                  for (final s in const ['silent', 'gentle', 'strong'])
                    ButtonSegment(value: s, label: Text(t.styleName(s))),
                ],
                selected: {_p.style},
                onSelectionChanged: (v) =>
                    setState(() => _p = _p.copyWith(style: v.first)),
              ),
              if (_p.prayer != 'isha')
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _p.afterIsha,
                  onChanged: (v) =>
                      setState(() => _p = _p.copyWith(afterIsha: v)),
                  title: Text(
                    t.secondAfterIsha,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              key: const Key('journey-reminder-save'),
              style: FilledButton.styleFrom(
                backgroundColor: tokens.quranAccent,
                foregroundColor: tokens.quranOnAccent,
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => Navigator.of(context).pop(_p),
              child: Text(t.done),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.t});

  final JourneyTexts t;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return ListView(
      padding: EdgeInsets.all(tokens.pagePadding),
      children: const [JourneyHomeCard()],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    super.key,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tokens.quranInk, size: 22),
          const SizedBox(height: AppSpacing.sm),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: tokens.quranInk),
      title: Text(
        title,
        style: theme.textTheme.bodyLarge?.copyWith(color: tokens.textPrimary),
      ),
      subtitle: Text(
        value,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: tokens.textSecondary,
        ),
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
      onTap: onTap,
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.label,
    this.border = false,
  });

  final Color color;
  final String label;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: border ? Border.all(color: tokens.borderColor) : null,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
        ),
      ],
    );
  }
}
