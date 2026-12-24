import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../quran/data/quran_reader_store.dart';
import '../../quran/data/quran_repository.dart';
import '../../quran/domain/quran_models.dart';
import '../../quran/presentation/widgets/quran_look.dart';
import '../../quran/presentation/widgets/quran_surah_picker.dart';
import '../application/journey_controller.dart';
import '../domain/journey_engine.dart';
import '../domain/journey_models.dart';
import '../domain/journey_pace.dart';
import 'journey_session_screen.dart';
import 'journey_texts.dart';
import 'journey_widgets.dart';

/// Opens the four setup steps (J5, প২). Returns true when a journey was
/// made.
Future<bool?> openJourneySetup(BuildContext context) => Navigator.of(
  context,
  rootNavigator: true,
).push<bool>(MaterialPageRoute(builder: (_) => const JourneySetupScreen()));

/// Which reminder the setup offers.
enum JourneySetupReminder { afterFajr, afterMaghrib, afterIsha, atTime, none }

/// What, how long, how, and when: four short steps, every one with a
/// sensible answer already picked, so "Skip" always lands on a good
/// journey (listen-along, 3 minutes, after Fajr, the whole Quran from
/// where the person last read).
class JourneySetupScreen extends ConsumerStatefulWidget {
  const JourneySetupScreen({super.key});

  @override
  ConsumerState<JourneySetupScreen> createState() => _JourneySetupScreenState();
}

class _JourneySetupScreenState extends ConsumerState<JourneySetupScreen> {
  static const _steps = 4;
  final _pages = PageController();
  int _step = 0;

  JourneyScope _scope = JourneyScope.wholeQuran;
  bool _fromLastRead = true;
  int _surah = 36;
  int _juz = 30;
  int _minutes = journeyDefaultMinutes;
  JourneyMode _mode = JourneyMode.listenAlong;
  JourneySetupReminder _reminder = JourneySetupReminder.afterFajr;
  TimeOfDay _time = const TimeOfDay(hour: 7, minute: 0);
  bool _afterIsha = true;
  bool _saving = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int step) {
    setState(() => _step = step.clamp(0, _steps - 1));
    unawaited(
      _pages.animateToPage(
        _step,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  QuranRef? _lastRead() => ref.read(quranLastReadProvider).value?.ref;

  QuranRef? _startAt() =>
      _scope == JourneyScope.wholeQuran && _fromLastRead ? _lastRead() : null;

  int? _number() => switch (_scope) {
    JourneyScope.surah => _surah,
    JourneyScope.juz => _juz,
    _ => null,
  };

  JourneyReminderPref _reminderPref() => switch (_reminder) {
    JourneySetupReminder.afterFajr => JourneyReminderPref(
      enabled: true,
      prayer: 'fajr',
      offsetMinutes: 15,
      afterIsha: _afterIsha,
    ),
    JourneySetupReminder.afterMaghrib => JourneyReminderPref(
      enabled: true,
      prayer: 'maghrib',
      offsetMinutes: 10,
      afterIsha: _afterIsha,
    ),
    JourneySetupReminder.afterIsha => const JourneyReminderPref(
      enabled: true,
      prayer: 'isha',
      offsetMinutes: 15,
    ),
    JourneySetupReminder.atTime => JourneyReminderPref(
      enabled: true,
      minuteOfDay: _time.hour * 60 + _time.minute,
      afterIsha: _afterIsha,
    ),
    JourneySetupReminder.none => const JourneyReminderPref(),
  };

  Future<void> _create({required bool startNow}) async {
    if (_saving) return;
    setState(() => _saving = true);
    final ctl = ref.read(journeyControllerProvider.notifier);
    await ctl.load();
    final ok = await ctl.createJourney(
      scope: _scope,
      number: _number(),
      minutes: _minutes,
      mode: _mode,
      startAt: _startAt(),
    );
    if (ok) await ctl.updateSettings(reminder: _reminderPref());
    if (!mounted) return;
    setState(() => _saving = false);
    if (!ok) {
      final msg = ref.read(journeyControllerProvider).message;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(msg ?? '…')));
      return;
    }
    final nav = Navigator.of(context);
    nav.pop(true);
    if (startNow) unawaited(openJourneySession(nav.context));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final t = JourneyTexts.of(context);
    final theme = Theme.of(context);
    final last = _step == _steps - 1;
    return Scaffold(
      backgroundColor: tokens.pageBackground,
      appBar: AppBar(
        backgroundColor: tokens.pageBackground,
        surfaceTintColor: tokens.pageBackground,
        leading: IconButton(
          tooltip: t.cancel,
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        title: Text(t.title),
        actions: [
          if (!last)
            TextButton(
              key: const Key('journey-setup-skip'),
              onPressed: () => _go(_steps - 1),
              child: Text(t.skip),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: tokens.pagePadding),
              child: Row(
                children: [
                  Text(
                    t.stepOf(_step + 1, _steps),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: JourneyStepDots(count: _steps, index: _step),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _scopeStep(t),
                  _minutesStep(t),
                  _modeStep(t),
                  _reminderStep(t),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                tokens.pagePadding,
                AppSpacing.sm,
                tokens.pagePadding,
                AppSpacing.lg,
              ),
              child: last
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton(
                          key: const Key('journey-setup-start'),
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.quranAccent,
                            foregroundColor: tokens.quranOnAccent,
                            minimumSize: const Size.fromHeight(52),
                          ),
                          onPressed: _saving
                              ? null
                              : () => _create(startNow: true),
                          child: Text(t.startTodayButton),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextButton(
                          key: const Key('journey-setup-later'),
                          onPressed: _saving
                              ? null
                              : () => _create(startNow: false),
                          child: Text(t.later),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        if (_step > 0)
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _go(_step - 1),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                              ),
                              child: Text(t.back),
                            ),
                          ),
                        if (_step > 0) const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            key: const Key('journey-setup-next'),
                            style: FilledButton.styleFrom(
                              backgroundColor: tokens.quranAccent,
                              foregroundColor: tokens.quranOnAccent,
                              minimumSize: const Size.fromHeight(52),
                            ),
                            onPressed: () => _go(_step + 1),
                            child: Text(t.next),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _page(String title, List<Widget> children) {
    final tokens = context.tokens;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        tokens.pagePadding,
        AppSpacing.lg,
        tokens.pagePadding,
        AppSpacing.lg,
      ),
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ...children,
      ],
    );
  }

  Widget _scopeStep(JourneyTexts t) {
    final last = ref.watch(quranLastReadProvider).value?.ref;
    final whole = _scope == JourneyScope.wholeQuran;
    return _page(t.whatToRead, [
      JourneyChoiceTile(
        key: const Key('journey-scope-whole'),
        icon: Icons.auto_stories_rounded,
        title: t.wholeQuran,
        subtitle: whole && _fromLastRead && last != null
            ? t.fromLastReadHint(last.surah, last.ayah)
            : t.fromFatiha,
        selected: whole,
        onTap: () => setState(() => _scope = JourneyScope.wholeQuran),
      ),
      if (whole && last != null) ...[
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.md),
          child: Wrap(
            spacing: AppSpacing.sm,
            children: [
              ChoiceChip(
                label: Text(t.fromLastRead),
                selected: _fromLastRead,
                onSelected: (_) => setState(() => _fromLastRead = true),
              ),
              ChoiceChip(
                label: Text(t.fromFatiha),
                selected: !_fromLastRead,
                onSelected: (_) => setState(() => _fromLastRead = false),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: AppSpacing.md),
      JourneyChoiceTile(
        key: const Key('journey-scope-surah'),
        icon: Icons.menu_book_rounded,
        title: t.oneSurah,
        subtitle: _scope == JourneyScope.surah
            ? t.scopeName(JourneyScope.surah, _surah)
            : t.pickSurah,
        selected: _scope == JourneyScope.surah,
        onTap: () async {
          final picked = await showQuranSurahPicker(context, selected: _surah);
          if (!mounted) return;
          setState(() {
            _scope = JourneyScope.surah;
            if (picked != null) _surah = picked;
          });
        },
      ),
      const SizedBox(height: AppSpacing.md),
      JourneyChoiceTile(
        key: const Key('journey-scope-juz'),
        icon: Icons.bookmarks_rounded,
        title: t.oneJuz,
        subtitle: _scope == JourneyScope.juz ? t.juz(_juz) : t.pickJuz,
        selected: _scope == JourneyScope.juz,
        onTap: () async {
          final picked = await _pickJuz(t);
          if (!mounted) return;
          setState(() {
            _scope = JourneyScope.juz;
            if (picked != null) _juz = picked;
          });
        },
      ),
    ]);
  }

  Future<int?> _pickJuz(JourneyTexts t) => showModalBottomSheetSafe<int>(
    context,
    builder: (c) {
      final tokens = c.tokens;
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.all(tokens.pagePadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.pickJuz,
                style: Theme.of(c).textTheme.titleMedium?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              GridView.count(
                crossAxisCount: 6,
                shrinkWrap: true,
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (var i = 1; i <= 30; i++)
                    Material(
                      color: i == _juz ? tokens.quranAccent : tokens.quranSoft,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.of(c).pop(i),
                        child: Center(
                          child: Text(
                            t.n(i),
                            style: Theme.of(c).textTheme.titleSmall?.copyWith(
                              color: i == _juz
                                  ? tokens.quranOnAccent
                                  : tokens.quranInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _minutesStep(JourneyTexts t) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    final pace = ref.watch(journeyControllerProvider).pace;
    String? estimate;
    String? finish;
    if (data != null) {
      final range = journeyRangeFor(data, _scope, number: _number());
      var from = _startAt() ?? range.start;
      if (!inJourneyRange(data, range, from)) from = range.start;
      final kind = journeyPaceKindOf(_mode);
      final e = journeyEstimate(
        data: data,
        range: range,
        from: from,
        targetSeconds: _minutes * 60,
        model: pace,
        kind: kind,
      );
      estimate = t.ayahsAbout(e.lowAyahs, e.highAyahs);
      final left = journeySecondsToEnd(
        data: data,
        range: range,
        from: from,
        model: pace,
        kind: kind,
      );
      final f = journeyFinishEstimate(
        secondsLeft: left,
        dailySeconds: _minutes * 60,
        today: DateTime.now(),
      ).rounded();
      finish = t.finishBy(_roundedText(t, f.unit, f.amount));
    }
    return _page(t.howLong, [
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final m in journeyPresetMinutes)
            JourneyMinuteChip(
              key: Key('journey-minutes-$m'),
              label: t.minutes(m),
              selected: _minutes == m,
              onTap: () => setState(() => _minutes = m),
            ),
          JourneyMinuteChip(
            key: const Key('journey-minutes-custom'),
            label: journeyPresetMinutes.contains(_minutes)
                ? t.custom
                : t.minutes(_minutes),
            selected: !journeyPresetMinutes.contains(_minutes),
            onTap: () async {
              final m = await pickJourneyMinutes(context, _minutes);
              if (m != null && mounted) setState(() => _minutes = m);
            },
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.xl),
      if (estimate != null)
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: tokens.quranSoft,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${t.minutes(_minutes)} ≈ $estimate',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.quranInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (finish != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  finish,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
    ]);
  }

  Widget _modeStep(JourneyTexts t) => _page(t.howTo, [
    for (final m in const [
      JourneyMode.listenAlong,
      JourneyMode.read,
      JourneyMode.listen,
      JourneyMode.readTranslation,
    ]) ...[
      JourneyChoiceTile(
        key: Key('journey-mode-${m.name}'),
        icon: journeyModeIcon(m),
        title: t.modeName(m),
        subtitle: t.modeHint(m),
        badge: m == JourneyMode.listenAlong ? t.suggested : null,
        selected: _mode == m,
        onTap: () => setState(() => _mode = m),
      ),
      const SizedBox(height: AppSpacing.md),
    ],
  ]);

  Widget _reminderStep(JourneyTexts t) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final data = ref.watch(quranDataProvider).value;
    final start = _startAt();
    final from = start != null
        ? t.fromRef(start.surah, start.ayah)
        : data == null
        ? ''
        : () {
            final r = journeyRangeFor(data, _scope, number: _number()).start;
            return t.fromRef(r.surah, r.ayah);
          }();
    final when = switch (_reminder) {
      JourneySetupReminder.afterFajr => t.afterFajr,
      JourneySetupReminder.afterMaghrib => t.afterMaghrib,
      JourneySetupReminder.afterIsha => t.afterIshaChoice,
      JourneySetupReminder.atTime => _time.format(context),
      JourneySetupReminder.none => t.everyDay,
    };
    final choices = <(JourneySetupReminder, IconData, String)>[
      (JourneySetupReminder.afterFajr, Icons.wb_twilight_rounded, t.afterFajr),
      (
        JourneySetupReminder.afterMaghrib,
        Icons.nights_stay_outlined,
        t.afterMaghrib,
      ),
      (
        JourneySetupReminder.afterIsha,
        Icons.dark_mode_outlined,
        t.afterIshaChoice,
      ),
      (
        JourneySetupReminder.atTime,
        Icons.schedule_rounded,
        _reminder == JourneySetupReminder.atTime
            ? '${t.atTime} · ${_time.format(context)}'
            : t.atTime,
      ),
      (
        JourneySetupReminder.none,
        Icons.notifications_off_outlined,
        t.noReminder,
      ),
    ];
    return _page(t.whenRemind, [
      for (final c in choices) ...[
        JourneyChoiceTile(
          key: Key('journey-reminder-${c.$1.name}'),
          icon: c.$2,
          title: c.$3,
          selected: _reminder == c.$1,
          dense: true,
          onTap: () async {
            if (c.$1 == JourneySetupReminder.atTime) {
              final picked = await showTimePicker(
                context: context,
                initialTime: _time,
              );
              if (!mounted) return;
              setState(() {
                if (picked != null) _time = picked;
                _reminder = c.$1;
              });
              return;
            }
            setState(() => _reminder = c.$1);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      if (_reminder != JourneySetupReminder.none &&
          _reminder != JourneySetupReminder.afterIsha)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _afterIsha,
          onChanged: (v) => setState(() => _afterIsha = v),
          title: Text(
            t.secondAfterIsha,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.textPrimary,
            ),
          ),
        ),
      const SizedBox(height: AppSpacing.md),
      Container(
        key: const Key('journey-setup-summary'),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: tokens.quranSoft,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
        ),
        child: Row(
          children: [
            Icon(Icons.check_circle_rounded, color: tokens.quranInk),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                t.summary(when, _minutes, _mode, from),
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: tokens.quranInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    ]);
  }
}

String _roundedText(JourneyTexts t, String unit, int amount) {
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
