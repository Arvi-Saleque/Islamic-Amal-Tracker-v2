import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../quran/presentation/quran_l10n.dart';
import '../../reminders/data/quran_journey_reminder_notifications.dart';
import '../../reminders/data/reminder_notification_service.dart';
import '../application/journey_audio.dart';
import '../application/journey_controller.dart';
import '../application/journey_reminder_sync.dart';
import '../domain/journey_engine.dart';
import '../domain/journey_models.dart';
import '../domain/journey_reminder_plan.dart';
import 'quran_journey_lab_screen.dart';

/// What an answered journey reminder opens: the developer page, and for
/// "listen" the recitation (the person's tap is the start). When other
/// audio is playing, the page asks first, as its own button does.
void openJourneyFromReminder(BuildContext context, JourneyReminderOpen open) {
  final container = ProviderScope.containerOf(context);
  final bangla = context.isBangla;
  // The answered day no longer gets reminders: plan again.
  container.read(journeyReminderReplanProvider.notifier).bump();
  unawaited(openQuranJourneyLab(context));
  if (open.action == JourneyReminderAction.listen) {
    unawaited(
      container.read(journeyAudioProvider.notifier).listen(bangla: bangla),
    );
  }
}

const _prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
const _offsets = [-30, -10, 0, 10, 30];
const _weekdayNames = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

/// J4 on the developer page: the journey's reminder settings, what is
/// planned, and a test.
class JourneyReminderLabSection extends ConsumerWidget {
  const JourneyReminderLabSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final view = ref.watch(journeyControllerProvider);
    final plan = ref.watch(journeyReminderPlanProvider).value;
    final journey = view.journey;
    final ctl = ref.read(journeyControllerProvider.notifier);
    final pref = journey?.config.reminder ?? const JourneyReminderPref();

    void save(JourneyReminderPref next) {
      unawaited(ctl.updateSettings(reminder: next));
    }

    final text = TextStyle(color: tokens.textPrimary, fontSize: 13);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('J4 · reminders', style: Theme.of(context).textTheme.titleMedium),
        if (journey == null)
          Text('Make a journey first.', style: text)
        else ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Remind me'),
            value: pref.enabled,
            onChanged: (v) => save(pref.copyWith(enabled: v)),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(
                  pref.minuteOfDay == null
                      ? 'Fixed time'
                      : 'At ${_clock(pref.minuteOfDay!)}',
                ),
                selected: pref.minuteOfDay != null,
                onSelected: (_) async {
                  final m = pref.minuteOfDay ?? 21 * 60;
                  final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay(hour: m ~/ 60, minute: m % 60),
                  );
                  if (t == null) return;
                  save(
                    JourneyReminderPref(
                      enabled: pref.enabled,
                      minuteOfDay: t.hour * 60 + t.minute,
                      weekdays: pref.weekdays,
                      style: pref.style,
                      afterIsha: pref.afterIsha,
                    ),
                  );
                },
              ),
              for (final p in _prayers)
                ChoiceChip(
                  label: Text(p),
                  selected: pref.minuteOfDay == null && pref.prayer == p,
                  onSelected: (_) => save(
                    JourneyReminderPref(
                      enabled: pref.enabled,
                      prayer: p,
                      offsetMinutes: pref.offsetMinutes,
                      weekdays: pref.weekdays,
                      style: pref.style,
                      afterIsha: pref.afterIsha,
                    ),
                  ),
                ),
            ],
          ),
          if (pref.minuteOfDay == null && pref.prayer != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final o in _offsets)
                  ChoiceChip(
                    label: Text(o == 0 ? 'at start' : '${o > 0 ? '+' : ''}$o'),
                    selected: pref.offsetMinutes == o,
                    onSelected: (_) => save(pref.copyWith(offsetMinutes: o)),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            children: [
              for (var d = 1; d <= 7; d++)
                FilterChip(
                  label: Text(_weekdayNames[d - 1]),
                  selected: pref.weekdays.contains(d),
                  onSelected: (on) {
                    final days = {...pref.weekdays};
                    on ? days.add(d) : days.remove(d);
                    save(pref.copyWith(weekdays: days.toList()..sort()));
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final s in const ['silent', 'gentle', 'strong'])
                ChoiceChip(
                  label: Text(s),
                  selected: pref.style == s,
                  onSelected: (_) => save(pref.copyWith(style: s)),
                ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Second reminder after Isha'),
            subtitle: const Text('Only if the day is not done'),
            value: pref.afterIsha,
            onChanged: (v) => save(pref.copyWith(afterIsha: v)),
          ),
          Text('Planned:', style: text),
          if (plan == null || plan.entries.isEmpty)
            Text('nothing (done, paused, answered, or off)', style: text)
          else
            for (final e in plan.entries)
              Text(
                '${e.notice.dayKey} ${e.notice.kind.name} '
                '${_clock(e.notice.at.hour * 60 + e.notice.at.minute)} '
                '${e.notice.style} · ${e.texts.body}',
                style: text,
              ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => unawaited(_showNow(ref, journey, context)),
                child: const Text('Show one now'),
              ),
              OutlinedButton(
                onPressed: () async {
                  await clearJourneyReminderHandledDays();
                  ref.read(journeyReminderReplanProvider.notifier).bump();
                },
                child: const Text('Forget answered days'),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Future<void> _showNow(
    WidgetRef ref,
    JourneyState journey,
    BuildContext context,
  ) async {
    final bangla = context.isBangla;
    final now = DateTime.now();
    final day = journey.days[journeyDayKey(now)];
    final goal = day?.goalSeconds ?? journey.config.dailySeconds;
    final done = day?.activeSeconds ?? 0;
    final notice = JourneyReminderNotice(
      journeyId: journey.config.id,
      dayKey: journeyDayKey(now),
      kind: JourneyReminderKind.main,
      at: now,
      style: journey.config.reminder.style,
      variant: done > 0
          ? JourneyReminderVariant.partial
          : JourneyReminderVariant.notStarted,
      goalSeconds: goal,
      secondsLeft: (goal - done).clamp(0, goal),
      position: journey.position,
    );
    final service = ref.read(reminderNotificationServiceProvider);
    await service.initialize();
    await showJourneyReminderNow(
      service.plugin,
      JourneyReminderEntry(
        notice,
        journeyReminderTexts(notice, bangla: bangla),
      ),
    );
  }
}

String _clock(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:'
    '${(minute % 60).toString().padLeft(2, '0')}';
