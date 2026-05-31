import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/data/habit_insight_cache_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';

void main() {
  late AppDatabase database;
  late HabitInsightCacheRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = HabitInsightCacheRepository(
      database: database,
      idGenerator: IdGenerator(),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('upserts normalized cache rows by stable id', () async {
    final id = await repository.upsertInsight(
      id: 'insight_1',
      userId: 'user_1',
      insightType: 'item_usual_prayer_anchor',
      targetType: SmartItemType.amal,
      targetId: 'amal_1',
      targetTitleSnapshot: 'Read Surah Yasin',
      calculatedForDate: DateTime(2026, 5, 16, 12),
      window: '14d',
      relatedPrayer: 'fajr',
      routineSlot: SmartRoutineSlot.afterFajr,
      confidence: 0.75,
      countValue: 8,
    );
    await repository.upsertInsight(
      id: id,
      userId: 'user_1',
      insightType: 'item_usual_prayer_anchor',
      targetType: SmartItemType.amal,
      targetId: 'amal_1',
      targetTitleSnapshot: 'Read Surah Yasin',
      calculatedForDate: DateTime(2026, 5, 16, 18),
      window: '14d',
      relatedPrayer: 'fajr',
      routineSlot: SmartRoutineSlot.afterFajr,
      confidence: 0.9,
      countValue: 10,
    );

    final insights = await database.select(database.habitInsightCache).get();

    expect(insights, hasLength(1));
    expect(insights.single.calculatedForDate, DateTime(2026, 5, 16));
    expect(insights.single.confidence, 0.9);
    expect(insights.single.countValue, 10);
    expect(insights.single.syncStatus, SyncStatus.pendingCreate.value);
  });

  test(
    'queries optional cache rows by date, type, target, and validity',
    () async {
      await _upsertInsight(
        repository,
        id: 'valid_habit',
        insightType: 'habit_gap',
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        calculatedForDate: DateTime(2026, 5, 16),
        expiresAt: DateTime(2026, 5, 18),
        userId: 'user_1',
      );
      await _upsertInsight(
        repository,
        id: 'expired_habit',
        insightType: 'habit_gap',
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        calculatedForDate: DateTime(2026, 5, 16),
        expiresAt: DateTime(2026, 5, 15),
        userId: 'user_1',
      );
      await _upsertInsight(
        repository,
        id: 'other_user',
        insightType: 'habit_gap',
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        calculatedForDate: DateTime(2026, 5, 16),
        userId: 'user_2',
      );

      final byDate = await repository.getInsightsForDate(
        date: DateTime(2026, 5, 16, 20),
        userId: 'user_1',
      );
      final byType = await repository.getInsightsByType(
        insightType: 'habit_gap',
        userId: 'user_1',
      );
      final byTarget = await repository.getInsightsForTarget(
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        userId: 'user_1',
      );
      final valid = await repository.getValidInsights(
        validAt: DateTime(2026, 5, 16),
        userId: 'user_1',
      );
      final absent = await repository.getInsightsByType(
        insightType: 'weakest_prayer',
        userId: 'user_1',
      );

      expect(
        byDate.map((insight) => insight.id),
        unorderedEquals(['valid_habit', 'expired_habit']),
      );
      expect(byType, hasLength(2));
      expect(byTarget, hasLength(2));
      expect(valid.map((insight) => insight.id), ['valid_habit']);
      expect(absent, isEmpty);
    },
  );

  test('deletes expired cache rows and clears one calculated date', () async {
    await _upsertInsight(
      repository,
      id: 'expired',
      insightType: 'streak_risk',
      calculatedForDate: DateTime(2026, 5, 15),
      expiresAt: DateTime(2026, 5, 16),
      userId: 'user_1',
    );
    await _upsertInsight(
      repository,
      id: 'clear_by_date',
      insightType: 'streak',
      calculatedForDate: DateTime(2026, 5, 16),
      userId: 'user_1',
    );
    await _upsertInsight(
      repository,
      id: 'keep',
      insightType: 'streak',
      calculatedForDate: DateTime(2026, 5, 17),
      userId: 'user_1',
    );

    final expiredCount = await repository.deleteExpiredInsights(
      expiredAt: DateTime(2026, 5, 16),
      userId: 'user_1',
    );
    final clearedCount = await repository.clearInsightsForDate(
      date: DateTime(2026, 5, 16, 22),
      userId: 'user_1',
    );
    final remaining = await database.select(database.habitInsightCache).get();

    expect(expiredCount, 1);
    expect(clearedCount, 1);
    expect(remaining.map((insight) => insight.id), ['keep']);
  });

  test('rejects confidence outside the unit interval', () async {
    expect(
      () => repository.upsertInsight(
        insightType: 'completion_rate',
        calculatedForDate: DateTime(2026, 5, 16),
        window: '7d',
        confidence: 1.1,
      ),
      throwsArgumentError,
    );
  });
}

Future<void> _upsertInsight(
  HabitInsightCacheRepository repository, {
  required String id,
  required String insightType,
  SmartItemType? targetType,
  String? targetId,
  required DateTime calculatedForDate,
  DateTime? expiresAt,
  required String userId,
}) {
  return repository.upsertInsight(
    id: id,
    insightType: insightType,
    targetType: targetType,
    targetId: targetId,
    calculatedForDate: calculatedForDate,
    window: '7d',
    expiresAt: expiresAt,
    userId: userId,
  );
}
