import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';

/// Recent 30 days demo data seed.
///
/// Call [seedRecent30DaysDemoData] once from a debug button or
/// DevSettings screen to populate rich test data so you can browse
/// the Stats & Progress UI with realistic, varied records.
///
/// The seed is SAFE to call multiple times — it skips days that
/// already have prayer logs.

final recent30DaysDemoSeedProvider = Provider<Recent30DaysDemoSeed>((ref) {
  return Recent30DaysDemoSeed(ref.watch(appDatabaseProvider));
});

class Recent30DaysDemoSeed {
  Recent30DaysDemoSeed(this._db);

  final AppDatabase _db;

  // ── tracker item IDs created by this seed ──────────────────────────────
  static const _itemMiswak = 'demo_item_miswak';
  static const _itemFajrSunnah = 'demo_item_fajr_sunnah';
  static const _itemCharity = 'demo_item_charity';
  static const _itemSubhAllah = 'demo_item_subhanallah';
  static const _itemIstighfar = 'demo_item_istighfar';
  static const _itemDurood = 'demo_item_durood';
  static const _itemQuranReading = 'demo_item_quran_reading';
  static const _itemHadithReading = 'demo_item_hadith_reading';
  static const _itemAngerControl = 'demo_item_anger_control';
  static const _itemSocialMedia = 'demo_item_social_media';

  // ── category IDs from the default seed ────────────────────────────────
  static const _catMiswak = 'category_daily_amal_miswak';
  static const _catNafl = 'category_daily_amal_nafl_prayer';
  static const _catCharity = 'category_daily_amal_charity';
  static const _catTasbih = 'category_dhikr_tasbih';
  static const _catIstighfar = 'category_dhikr_istighfar';
  static const _catDurood = 'category_dhikr_durood';
  static const _catQuranCat = 'category_reading_quran';
  static const _catHadithCat = 'category_reading_hadith';
  static const _catAnger = 'category_gunah_anger_control';
  static const _catSocialMediaCat = 'category_gunah_social_media_control';

  // ── prayer definition IDs from the default seed ───────────────────────
  static const _prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

  // --------------------------------------------------------------------------
  // PUBLIC entry point
  // --------------------------------------------------------------------------

  Future<void> seedRecent30DaysDemoData() async {
    await _ensureTrackerItems();
    await _ensureKazaTrackers();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    for (var i = 0; i < 30; i++) {
      final date = today.subtract(Duration(days: 30 - i - 1));
      await _seedDay(date, i);
    }
  }

  // --------------------------------------------------------------------------
  // Tracker items
  // --------------------------------------------------------------------------

  Future<void> _ensureTrackerItems() async {
    final now = DateTime.now();
    final items = [
      TrackerItemsCompanion.insert(
        id: _itemMiswak,
        section: TrackerSection.dailyAmal.value,
        categoryId: _catMiswak,
        title: 'Morning Miswak',
        trackerType: TrackerType.boolean.value,
        iconKey: 'self_improvement',
        colorToken: 'amal',
        sortOrder: 1,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      TrackerItemsCompanion.insert(
        id: _itemFajrSunnah,
        section: TrackerSection.dailyAmal.value,
        categoryId: _catNafl,
        title: 'Fajr Nafl (2 rakat)',
        trackerType: TrackerType.boolean.value,
        iconKey: 'star',
        colorToken: 'prayer',
        sortOrder: 2,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      TrackerItemsCompanion.insert(
        id: _itemCharity,
        section: TrackerSection.dailyAmal.value,
        categoryId: _catCharity,
        title: 'Daily Sadaqah',
        trackerType: TrackerType.boolean.value,
        iconKey: 'volunteer_activism',
        colorToken: 'amal',
        sortOrder: 3,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      TrackerItemsCompanion.insert(
        id: _itemSubhAllah,
        section: TrackerSection.dhikr.value,
        categoryId: _catTasbih,
        title: 'SubhanAllah',
        trackerType: TrackerType.counter.value,
        targetValue: const Value(100),
        iconKey: 'repeat',
        colorToken: 'dhikr',
        sortOrder: 1,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      TrackerItemsCompanion.insert(
        id: _itemIstighfar,
        section: TrackerSection.dhikr.value,
        categoryId: _catIstighfar,
        title: 'Istighfar',
        trackerType: TrackerType.counter.value,
        targetValue: const Value(100),
        iconKey: 'favorite',
        colorToken: 'dhikr',
        sortOrder: 2,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      TrackerItemsCompanion.insert(
        id: _itemDurood,
        section: TrackerSection.dhikr.value,
        categoryId: _catDurood,
        title: 'Durood Ibrahim',
        trackerType: TrackerType.counter.value,
        targetValue: const Value(100),
        iconKey: 'auto_awesome',
        colorToken: 'dhikr',
        sortOrder: 3,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      TrackerItemsCompanion.insert(
        id: _itemQuranReading,
        section: TrackerSection.reading.value,
        categoryId: _catQuranCat,
        title: 'Daily Quran Reading',
        trackerType: TrackerType.readingProgress.value,
        targetValue: const Value(5),
        unit: const Value('pages'),
        iconKey: 'menu_book',
        colorToken: 'reading',
        sortOrder: 1,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      TrackerItemsCompanion.insert(
        id: _itemHadithReading,
        section: TrackerSection.reading.value,
        categoryId: _catHadithCat,
        title: 'Riyad as-Salihin',
        trackerType: TrackerType.readingProgress.value,
        targetValue: const Value(2),
        unit: const Value('pages'),
        iconKey: 'auto_stories',
        colorToken: 'reading',
        sortOrder: 2,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      TrackerItemsCompanion.insert(
        id: _itemAngerControl,
        section: TrackerSection.gunah.value,
        categoryId: _catAnger,
        title: 'Anger Control',
        trackerType: TrackerType.reflection.value,
        iconKey: 'lock',
        colorToken: 'reflection',
        sortOrder: 1,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
      TrackerItemsCompanion.insert(
        id: _itemSocialMedia,
        section: TrackerSection.gunah.value,
        categoryId: _catSocialMediaCat,
        title: 'Social Media Control',
        trackerType: TrackerType.reflection.value,
        iconKey: 'phone_locked',
        colorToken: 'reflection',
        sortOrder: 2,
        createdAt: Value(now),
        updatedAt: Value(now),
      ),
    ];

    for (final item in items) {
      await _db.into(_db.trackerItems).insertOnConflictUpdate(item);
    }
  }

  Future<void> _ensureKazaTrackers() async {
    final now = DateTime.now();
    for (final prayer in _prayers) {
      await _db
          .into(_db.kazaTrackers)
          .insertOnConflictUpdate(
            KazaTrackersCompanion.insert(
              id: 'kaza_tracker_$prayer',
              prayerName: prayer,
              pendingCount: const Value(12),
              completedCount: const Value(3),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    }
  }

  // --------------------------------------------------------------------------
  // Per-day seeding
  // --------------------------------------------------------------------------

  Future<void> _seedDay(DateTime date, int index) async {
    // Skip if already seeded (check prayer log existence)
    final existing =
        await (_db.select(_db.prayerLogs)..where(
              (t) =>
                  t.prayerDate.equalsValue(date) & t.prayerName.equals('fajr'),
            ))
            .get();
    if (existing.isNotEmpty) return;

    final day = date.day;
    final weekday = date.weekday; // 1=Mon … 7=Sun
    final isFriday = weekday == DateTime.friday;

    // ── Day profile ───────────────────────────────────────────────────────
    // We define a "quality" per day ranging 0–4:
    //   4 = perfect day  (all prayers + full amal)
    //   3 = great day    (4/5 prayers + most amal)
    //   2 = partial day  (3/5 prayers + some amal)
    //   1 = minimal day  (2/5 prayers + little amal)
    //   0 = missed day   (logged some but mostly missed)
    //
    // Pattern for April – realistic ups and downs:
    final qualities = <int>[
      4, // 1 perfect
      3, // 2
      4, // 3 perfect
      2, // 4 partial
      1, // 5 minimal
      4, // 6 perfect
      4, // 7 perfect (Fri)
      3, // 8
      2, // 9
      0, // 10 missed
      3, // 11
      4, // 12
      4, // 13
      3, // 14 Fri
      2, // 15
      1, // 16
      4, // 17
      4, // 18
      3, // 19
      2, // 20
      4, // 21 Fri
      4, // 22
      3, // 23
      1, // 24
      0, // 25 missed
      3, // 26
      4, // 27
      4, // 28 Fri
      3, // 29
      4, // 30
    ];
    final quality = qualities[index];

    await _seedPrayerLogs(date, quality, isFriday);
    await _seedAmalLogs(date, quality);
    await _seedDhikrLogs(date, quality);
    await _seedReadingLogs(date, quality);
    await _seedReflectionLogs(date, quality);
    if (quality >= 2 && (day % 5 == 0 || day % 11 == 0)) {
      await _seedKazaLog(date);
    }
  }

  // --------------------------------------------------------------------------
  // Prayer logs
  // --------------------------------------------------------------------------

  Future<void> _seedPrayerLogs(
    DateTime date,
    int quality,
    bool isFriday,
  ) async {
    // Which prayers are prayed vs missed – based on quality
    // quality 4: all 5 prayed
    // quality 3: 4 prayed (missed asr or isha)
    // quality 2: 3 prayed (missed asr + isha)
    // quality 1: 2 prayed (fajr + dhuhr)
    // quality 0: 1 prayed (only fajr/kaza)
    final prayedPrayers = switch (quality) {
      4 => {'fajr', 'dhuhr', 'asr', 'maghrib', 'isha'},
      3 => {'fajr', 'dhuhr', 'maghrib', 'isha'},
      2 => {'fajr', 'dhuhr', 'maghrib'},
      1 => {'fajr', 'dhuhr'},
      _ => {'fajr'}, // 0: only fajr as kaza
    };

    final now = DateTime.now();
    final prayers = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

    for (var i = 0; i < prayers.length; i++) {
      final prayer = prayers[i];
      final isFrid = isFriday && prayer == 'dhuhr';
      final prayed = prayedPrayers.contains(prayer);

      // For quality 0, fajr is kaza
      final fardStatus = switch (quality) {
        0 when prayer == 'fajr' => FardStatus.kaza.value,
        _ when prayed => FardStatus.prayed.value,
        _ => FardStatus.missed.value,
      };

      // Punctuality: only when prayed
      final punctuality = prayed
          ? (quality >= 3
                ? PunctualityStatus.onTime.value
                : PunctualityStatus.lateWithinTime.value)
          : PunctualityStatus.notApplicable.value;

      // Jamaat: prayed in congregation for perfect/great days
      final jamaat = prayed
          ? (quality >= 3
                ? JamaatStatus.congregation.value
                : JamaatStatus.alone.value)
          : JamaatStatus.notApplicable.value;

      // Sunnah before Fajr
      final sunnahBefore = switch (prayer) {
        'fajr' when prayed && quality >= 2 => SunnahStatus.prayed.value,
        'fajr' when prayed => SunnahStatus.missed.value,
        'dhuhr' when prayed && quality >= 3 => SunnahStatus.prayed.value,
        'dhuhr' when prayed => SunnahStatus.missed.value,
        _ => SunnahStatus.notApplicable.value,
      };

      // Sunnah after
      final sunnahAfter = switch (prayer) {
        'dhuhr' when prayed && quality >= 3 => SunnahStatus.prayed.value,
        'dhuhr' when prayed => SunnahStatus.missed.value,
        'maghrib' when prayed && quality >= 4 => SunnahStatus.prayed.value,
        'maghrib' when prayed => SunnahStatus.missed.value,
        'isha' when prayed && quality >= 3 => SunnahStatus.prayed.value,
        'isha' when prayed => SunnahStatus.missed.value,
        _ => SunnahStatus.notApplicable.value,
      };

      // Witr (only for isha)
      final witrStatus = switch (prayer) {
        'isha' when prayed && quality >= 2 => WitrStatus.prayed.value,
        'isha' when prayed => WitrStatus.missed.value,
        _ => WitrStatus.notApplicable.value,
      };

      // Jumuah status for Friday Dhuhr
      final jumuahStatus = isFrid
          ? (quality >= 2
                ? JumuahStatus.prayedJumuah.value
                : JumuahStatus.missed.value)
          : JumuahStatus.notMarked.value;

      final logTs = DateTime(
        date.year,
        date.month,
        date.day,
        _prayerHour(prayer),
        30,
      );

      await _db
          .into(_db.prayerLogs)
          .insertOnConflictUpdate(
            PrayerLogsCompanion.insert(
              id: 'log_prayer_${_dateTag(date)}_$prayer',
              prayerDate: date,
              prayerName: prayer,
              fardRakat: _fardRakat(prayer),
              fardStatus: Value(fardStatus),
              punctualityStatus: Value(punctuality),
              jamaatStatus: Value(jamaat),
              sunnahBeforeRakat: Value(_sunnahBeforeRakat(prayer)),
              sunnahBeforeStatus: Value(sunnahBefore),
              sunnahAfterRakat: Value(_sunnahAfterRakat(prayer)),
              sunnahAfterStatus: Value(sunnahAfter),
              witrRakat: Value(prayer == 'isha' ? 3 : 0),
              witrStatus: Value(witrStatus),
              isJumuah: Value(isFrid),
              jumuahStatus: Value(jumuahStatus),
              loggedAt: Value(logTs),
              completedAt: Value(prayed ? logTs : null),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    }
  }

  // --------------------------------------------------------------------------
  // Daily Amal logs
  // --------------------------------------------------------------------------

  Future<void> _seedAmalLogs(DateTime date, int quality) async {
    final now = DateTime.now();
    final logTs = DateTime(date.year, date.month, date.day, 7, 30);

    // Miswak: done on quality >= 2
    final miswakDone = quality >= 2;
    await _db
        .into(_db.dailyAmalLogs)
        .insertOnConflictUpdate(
          DailyAmalLogsCompanion.insert(
            id: 'log_amal_${_dateTag(date)}_miswak',
            trackerItemId: _itemMiswak,
            logDate: date,
            isCompleted: Value(miswakDone),
            completedValue: Value(miswakDone ? 1.0 : 0.0),
            targetValueSnapshot: const Value(1.0),
            trackerTypeSnapshot: const Value('boolean'),
            itemTitleSnapshot: const Value('Morning Miswak'),
            iconKeySnapshot: const Value('self_improvement'),
            colorTokenSnapshot: const Value('amal'),
            loggedAt: Value(logTs),
            completedAt: Value(miswakDone ? logTs : null),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    // Fajr nafl: done on quality >= 3
    final fajrNaflDone = quality >= 3;
    await _db
        .into(_db.dailyAmalLogs)
        .insertOnConflictUpdate(
          DailyAmalLogsCompanion.insert(
            id: 'log_amal_${_dateTag(date)}_fajr_nafl',
            trackerItemId: _itemFajrSunnah,
            logDate: date,
            isCompleted: Value(fajrNaflDone),
            completedValue: Value(fajrNaflDone ? 1.0 : 0.0),
            targetValueSnapshot: const Value(1.0),
            trackerTypeSnapshot: const Value('boolean'),
            itemTitleSnapshot: const Value('Fajr Nafl (2 rakat)'),
            iconKeySnapshot: const Value('star'),
            colorTokenSnapshot: const Value('prayer'),
            loggedAt: Value(logTs),
            completedAt: Value(fajrNaflDone ? logTs : null),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    // Charity: done on quality >= 3 or randomly on alternating days
    final charityDone = quality >= 3 || (quality == 2 && date.day.isEven);
    await _db
        .into(_db.dailyAmalLogs)
        .insertOnConflictUpdate(
          DailyAmalLogsCompanion.insert(
            id: 'log_amal_${_dateTag(date)}_charity',
            trackerItemId: _itemCharity,
            logDate: date,
            isCompleted: Value(charityDone),
            completedValue: Value(charityDone ? 1.0 : 0.0),
            targetValueSnapshot: const Value(1.0),
            trackerTypeSnapshot: const Value('boolean'),
            itemTitleSnapshot: const Value('Daily Sadaqah'),
            iconKeySnapshot: const Value('volunteer_activism'),
            colorTokenSnapshot: const Value('amal'),
            loggedAt: Value(logTs),
            completedAt: Value(charityDone ? logTs : null),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  // --------------------------------------------------------------------------
  // Dhikr logs
  // --------------------------------------------------------------------------

  Future<void> _seedDhikrLogs(DateTime date, int quality) async {
    final now = DateTime.now();
    final logTs = DateTime(date.year, date.month, date.day, 8, 0);

    // SubhanAllah: full target=100 on quality>=3, partial on quality>=1, none on 0
    final subhCount = switch (quality) {
      4 => 100,
      3 => 100,
      2 => 67,
      1 => 33,
      _ => 0,
    };
    if (subhCount > 0) {
      final subhCompleted = subhCount >= 100;
      await _db
          .into(_db.dhikrLogs)
          .insertOnConflictUpdate(
            DhikrLogsCompanion.insert(
              id: 'log_dhikr_${_dateTag(date)}_subhanallah',
              trackerItemId: _itemSubhAllah,
              logDate: date,
              targetCount: const Value(100),
              completedCount: Value(subhCount),
              sessionCount: const Value(1),
              itemTitleSnapshot: const Value('SubhanAllah'),
              iconKeySnapshot: const Value('repeat'),
              colorTokenSnapshot: const Value('dhikr'),
              trackerTypeSnapshot: const Value('counter'),
              loggedAt: Value(logTs),
              completedAt: Value(subhCompleted ? logTs : null),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    }

    // Istighfar: full on quality>=4, partial on 2-3, none on <=1
    final istighfarCount = switch (quality) {
      4 => 100,
      3 => 75,
      2 => 50,
      _ => 0,
    };
    if (istighfarCount > 0) {
      final ighCompleted = istighfarCount >= 100;
      await _db
          .into(_db.dhikrLogs)
          .insertOnConflictUpdate(
            DhikrLogsCompanion.insert(
              id: 'log_dhikr_${_dateTag(date)}_istighfar',
              trackerItemId: _itemIstighfar,
              logDate: date,
              targetCount: const Value(100),
              completedCount: Value(istighfarCount),
              sessionCount: const Value(1),
              itemTitleSnapshot: const Value('Istighfar'),
              iconKeySnapshot: const Value('favorite'),
              colorTokenSnapshot: const Value('dhikr'),
              trackerTypeSnapshot: const Value('counter'),
              loggedAt: Value(logTs),
              completedAt: Value(ighCompleted ? logTs : null),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    }

    // Durood: only on quality 4 (perfect days)
    if (quality == 4) {
      await _db
          .into(_db.dhikrLogs)
          .insertOnConflictUpdate(
            DhikrLogsCompanion.insert(
              id: 'log_dhikr_${_dateTag(date)}_durood',
              trackerItemId: _itemDurood,
              logDate: date,
              targetCount: const Value(100),
              completedCount: const Value(100),
              sessionCount: const Value(1),
              itemTitleSnapshot: const Value('Durood Ibrahim'),
              iconKeySnapshot: const Value('auto_awesome'),
              colorTokenSnapshot: const Value('dhikr'),
              trackerTypeSnapshot: const Value('counter'),
              loggedAt: Value(logTs),
              completedAt: Value(logTs),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    }
  }

  // --------------------------------------------------------------------------
  // Reading logs
  // --------------------------------------------------------------------------

  Future<void> _seedReadingLogs(DateTime date, int quality) async {
    final now = DateTime.now();
    final logTs = DateTime(date.year, date.month, date.day, 21, 30);

    // Quran reading: 5 pages target
    final quranPages = switch (quality) {
      4 => 5.0,
      3 => 5.0,
      2 => 3.0,
      1 => 1.0,
      _ => 0.0,
    };
    if (quranPages > 0) {
      final quranDone = quranPages >= 5;
      await _db
          .into(_db.readingLogs)
          .insertOnConflictUpdate(
            ReadingLogsCompanion.insert(
              id: 'log_reading_${_dateTag(date)}_quran',
              trackerItemId: _itemQuranReading,
              logDate: date,
              readingType: Value(ReadingType.quran.value),
              targetValue: const Value(5.0),
              completedValue: Value(quranPages),
              unit: Value(ReadingUnit.pages.value),
              targetValueSnapshot: const Value(5.0),
              unitSnapshot: Value(ReadingUnit.pages.value),
              trackerTypeSnapshot: const Value('reading_progress'),
              itemTitleSnapshot: const Value('Daily Quran Reading'),
              iconKeySnapshot: const Value('menu_book'),
              colorTokenSnapshot: const Value('reading'),
              loggedAt: Value(logTs),
              completedAt: Value(quranDone ? logTs : null),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    }

    // Hadith reading: 2 pages target, logged on quality>=2 on alternating days
    if (quality >= 2 && (date.day % 2 == 0 || quality >= 3)) {
      final hadithPages = quality >= 3 ? 2.0 : 1.0;
      final hadithDone = hadithPages >= 2;
      await _db
          .into(_db.readingLogs)
          .insertOnConflictUpdate(
            ReadingLogsCompanion.insert(
              id: 'log_reading_${_dateTag(date)}_hadith',
              trackerItemId: _itemHadithReading,
              logDate: date,
              readingType: Value(ReadingType.hadith.value),
              targetValue: const Value(2.0),
              completedValue: Value(hadithPages),
              unit: Value(ReadingUnit.pages.value),
              targetValueSnapshot: const Value(2.0),
              unitSnapshot: Value(ReadingUnit.pages.value),
              trackerTypeSnapshot: const Value('reading_progress'),
              itemTitleSnapshot: const Value('Riyad as-Salihin'),
              iconKeySnapshot: const Value('auto_stories'),
              colorTokenSnapshot: const Value('reading'),
              loggedAt: Value(logTs),
              completedAt: Value(hadithDone ? logTs : null),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    }
  }

  // --------------------------------------------------------------------------
  // Reflection / Gunah logs
  // --------------------------------------------------------------------------

  Future<void> _seedReflectionLogs(DateTime date, int quality) async {
    final now = DateTime.now();
    final logTs = DateTime(date.year, date.month, date.day, 22, 0);

    // Anger control
    final angerStatus = switch (quality) {
      4 => GunahStatus.cleanDay.value,
      3 => GunahStatus.resisted.value,
      2 => GunahStatus.resisted.value,
      1 => GunahStatus.struggled.value,
      _ => GunahStatus.repented.value,
    };
    await _db
        .into(_db.gunahLogs)
        .insertOnConflictUpdate(
          GunahLogsCompanion.insert(
            id: 'log_gunah_${_dateTag(date)}_anger',
            trackerItemId: _itemAngerControl,
            logDate: date,
            status: Value(angerStatus),
            resistanceCount: Value(
              quality >= 3
                  ? 2
                  : quality >= 1
                  ? 1
                  : null,
            ),
            isPrivate: const Value(true),
            itemTitleSnapshot: const Value('Anger Control'),
            iconKeySnapshot: const Value('lock'),
            colorTokenSnapshot: const Value('reflection'),
            trackerTypeSnapshot: const Value('reflection'),
            loggedAt: Value(logTs),
            completedAt: Value(
              angerStatus == GunahStatus.cleanDay.value ? logTs : null,
            ),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

    // Social media control – logged on quality <= 3 days
    if (quality <= 3) {
      final smStatus = switch (quality) {
        3 => GunahStatus.resisted.value,
        2 => GunahStatus.struggled.value,
        1 => GunahStatus.struggled.value,
        _ => GunahStatus.needsReflection.value,
      };
      await _db
          .into(_db.gunahLogs)
          .insertOnConflictUpdate(
            GunahLogsCompanion.insert(
              id: 'log_gunah_${_dateTag(date)}_social',
              trackerItemId: _itemSocialMedia,
              logDate: date,
              status: Value(smStatus),
              isPrivate: const Value(true),
              itemTitleSnapshot: const Value('Social Media Control'),
              iconKeySnapshot: const Value('phone_locked'),
              colorTokenSnapshot: const Value('reflection'),
              trackerTypeSnapshot: const Value('reflection'),
              loggedAt: Value(logTs),
              completedAt: const Value(null),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    }
  }

  // --------------------------------------------------------------------------
  // Kaza logs
  // --------------------------------------------------------------------------

  Future<void> _seedKazaLog(DateTime date) async {
    final now = DateTime.now();
    final logTs = DateTime(date.year, date.month, date.day, 12, 0);
    // Alternate between fajr and dhuhr kaza
    final prayer = date.day.isEven ? 'fajr' : 'dhuhr';

    await _db
        .into(_db.kazaLogs)
        .insertOnConflictUpdate(
          KazaLogsCompanion.insert(
            id: 'log_kaza_${_dateTag(date)}_$prayer',
            prayerName: prayer,
            logDate: date,
            count: const Value(1),
            loggedAt: Value(logTs),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  // --------------------------------------------------------------------------
  // Helpers
  // --------------------------------------------------------------------------

  String _dateTag(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  int _prayerHour(String prayer) => switch (prayer) {
    'fajr' => 5,
    'dhuhr' => 13,
    'asr' => 16,
    'maghrib' => 19,
    'isha' => 21,
    _ => 12,
  };

  int _fardRakat(String prayer) => switch (prayer) {
    'fajr' => 2,
    'dhuhr' => 4,
    'asr' => 4,
    'maghrib' => 3,
    'isha' => 4,
    _ => 4,
  };

  int _sunnahBeforeRakat(String prayer) => switch (prayer) {
    'fajr' => 2,
    'dhuhr' => 4,
    _ => 0,
  };

  int _sunnahAfterRakat(String prayer) => switch (prayer) {
    'dhuhr' => 2,
    'maghrib' => 2,
    'isha' => 2,
    _ => 0,
  };
}
