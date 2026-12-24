import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/database/app_database.dart';
import '../../core/database/database_enums.dart';
import '../../core/database/database_provider.dart';
import '../../core/database/routine_time_key.dart';
import '../../core/sync/sync_device_id_service.dart';
import '../../core/sync/sync_metadata_dao.dart';
import '../../core/sync/sync_outbox_dao.dart';
import '../../core/sync/sync_outbox_writer.dart';
import '../../core/utils/app_date_utils.dart';
import '../../core/utils/id_generator.dart';
import '../../core/utils/id_generator_provider.dart';
import '../goals/data/goals_repository.dart';
import '../prayer/data/prayer_repository.dart';
import '../prayer/data/prayer_settings_repository.dart';
import '../prayer/domain/prayer_gender.dart';
import '../settings/data/settings_repository.dart';
import '../tracker/data/tracker_action_event_repository.dart';
import '../tracker/data/tracker_repository.dart';
import '../tracker/presentation/reading/widgets/reading_helpers.dart';
import 'demo_flag.dart';

/// The screen-recording build ([kDemoDataFlag], set only by
/// `aab-install.ps1 -Demo`). Never on for Play builds.
const bool kDemoDataBuild = kDemoDataFlag || bool.fromEnvironment('DEMO_DATA');

const _doneKey = 'demo_recording_seed_v1';

/// Screen-recording build only ([kDemoDataBuild]): once, right after
/// onboarding, fills the last 30 days with a realistic history (prayers,
/// amal, dhikr, reading, muhasabah, goals, focus) for the items the user's
/// onboarding made, so every page has something to show. Runs only for a
/// guest (nothing reaches any account) and never again on this install.
final demoRecordingSeedProvider = FutureProvider<void>((ref) async {
  if (!kDemoDataBuild) return;
  // Everything from the container is taken now: after an await this
  // provider may have been rebuilt, and an old Ref must not be used then.
  final deps = _DemoDeps(
    db: ref.read(appDatabaseProvider),
    idGenerator: ref.read(idGeneratorProvider),
    actionEvents: ref.read(trackerActionEventRepositoryProvider),
    settings: ref.read(settingsRepositoryProvider),
    prayerSettings: ref.read(prayerSettingsRepositoryProvider),
    goals: ref.read(goalsRepositoryProvider),
  );
  final seeded = ref.read(databaseSeedProvider.future);
  if (_running) return;
  _running = true;
  final log = _DemoLog();
  try {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_doneKey) == true) {
      await log.write('already done');
      return;
    }
    await seeded;
    // The finish step adds the preset items right before it completes.
    await Future<void>.delayed(const Duration(seconds: 4));
    final metadata = SyncMetadataDao(deps.db);
    if (await metadata.getValue(SyncMetadataKeys.currentUserId) != null) {
      await log.write('signed in, skipped');
      return;
    }
    await log.write('start');
    await _DemoSeeder(deps, metadata, log).run();
    // Only a full run counts; a failed one runs again on the next start.
    await prefs.setBool(_doneKey, true);
    await log.write('done');
  } catch (error, stack) {
    await log.write('FAILED: $error\n$stack');
  } finally {
    _running = false;
  }
});

var _running = false;

class _DemoDeps {
  const _DemoDeps({
    required this.db,
    required this.idGenerator,
    required this.actionEvents,
    required this.settings,
    required this.prayerSettings,
    required this.goals,
  });

  final AppDatabase db;
  final IdGenerator idGenerator;
  final TrackerActionEventRepository actionEvents;
  final SettingsRepository settings;
  final PrayerSettingsRepository prayerSettings;
  final GoalsRepository goals;
}

/// Progress in the app's external files folder
/// (`/sdcard/Android/data/com.amaltracker.app/files/demo-seed.txt`), so it
/// can be read with adb on a release build.
class _DemoLog {
  Future<void> write(String line) async {
    debugPrint('Demo data: $line');
    try {
      final dir = await getExternalStorageDirectory();
      if (dir == null) return;
      final file = File('${dir.path}/demo-seed.txt');
      await file.writeAsString(
        '${DateTime.now().toIso8601String()} $line\n',
        mode: FileMode.append,
        flush: true,
      );
    } catch (_) {}
  }
}

class _DemoSeeder {
  _DemoSeeder(this._deps, SyncMetadataDao metadata, this._log)
    : _db = _deps.db,
      _tracker = TrackerRepository(
        database: _deps.db,
        idGenerator: _deps.idGenerator,
        actionEventRepository: _deps.actionEvents,
        outboxWriter: SyncOutboxWriter(SyncOutboxDao(_deps.db)),
        deviceIdService: SyncDeviceIdService(metadata),
        currentUserIdReader: () =>
            metadata.getValue(SyncMetadataKeys.currentUserId),
        // The past 30 days are written on purpose.
        enforceHistoricalEditWindow: false,
      ),
      _prayers = PrayerRepository(
        database: _deps.db,
        idGenerator: _deps.idGenerator,
        actionEventRepository: _deps.actionEvents,
        outboxWriter: SyncOutboxWriter(SyncOutboxDao(_deps.db)),
        deviceIdService: SyncDeviceIdService(metadata),
        currentUserIdReader: () =>
            metadata.getValue(SyncMetadataKeys.currentUserId),
      );

  final _DemoDeps _deps;
  final _DemoLog _log;
  final AppDatabase _db;
  final TrackerRepository _tracker;
  final PrayerRepository _prayers;

  static const _days = 30;

  /// How each past day went, oldest first (index 0 = 30 days ago): 4 =
  /// everything, 3 = most, 2 = half, 1 = little. The last 12 days are all
  /// prayers, so Home shows a streak.
  static const _quality = [
    3, 2, 4, 3, 1, 3, 4, 2, 3, 4, //
    3, 2, 4, 4, 3, 2, 3, 4, //
    4, 4, 3, 4, 4, 4, 3, 4, 4, 4, 3, 4,
  ];

  late final DateTime _today;
  PrayerGender? _gender;

  Future<void> run() async {
    _today = AppDateUtils.dateOnly(DateTime.now());
    _gender = prayerGenderFromValue(
      await _deps.settings.getSettingValue(prayerGenderSettingKey),
    );
    final jumuah =
        _gender != PrayerGender.female &&
        await _deps.prayerSettings.watchJumuahTrackingEnabled().first;

    final items = await (_db.select(
      _db.trackerItems,
    )..where((t) => t.isArchived.equals(false) & t.deletedAt.isNull())).get();
    // Stats count an item only from the day it was made.
    final made = _today.subtract(const Duration(days: _days + 5));
    await (_db.update(_db.trackerItems)
          ..where((t) => t.isArchived.equals(false) & t.deletedAt.isNull()))
        .write(TrackerItemsCompanion(createdAt: Value(made)));

    final amal = items
        .where(
          (i) =>
              i.section == TrackerSection.dailyAmal.value ||
              i.section == TrackerSection.habit.value,
        )
        .toList();
    final dhikr = items
        .where((i) => i.section == TrackerSection.dhikr.value)
        .toList();
    final reading = items
        .where((i) => i.section == TrackerSection.reading.value)
        .toList();

    await _log.write(
      'items: ${amal.length} amal, ${dhikr.length} dhikr, '
      '${reading.length} reading; gender $_gender, jumuah $jumuah',
    );
    for (var i = 0; i < _days; i++) {
      final day = _today.subtract(Duration(days: _days - i));
      final q = _quality[i];
      await _prayerDay(day, q, jumuah, i);
      await _amalDay(day, amal, q, i);
      await _dhikrDay(day, dhikr, q);
      await _readingDay(day, reading, q, i);
      if (i % 10 == 9) await _log.write('day ${i + 1}/$_days');
    }
    await _todayProgress(amal, dhikr, jumuah);
    await _log.write('today done');
    await _reflections();
    await _log.write('muhasabah done');
    await _goals();
    await _log.write('goals done');
    await _focus();
  }

  // Prayers ------------------------------------------------------------------

  Future<void> _prayerDay(DateTime day, int q, bool jumuah, int i) async {
    await _prayers.ensurePrayerLogsForDate(day, jumuahTrackingEnabled: jumuah);
    final logs = await _prayers.getPrayerLogsForDate(day);
    const order = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    for (final log in logs) {
      final index = order.indexOf(log.prayerName);
      if (index < 0) continue;
      // q 1: Asr and Isha missed; q 2: Asr late; q 3: one prayed alone.
      final missed = q == 1 && (index == 2 || index == 4);
      final late = q == 2 && index == 2;
      final alone = q == 3 && index == (i % 5);
      await _markPrayer(
        log,
        day,
        index,
        missed: missed,
        late: late,
        alone: alone,
      );
      if (missed) continue;
      final sunnahOk = q >= 3 || index != 1;
      if (log.sunnahBeforeRakat > 0) {
        await _prayers.updateSunnahBeforeStatus(
          prayerLogId: log.id,
          status: sunnahOk ? SunnahStatus.prayed : SunnahStatus.missed,
        );
      }
      if (log.sunnahAfterRakat > 0) {
        await _prayers.updateSunnahAfterStatus(
          prayerLogId: log.id,
          status: q >= 2 ? SunnahStatus.prayed : SunnahStatus.missed,
        );
      }
      if (log.witrRakat > 0) {
        await _prayers.updateWitrStatus(
          prayerLogId: log.id,
          status: q >= 2 ? WitrStatus.prayed : WitrStatus.missed,
        );
      }
    }
  }

  Future<void> _markPrayer(
    PrayerLog log,
    DateTime day,
    int index, {
    bool missed = false,
    bool late = false,
    bool alone = false,
  }) async {
    final at = DateTime(day.year, day.month, day.day, 5 + index * 3, 20);
    if (log.isJumuah) {
      await _prayers.updateJumuahStatus(
        prayerLogId: log.id,
        status: missed ? JumuahStatus.missed : JumuahStatus.prayedJumuah,
        actionAt: at,
      );
      return;
    }
    if (missed) {
      await _prayers.updateFardStatus(
        prayerLogId: log.id,
        fardStatus: FardStatus.missed,
        actionAt: at,
      );
      return;
    }
    final mark = late
        ? FardMark.late
        : (alone || _gender == PrayerGender.female)
        ? FardMark.awal
        : FardMark.jamaah;
    final statuses = fardMarkStatuses(mark, _gender);
    await _prayers.updateFardStatus(
      prayerLogId: log.id,
      fardStatus: FardStatus.prayed,
      punctualityStatus: statuses.punctuality,
      jamaatStatus: statuses.jamaat,
      actionAt: at,
    );
  }

  // Amal, dhikr, reading ------------------------------------------------------

  Future<void> _amalDay(
    DateTime day,
    List<TrackerItem> items,
    int q,
    int i,
  ) async {
    for (var k = 0; k < items.length; k++) {
      // q 4: all; 3: all but every 4th; 2: half; 1: a third.
      final done = switch (q) {
        4 => true,
        3 => (k + i) % 4 != 0,
        2 => (k + i).isEven,
        _ => (k + i) % 3 == 0,
      };
      if (!done) continue;
      await _tracker.setDailyAmalCompletion(
        trackerItemId: items[k].id,
        date: day,
        isCompleted: true,
      );
    }
  }

  Future<void> _dhikrDay(
    DateTime day,
    List<TrackerItem> items,
    int q, {
    bool Function(RoutineTimeKey key)? onlyTimes,
  }) async {
    for (final item in items) {
      final times = RoutineTimeKey.listFromValue(item.routineSlot);
      final fraction = switch (q) {
        4 => 1.0,
        3 => 1.0,
        2 => 0.6,
        _ => 0.3,
      };
      if (times.isEmpty) {
        if (onlyTimes != null) continue;
        final target = (item.targetValue ?? 33).round();
        await _tracker.addDhikrCount(
          trackerItemId: item.id,
          date: day,
          amount: (target * fraction).round().clamp(1, target),
        );
        continue;
      }
      for (var t = 0; t < times.length; t++) {
        final key = times[t];
        if (onlyTimes != null && !onlyTimes(key)) continue;
        // q 3 leaves the last time of the day undone.
        if (q == 3 && t == times.length - 1 && times.length > 1) continue;
        var target = dhikrRoutineSlotTarget(item, key);
        if (target <= 0) target = (item.targetValue ?? 33).round();
        await _tracker.addDhikrCount(
          trackerItemId: item.id,
          date: day,
          amount: (target * fraction).round().clamp(1, target),
          routineSlot: key,
        );
      }
    }
  }

  Future<void> _readingDay(
    DateTime day,
    List<TrackerItem> items,
    int q,
    int i,
  ) async {
    for (var k = 0; k < items.length; k++) {
      if (q <= 1 || (q == 2 && (k + i).isOdd)) continue;
      final item = items[k];
      final target = item.targetValue ?? 10;
      final unit = ReadingUnit.values.firstWhere(
        (u) => u.value == item.unit,
        orElse: () => ReadingUnit.minutes,
      );
      await _tracker.setReadingProgress(
        trackerItemId: item.id,
        date: day,
        readingType: inferReadingTypeForItem(item: item),
        completedValue: q == 2 ? (target / 2).ceilToDouble() : target,
        unit: unit,
        routineSlot: RoutineTimeKey.firstFromValue(item.routineSlot),
      );
    }
  }

  /// Today: the prayers whose time has surely passed, a few amal, and the
  /// morning dhikr, so the pages show progress and work left to do.
  Future<void> _todayProgress(
    List<TrackerItem> amal,
    List<TrackerItem> dhikr,
    bool jumuah,
  ) async {
    final now = DateTime.now();
    final minute = now.hour * 60 + now.minute;
    // Late enough that the window is over on any day in Bangladesh.
    const doneAfter = [7 * 60, 16 * 60, 17 * 60 + 50, 19 * 60 + 15, 23 * 60];
    await _prayers.ensurePrayerLogsForDate(
      _today,
      jumuahTrackingEnabled: jumuah,
    );
    final logs = await _prayers.getPrayerLogsForDate(_today);
    const order = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
    for (final log in logs) {
      final index = order.indexOf(log.prayerName);
      if (index < 0 || minute < doneAfter[index]) continue;
      await _markPrayer(log, _today, index);
      if (log.sunnahBeforeRakat > 0) {
        await _prayers.updateSunnahBeforeStatus(
          prayerLogId: log.id,
          status: SunnahStatus.prayed,
        );
      }
      if (log.sunnahAfterRakat > 0) {
        await _prayers.updateSunnahAfterStatus(
          prayerLogId: log.id,
          status: SunnahStatus.prayed,
        );
      }
    }
    for (var k = 0; k < amal.length; k += 2) {
      await _tracker.setDailyAmalCompletion(
        trackerItemId: amal[k].id,
        date: _today,
        isCompleted: true,
      );
    }
    const morning = {'tahajjud', 'after_fajr', 'duha'};
    await _dhikrDay(
      _today,
      dhikr,
      4,
      onlyTimes: (key) => morning.contains(key.value),
    );
  }

  // Muhasabah -----------------------------------------------------------------

  Future<void> _reflections() async {
    final itemId = await _reflectionItemId();
    if (itemId == null) return;
    const entries = [
      (
        'grateful',
        'আলহামদুলিল্লাহ, আজ পাঁচ ওয়াক্ত জামাতে পড়েছি।',
        'কাল ফজরের পর সূরা ইয়াসিন পড়ব।',
      ),
      (
        'peaceful',
        'সকালের আজকার নিয়মিত হচ্ছে, মন শান্ত লাগছে।',
        'অফিসে যাওয়ার পথে ইস্তিগফার করব।',
      ),
      (
        'struggling',
        'আসরের নামাজে দেরি হয়ে গেল, কাজে ডুবে ছিলাম।',
        'আসরের আগে মোবাইলে রিমাইন্ডার রাখব।',
      ),
      (
        'motivated',
        'তাহাজ্জুদে উঠতে পেরেছি, ইনশাআল্লাহ ধরে রাখব।',
        'রাত ১১টার আগে ঘুমাব।',
      ),
      (
        'hopeful',
        'আজ কুরআন তিলাওয়াত একটু বেশি হয়েছে।',
        'মাগরিবের পর তাফসির ১০ মিনিট।',
      ),
      (
        'tired',
        'সারাদিন ব্যস্ত, তবু ফরজ ছাড়িনি।',
        'কাল দুপুরে একটু বিশ্রাম নেব।',
      ),
      ('grateful', 'মায়ের সাথে অনেকক্ষণ কথা হলো, ভালো লাগল।', 'কাল সদকা দেব।'),
    ];
    var n = 0;
    for (var back = 1; back <= _days; back++) {
      if (back % 3 == 2) continue;
      final entry = entries[n % entries.length];
      n++;
      await _tracker.saveDailyReflection(
        trackerItemId: itemId,
        date: _today.subtract(Duration(days: back)),
        mood: entry.$1,
        shortNote: entry.$2,
        tomorrowIntention: entry.$3,
      );
    }
  }

  Future<String?> _reflectionItemId() async {
    final items = await (_db.select(
      _db.trackerItems,
    )..where((t) => t.isArchived.equals(false) & t.deletedAt.isNull())).get();
    for (final item in items) {
      if (item.title == 'Daily Reflection') return item.id;
    }
    final categories =
        await (_db.select(_db.trackerCategories)..where(
              (c) =>
                  c.section.equals(TrackerSection.gunah.value) &
                  c.isArchived.equals(false) &
                  c.deletedAt.isNull(),
            ))
            .get();
    if (categories.isEmpty) return null;
    final category = categories.firstWhere(
      (c) => c.name.toLowerCase() == 'custom',
      orElse: () => categories.first,
    );
    final id = await _tracker.createTrackerItem(
      section: TrackerSection.gunah,
      categoryId: category.id,
      title: 'Daily Reflection',
      trackerType: TrackerType.reflection,
      iconKey: 'lock',
      colorToken: 'reflection',
    );
    await (_db.update(_db.trackerItems)..where((t) => t.id.equals(id))).write(
      TrackerItemsCompanion(
        createdAt: Value(_today.subtract(const Duration(days: _days + 5))),
      ),
    );
    return id;
  }

  // Goals and tasks -------------------------------------------------------

  Future<void> _goals() async {
    final goals = _deps.goals;
    final quran = await goals.saveGoal(
      title: 'কুরআন খতম',
      note: 'প্রতিদিন ফজরের পর অর্থসহ পড়া',
      category: 'ibadah',
      targetDate: _today.add(const Duration(days: 75)),
      milestones: const [
        MilestoneDraft(title: '১-১০ পারা'),
        MilestoneDraft(title: '১১-২০ পারা'),
        MilestoneDraft(title: '২১-৩০ পারা'),
      ],
    );
    final mulk = await goals.saveGoal(
      title: 'সূরা মুলক মুখস্থ',
      category: 'ibadah',
      targetDate: _today.add(const Duration(days: 30)),
      milestones: const [
        MilestoneDraft(title: 'আয়াত ১-১০'),
        MilestoneDraft(title: 'আয়াত ১১-২০'),
        MilestoneDraft(title: 'আয়াত ২১-৩০'),
      ],
    );
    final exam = await goals.saveGoal(
      title: 'সেমিস্টার পরীক্ষার প্রস্তুতি',
      category: 'study',
      targetDate: _today.add(const Duration(days: 20)),
    );
    await _doneMilestones(goals, quran, 1);
    await _doneMilestones(goals, mulk, 1);

    final tomorrow = _today.add(const Duration(days: 1));
    final yesterday = _today.subtract(const Duration(days: 1));
    final tasks = <(String, String?, DateTime?, String?, int?, bool)>[
      ('৩ পৃষ্ঠা তিলাওয়াত (অর্থসহ)', quran, _today, 'after_fajr', 20, true),
      ('পারা ১১ শুরু', quran, tomorrow, 'after_fajr', 30, false),
      ('আয়াত ১১-১৫ মুখস্থ', mulk, _today, 'after_isha', 15, false),
      ('আয়াত ১-১০ শোনানো', mulk, yesterday, null, 10, true),
      ('অধ্যায় ৩ রিভিশন', exam, _today, null, 60, false),
      ('আগের বছরের প্রশ্ন সমাধান', exam, tomorrow, null, 90, false),
      ('নোট গুছিয়ে রাখা', exam, yesterday, null, 30, true),
      ('বাবার ওষুধ আনা', null, _today, null, null, false),
    ];
    for (final t in tasks) {
      final id = await goals.saveTask(
        title: t.$1,
        goalId: t.$2,
        day: t.$3,
        timeKey: t.$4,
        estimateMinutes: t.$5,
        category: t.$2 == null ? 'family' : null,
      );
      if (t.$6) await goals.setTaskDone(id, true);
    }
  }

  Future<void> _doneMilestones(
    GoalsRepository goals,
    String goalId,
    int n,
  ) async {
    final rows =
        await (_db.select(_db.goalMilestones)
              ..where((m) => m.goalId.equals(goalId))
              ..orderBy([(m) => OrderingTerm(expression: m.sortOrder)])
              ..limit(n))
            .get();
    for (final row in rows) {
      await goals.setMilestoneDone(row.id, true);
    }
  }

  // Focus -----------------------------------------------------------------

  Future<void> _focus() async {
    final goals = _deps.goals;
    for (var back = 0; back < 7; back++) {
      final day = _today.subtract(Duration(days: back));
      final sessions = [
        (9, 50, 'study', 'pomodoro'),
        if (back.isEven) (20, 25, 'ibadah', 'countdown'),
        if (back % 3 == 1) (15, 40, 'skill', 'stopwatch'),
      ];
      for (final s in sessions) {
        final start = DateTime(day.year, day.month, day.day, s.$1, 5);
        if (start.isAfter(DateTime.now())) continue;
        final minutes = s.$2 + (back * 5) % 15;
        await goals.saveSession(
          day: day,
          mode: s.$4,
          source: 'timer',
          startedAt: start,
          endedAt: start.add(Duration(minutes: minutes + 5)),
          plannedMinutes: s.$2,
          focusSeconds: minutes * 60,
          category: s.$3,
        );
      }
    }
  }
}
