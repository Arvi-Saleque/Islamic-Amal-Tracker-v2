import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/utils/app_date_formatter.dart';
import 'reminder_presets.dart';
import 'reminder_repository.dart';
import 'reminder_category_repository.dart';
import 'reminder_notification_service.dart';
import '../presentation/widgets/reminder_schedule_helpers.dart';
import '../../prayer/data/prayer_settings_repository.dart';
import '../../prayer/data/prayer_notification_scheduler.dart';

class SmartSuggestion {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final String colorToken;
  final Future<void> Function() onAccept;
  final String ruleType;

  const SmartSuggestion({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.colorToken,
    required this.onAccept,
    required this.ruleType,
  });
}

final smartReminderEngineProvider = Provider<SmartReminderEngine>((ref) {
  return SmartReminderEngine(
    database: ref.watch(appDatabaseProvider),
    ref: ref,
  );
});

class SmartReminderEngine {
  final AppDatabase _database;
  final Ref _ref;

  SmartReminderEngine({required AppDatabase database, required Ref ref})
    : _database = database,
      _ref = ref;

  static const String _statePrefix = 'smart_suggestion.state.';
  static const String _laterPrefix = 'smart_suggestion.later.';

  Future<String?> getSuggestionState(String id) async {
    final key = '$_statePrefix$id';
    final query = _database.select(_database.appSettings)
      ..where((s) => s.key.equals(key));
    final row = await query.getSingleOrNull();
    return row?.value;
  }

  Future<void> setSuggestionState(String id, String state) async {
    final key = '$_statePrefix$id';
    await _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: key,
            value: state,
            updatedAt: drift.Value(DateTime.now()),
          ),
        );
  }

  Future<DateTime?> getRemindLaterUntil(String id) async {
    final key = '$_laterPrefix$id';
    final query = _database.select(_database.appSettings)
      ..where((s) => s.key.equals(key));
    final row = await query.getSingleOrNull();
    if (row == null) return null;
    return DateTime.tryParse(row.value);
  }

  Future<void> setRemindLaterUntil(String id, DateTime until) async {
    final key = '$_laterPrefix$id';
    await _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: key,
            value: until.toIso8601String(),
            updatedAt: drift.Value(DateTime.now()),
          ),
        );
  }

  Future<List<SmartSuggestion>> evaluateSuggestions(
    BuildContext context,
  ) async {
    final l10n = AppLocalizations.of(context);
    final list = <SmartSuggestion>[];

    final now = DateTime.now();
    final allRules = await _database.select(_database.reminderRules).get();
    final activeRules = allRules
        .where((r) => r.isEnabled && r.deletedAt == null)
        .toList();

    // ────────────────────────────────────────────────────────────────
    // RULE 1: Missed Fajr -> Sleep Reminder Suggestion
    // ────────────────────────────────────────────────────────────────
    const missedFajrId = 'missed_fajr_sleep_reminder';
    if (await _shouldEvaluate(missedFajrId)) {
      final sleepEnabled = activeRules.any(
        (r) =>
            r.targetId == 'sleep_reminder_fajr' ||
            r.titleKey == 'sleepReminderFajrPreset',
      );
      if (!sleepEnabled) {
        final sevenDaysAgo = now.subtract(const Duration(days: 7));
        final fajrLogsQuery = _database.select(_database.prayerLogs)
          ..where(
            (l) =>
                l.prayerName.equals('fajr') &
                l.prayerDate.isBiggerOrEqualValue(sevenDaysAgo) &
                (l.fardStatus.equals(FardStatus.missed.value) |
                    l.fardStatus.equals(FardStatus.kaza.value)),
          );
        final missedFajrCount = (await fajrLogsQuery.get()).length;

        if (missedFajrCount >= 3) {
          list.add(
            SmartSuggestion(
              id: missedFajrId,
              title: l10n.suggestionMissedFajrTitle,
              description: l10n.suggestionMissedFajrDesc,
              icon: Icons.nights_stay_rounded,
              colorToken: 'settings',
              ruleType: 'missed_fajr',
              onAccept: () => _acceptPreset(
                context: context,
                presetId: 'sleep_reminder_fajr',
                deliveryMode: DeliveryMode.gentleBeep,
              ),
            ),
          );
        }
      }
    }

    // ────────────────────────────────────────────────────────────────
    // RULE 2: Late Completion -> Move Reminder Time
    // ────────────────────────────────────────────────────────────────
    for (final rule in activeRules) {
      final lateRuleId = 'late_completion_${rule.id}';
      if (rule.targetType != ReminderTargetType.trackerItem.value) continue;
      if (rule.scheduleType != ReminderScheduleType.fixedTime.value &&
          rule.scheduleType != 'fixed_time') {
        continue;
      }

      int? scheduledHour = rule.hour;
      int? scheduledMinute = rule.minute;
      if (scheduledHour == null && rule.fixedTimeMinutes != null) {
        scheduledHour = rule.fixedTimeMinutes! ~/ 60;
        scheduledMinute = rule.fixedTimeMinutes! % 60;
      }
      if (scheduledHour == null || scheduledMinute == null) continue;

      if (await _shouldEvaluate(lateRuleId)) {
        final sevenDaysAgo = now.subtract(const Duration(days: 7));
        // Query daily checklist item completions
        final logsQuery = _database.select(_database.dailyAmalLogs)
          ..where(
            (l) =>
                l.trackerItemId.equals(rule.targetId) &
                l.logDate.isBiggerOrEqualValue(sevenDaysAgo) &
                l.isCompleted.equals(true) &
                l.completedAt.isNotNull(),
          );
        final logs = await logsQuery.get();

        if (logs.length >= 3) {
          var lateCompletions = 0;
          var totalDiffMinutes = 0;
          for (final log in logs) {
            final comp = log.completedAt!;
            final compMins = comp.hour * 60 + comp.minute;
            final schedMins = scheduledHour * 60 + scheduledMinute;
            final diff = compMins - schedMins;
            // Completed 60+ minutes later
            if (diff >= 60) {
              lateCompletions++;
              totalDiffMinutes += diff;
            }
          }

          if (lateCompletions >= 3) {
            final avgDiff = totalDiffMinutes ~/ lateCompletions;
            final newMins =
                (scheduledHour * 60 + scheduledMinute + avgDiff) % 1440;
            final newHour = newMins ~/ 60;
            final newMinute =
                (newMins % 60) ~/ 10 * 10; // round to nearest 10 mins

            final newTimeOfDay = TimeOfDay(hour: newHour, minute: newMinute);
            final newTimeStr = _formatTime(newTimeOfDay);

            list.add(
              SmartSuggestion(
                id: lateRuleId,
                title: l10n.suggestionLateCompletionTitle,
                description: l10n.lateCompletionSuggestionDescription(
                  newTimeStr,
                ),
                icon: Icons.auto_awesome_rounded,
                colorToken: 'amal',
                ruleType: 'late_completion',
                onAccept: () async {
                  final repo = _ref.read(reminderRepositoryProvider);
                  await repo.saveFixedTimeReminder(
                    targetType: ReminderTargetType.values.firstWhere(
                      (e) => e.value == rule.targetType,
                    ),
                    targetId: rule.targetId,
                    title: rule.title,
                    hour: newHour,
                    minute: newMinute,
                    daysOfWeek: decodeReminderDaysOfWeek(rule.daysOfWeek),
                    note: rule.note,
                    categoryId: rule.categoryId,
                  );
                  // Reschedule alarm
                  final allLatestRules = await repo.watchEnabledRules().first;
                  final updatedRule = allLatestRules.firstWhere(
                    (r) => r.targetId == rule.targetId,
                  );
                  await _ref
                      .read(reminderNotificationServiceProvider)
                      .scheduleReminder(updatedRule);
                },
              ),
            );
          }
        }
      }
    }

    // ────────────────────────────────────────────────────────────────
    // RULE 3: Bundling -> 3+ Reminders scheduled within 10 minutes
    // ────────────────────────────────────────────────────────────────
    const bundlingId = 'reminders_bundling_suggestion';
    if (await _shouldEvaluate(bundlingId)) {
      final fixedRules = activeRules
          .where(
            (r) =>
                r.scheduleType == ReminderScheduleType.fixedTime.value ||
                r.scheduleType == 'fixed_time',
          )
          .toList();
      if (fixedRules.length >= 3) {
        final timeMap = <int, List<ReminderRule>>{};
        for (final rule in fixedRules) {
          int? scheduledMins = rule.hour != null && rule.minute != null
              ? (rule.hour! * 60 + rule.minute!)
              : rule.fixedTimeMinutes;
          if (scheduledMins != null) {
            timeMap.putIfAbsent(scheduledMins, () => []).add(rule);
          }
        }

        final sortedTimes = timeMap.keys.toList()..sort();
        // Check for 3+ reminders within any 10-minute window
        for (var i = 0; i < sortedTimes.length; i++) {
          final t1 = sortedTimes[i];
          final cluster = <ReminderRule>[...timeMap[t1]!];
          for (var j = i + 1; j < sortedTimes.length; j++) {
            final t2 = sortedTimes[j];
            if (t2 - t1 <= 10) {
              cluster.addAll(timeMap[t2]!);
            } else {
              break;
            }
          }

          if (cluster.length >= 3) {
            final firstTimeOfDay = TimeOfDay(hour: t1 ~/ 60, minute: t1 % 60);
            final targetTimeStr = _formatTime(firstTimeOfDay);

            list.add(
              SmartSuggestion(
                id: bundlingId,
                title: l10n.suggestionBundlingTitle,
                description: l10n.bundlingSuggestionDescription(targetTimeStr),
                icon: Icons.space_dashboard_rounded,
                colorToken: 'settings',
                ruleType: 'bundling',
                onAccept: () async {
                  final repo = _ref.read(reminderRepositoryProvider);
                  final service = _ref.read(
                    reminderNotificationServiceProvider,
                  );
                  for (final rule in cluster) {
                    await repo.saveFixedTimeReminder(
                      targetType: ReminderTargetType.values.firstWhere(
                        (e) => e.value == rule.targetType,
                      ),
                      targetId: rule.targetId,
                      title: rule.title,
                      hour: t1 ~/ 60,
                      minute: t1 % 60,
                      daysOfWeek: decodeReminderDaysOfWeek(rule.daysOfWeek),
                      note: rule.note,
                      categoryId: rule.categoryId,
                    );
                  }
                  // Reschedule all
                  final allLatestRules = await repo.watchEnabledRules().first;
                  await service.rescheduleAllActiveReminders(allLatestRules);
                },
              ),
            );
            break; // only suggest one bundle cluster at a time
          }
        }
      }
    }

    // ────────────────────────────────────────────────────────────────
    // RULE 4: Low progress after 6:00 PM -> Streak Protection
    // ────────────────────────────────────────────────────────────────
    const lowProgressId = 'low_progress_streak_protection';
    if (await _shouldEvaluate(lowProgressId)) {
      final streakEnabled = activeRules.any(
        (r) => r.targetId == 'night_amal' || r.targetId == 'streak_protection',
      );
      if (now.hour >= 18 && !streakEnabled) {
        // Count active non-archived checklist trackers
        final trackersCountList =
            await (_database.select(_database.trackerItems)..where(
                  (t) => t.isArchived.equals(false) & t.deletedAt.isNull(),
                ))
                .get();
        final totalChecklists = trackersCountList.length;

        final completedCountList =
            await (_database.select(_database.dailyAmalLogs)..where(
                  (l) =>
                      l.logDate.equals(DateTime(now.year, now.month, now.day)) &
                      l.isCompleted.equals(true),
                ))
                .get();
        final completed = completedCountList.length;

        if (totalChecklists >= 3 && (completed / totalChecklists) < 0.4) {
          list.add(
            SmartSuggestion(
              id: lowProgressId,
              title: l10n.suggestionLowProgressTitle,
              description: l10n.suggestionLowProgressDesc,
              icon: Icons.volunteer_activism_rounded,
              colorToken: 'amal',
              ruleType: 'low_amal',
              onAccept: () => _acceptPreset(
                context: context,
                presetId: 'streak_protection',
                deliveryMode: DeliveryMode.gentleBeep,
              ),
            ),
          );
        }
      }
    }

    // ────────────────────────────────────────────────────────────────
    // RULE 5: Friday -> Surah Kahf/Jumu‘ah prep suggestion
    // ────────────────────────────────────────────────────────────────
    const fridayPresetId = 'friday_routine_suggestion';
    if (await _shouldEvaluate(fridayPresetId)) {
      final isFridayWindow =
          now.weekday == DateTime.friday ||
          (now.weekday == DateTime.thursday && now.hour >= 18);
      if (isFridayWindow) {
        final kahfEnabled = activeRules.any(
          (r) => r.targetId == 'surah_kahf_friday',
        );
        final jumuahEnabled = activeRules.any(
          (r) => r.targetId == 'jumuah_prep_preset',
        );

        if (!kahfEnabled || !jumuahEnabled) {
          list.add(
            SmartSuggestion(
              id: fridayPresetId,
              title: l10n.suggestionFridayTitle,
              description: l10n.suggestionFridayDesc,
              icon: Icons.mosque_rounded,
              colorToken: 'prayer',
              ruleType: 'friday',
              onAccept: () async {
                if (!context.mounted) return;
                if (!kahfEnabled) {
                  await _acceptPreset(
                    context: context,
                    presetId: 'surah_kahf_friday',
                    deliveryMode: DeliveryMode.gentleBeep,
                  );
                }
                if (!context.mounted) return;
                if (!jumuahEnabled) {
                  await _acceptPreset(
                    context: context,
                    presetId: 'jumuah_prep_preset',
                    deliveryMode: DeliveryMode.gentleBeep,
                  );
                }
              },
            ),
          );
        }
      }
    }

    // ────────────────────────────────────────────────────────────────
    // RULE 6: Ramadan -> Suhur alarm suggestion
    // ────────────────────────────────────────────────────────────────
    const ramadanId = 'ramadan_suhur_suggestion';
    if (await _shouldEvaluate(ramadanId)) {
      final hijri = AppDateFormatter.gregorianToHijri(now);
      final isRamadan = hijri.$2 == 9; // Month 9 is Ramadan!

      if (isRamadan) {
        final suhurEnabled = activeRules.any(
          (r) => r.targetId == 'suhur_reminder',
        );
        if (!suhurEnabled) {
          list.add(
            SmartSuggestion(
              id: ramadanId,
              title: l10n.suggestionRamadanTitle,
              description: l10n.suggestionRamadanDesc,
              icon: Icons.restaurant_rounded,
              colorToken: 'prayer',
              ruleType: 'ramadan',
              onAccept: () => _acceptPreset(
                context: context,
                presetId: 'suhur_reminder',
                deliveryMode: DeliveryMode.strongAlarm,
              ),
            ),
          );
        }
      }
    }

    return list;
  }

  Future<bool> _shouldEvaluate(String id) async {
    final state = await getSuggestionState(id);
    if (state == 'accepted' || state == 'dismissed') return false;

    final laterUntil = await getRemindLaterUntil(id);
    if (laterUntil != null && laterUntil.isAfter(DateTime.now())) {
      return false;
    }
    return true;
  }

  Future<void> _acceptPreset({
    required BuildContext context,
    required String presetId,
    required DeliveryMode deliveryMode,
  }) async {
    final preset = reminderPresets.firstWhere((p) => p.id == presetId);

    final resolvedTitle = getLocalizedReminderTitle(
      context,
      preset.titleKey,
      preset.titleKey,
    );
    final resolvedNote =
        getLocalizedReminderNote(
          context,
          preset.defaultNoteKey,
          preset.defaultNoteKey,
        ) ??
        '';

    final repo = _ref.read(reminderRepositoryProvider);
    final categoryRepo = _ref.read(reminderCategoryRepositoryProvider);
    await categoryRepo.ensureDefaultReminderCategories();
    final categories = await categoryRepo.getReminderCategories();

    final worshipCategory = categories.firstWhere(
      (c) => c.name.toLowerCase() == preset.categoryName.toLowerCase(),
      orElse: () => categories.first,
    );

    final defaultHour = preset.defaultHour ?? 9;
    final defaultMinute = preset.defaultMinute ?? 0;

    final isFixedTime = preset.scheduleType == ReminderScheduleType.fixedTime;

    if (isFixedTime) {
      final rule = await repo.saveFixedTimeReminder(
        targetType: ReminderTargetType.custom,
        targetId: presetId,
        title: resolvedTitle,
        hour: defaultHour,
        minute: defaultMinute,
        daysOfWeek: preset.weekdays ?? const [],
        note: resolvedNote,
        categoryId: worshipCategory.id,
      );

      // Explicitly update delivery mode, titleKey and descriptionKey in the database
      final db = _ref.read(appDatabaseProvider);
      await (db.update(
        db.reminderRules,
      )..where((r) => r.id.equals(rule.id))).write(
        ReminderRulesCompanion(
          deliveryMode: drift.Value(deliveryMode.value),
          titleKey: drift.Value(preset.titleKey),
          descriptionKey: drift.Value(preset.defaultNoteKey),
        ),
      );

      final allRules = await repo.watchEnabledRules().first;
      final savedRule = allRules.firstWhere((r) => r.targetId == presetId);
      await _ref
          .read(reminderNotificationServiceProvider)
          .scheduleReminder(savedRule);
    } else {
      final rule = await repo.savePrayerRelativeReminder(
        targetType: ReminderTargetType.custom,
        targetId: presetId,
        title: resolvedTitle,
        scheduleType: preset.scheduleType,
        anchorPrayer: preset.prayerAnchor ?? 'fajr',
        anchorOffset: preset.offsetMinutes ?? 15,
        note: resolvedNote,
        categoryId: worshipCategory.id,
        deliveryMode: deliveryMode,
      );

      // Explicitly update titleKey and descriptionKey in the database
      final db = _ref.read(appDatabaseProvider);
      await (db.update(
        db.reminderRules,
      )..where((r) => r.id.equals(rule.id))).write(
        ReminderRulesCompanion(
          titleKey: drift.Value(preset.titleKey),
          descriptionKey: drift.Value(preset.defaultNoteKey),
        ),
      );

      try {
        final settings = await _ref.read(prayerTimeSettingsProvider.future);
        if (settings.hasLocation) {
          final allRules = await repo.watchEnabledRules().first;
          final savedRule = allRules.firstWhere((r) => r.targetId == presetId);
          await _ref
              .read(prayerNotificationSchedulerProvider)
              .scheduleRuleForDays(savedRule, settings);
        }
      } catch (_) {
        // Best effort
      }
    }
  }

  /// Formats a [TimeOfDay] as a 12-hour string without needing [BuildContext].
  static String _formatTime(TimeOfDay time) {
    final h = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final m = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $period';
  }
}
