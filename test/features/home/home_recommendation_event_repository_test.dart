import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/id_generator.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/data/home_recommendation_event_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/smart/data/smart_event_types.dart';

void main() {
  late AppDatabase database;
  late HomeRecommendationEventRepository repository;

  setUp(() {
    database = AppDatabase.forTesting(NativeDatabase.memory());
    repository = HomeRecommendationEventRepository(
      database: database,
      idGenerator: IdGenerator(),
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('records shown recommendation and lifecycle timestamps', () async {
    final shownAt = DateTime(2026, 5, 16, 6);
    final tappedAt = shownAt.add(const Duration(minutes: 2));
    final completedAt = tappedAt.add(const Duration(minutes: 8));

    final id = await repository.recordShown(
      id: 'recommendation_1',
      userId: 'user_1',
      shownAt: shownAt,
      recommendationType: SmartRecommendationType.personalHabit,
      targetType: SmartItemType.amal,
      targetId: 'amal_1',
      targetTitleSnapshot: 'Read Surah Yasin',
      reasonCode: SmartReasonCode.afterFajrHabit,
      score: 0.92,
      priorityRank: 1,
      destination: 'amal',
      sourceVersion: 'home_smart_v1',
    );
    final didTap = await repository.markTapped(id, tappedAt: tappedAt);
    final didComplete = await repository.markCompletedAfter(id, completedAt);

    final recommendation = await database
        .select(database.homeRecommendationEvents)
        .getSingle();

    expect(id, 'recommendation_1');
    expect(didTap, isTrue);
    expect(didComplete, isTrue);
    expect(recommendation.shownDate, DateTime(2026, 5, 16));
    expect(recommendation.tappedAt, tappedAt);
    expect(recommendation.completedAfterAt, completedAt);
    expect(recommendation.completedWithinMinutes, 8);
    expect(recommendation.syncStatus, SyncStatus.pendingCreate.value);
  });

  test('queries recommendation history and calculates stats by type', () async {
    await _insertRecommendation(
      repository,
      id: 'habit_completed',
      shownAt: DateTime(2026, 5, 14, 6),
      recommendationType: SmartRecommendationType.personalHabit,
      targetType: SmartItemType.amal,
      targetId: 'amal_1',
      userId: 'user_1',
    );
    await repository.markTapped(
      'habit_completed',
      tappedAt: DateTime(2026, 5, 14, 6, 2),
    );
    await repository.markCompletedAfter(
      'habit_completed',
      DateTime(2026, 5, 14, 6, 12),
    );
    await _insertRecommendation(
      repository,
      id: 'habit_ignored',
      shownAt: DateTime(2026, 5, 15, 6),
      recommendationType: SmartRecommendationType.personalHabit,
      targetType: SmartItemType.amal,
      targetId: 'amal_1',
      userId: 'user_1',
    );
    await _insertRecommendation(
      repository,
      id: 'weak_prayer_dismissed',
      shownAt: DateTime(2026, 5, 16, 12),
      recommendationType: SmartRecommendationType.weakPrayer,
      targetType: SmartItemType.prayer,
      targetId: 'dhuhr',
      userId: 'user_1',
    );
    await repository.markDismissed(
      'weak_prayer_dismissed',
      dismissedAt: DateTime(2026, 5, 16, 12, 1),
    );
    await _insertRecommendation(
      repository,
      id: 'other_user',
      shownAt: DateTime(2026, 5, 16, 7),
      recommendationType: SmartRecommendationType.personalHabit,
      targetType: SmartItemType.amal,
      targetId: 'amal_1',
      userId: 'user_2',
    );

    final range = await repository.getRecommendationsByDateRange(
      startDate: DateTime(2026, 5, 15),
      endDate: DateTime(2026, 5, 16),
      userId: 'user_1',
    );
    final recentTarget = await repository.getRecentForTarget(
      targetType: SmartItemType.amal,
      targetId: 'amal_1',
      userId: 'user_1',
    );
    final ignored = await repository.getIgnoredRecommendationsByType(
      recommendationType: SmartRecommendationType.personalHabit,
      userId: 'user_1',
    );
    final stats = await repository.getStatsByType(userId: 'user_1');

    expect(range.map((event) => event.id), [
      'weak_prayer_dismissed',
      'habit_ignored',
    ]);
    expect(recentTarget.map((event) => event.id), [
      'habit_ignored',
      'habit_completed',
    ]);
    expect(ignored.map((event) => event.id), ['habit_ignored']);

    final habitStats = stats.singleWhere(
      (stat) =>
          stat.recommendationType ==
          SmartRecommendationType.personalHabit.value,
    );
    final prayerStats = stats.singleWhere(
      (stat) =>
          stat.recommendationType == SmartRecommendationType.weakPrayer.value,
    );
    expect(habitStats.shownCount, 2);
    expect(habitStats.tappedCount, 1);
    expect(habitStats.completedAfterCount, 1);
    expect(habitStats.ignoredCount, 1);
    expect(habitStats.tapRate, 0.5);
    expect(habitStats.completionRate, 0.5);
    expect(prayerStats.dismissedCount, 1);
  });

  test('lifecycle updates return false for missing recommendations', () async {
    expect(await repository.markTapped('missing'), isFalse);
    expect(await repository.markDismissed('missing'), isFalse);
    expect(
      await repository.markCompletedAfter('missing', DateTime(2026, 5, 16)),
      isFalse,
    );
  });

  group('recordShownOnce duplicate protection', () {
    test('returns same id if logged within duplicate window', () async {
      final shownAt = DateTime(2026, 5, 16, 6);
      final id1 = await repository.recordShownOnce(
        id: 'dup_test_1',
        recommendationType: SmartRecommendationType.personalHabit,
        reasonCode: SmartReasonCode.afterFajrHabit,
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        shownAt: shownAt,
      );

      final id2 = await repository.recordShownOnce(
        id: 'dup_test_2',
        recommendationType: SmartRecommendationType.personalHabit,
        reasonCode: SmartReasonCode.afterFajrHabit,
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        shownAt: shownAt.add(const Duration(minutes: 30)),
      );

      expect(id1, 'dup_test_1');
      expect(
        id2,
        'dup_test_1',
        reason: 'Should return existing id within window',
      );
    });

    test('targetTitleSnapshot does not affect duplicate fingerprint', () async {
      final shownAt = DateTime(2026, 5, 16, 6);
      final id1 = await repository.recordShownOnce(
        id: 'dup_test_1',
        recommendationType: SmartRecommendationType.personalHabit,
        reasonCode: SmartReasonCode.afterFajrHabit,
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        targetTitleSnapshot: 'Old Title',
        shownAt: shownAt,
      );

      final id2 = await repository.recordShownOnce(
        id: 'dup_test_2',
        recommendationType: SmartRecommendationType.personalHabit,
        reasonCode: SmartReasonCode.afterFajrHabit,
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        targetTitleSnapshot: 'New Translated Title',
        shownAt: shownAt.add(const Duration(minutes: 5)),
      );

      expect(id1, 'dup_test_1');
      expect(
        id2,
        'dup_test_1',
        reason:
            'Should return existing id despite different targetTitleSnapshot',
      );

      final recommendation = await database
          .select(database.homeRecommendationEvents)
          .getSingle();

      expect(
        recommendation.targetTitleSnapshot,
        'Old Title',
        reason: 'Should keep the first recorded snapshot',
      );
    });

    test('creates new event if outside duplicate window', () async {
      final shownAt = DateTime(2026, 5, 16, 6);
      final id1 = await repository.recordShownOnce(
        id: 'dup_test_1',
        recommendationType: SmartRecommendationType.personalHabit,
        reasonCode: SmartReasonCode.afterFajrHabit,
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        shownAt: shownAt,
      );

      final id2 = await repository.recordShownOnce(
        id: 'dup_test_2',
        recommendationType: SmartRecommendationType.personalHabit,
        reasonCode: SmartReasonCode.afterFajrHabit,
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        shownAt: shownAt.add(const Duration(days: 1)),
      );

      expect(id1, 'dup_test_1');
      expect(
        id2,
        'dup_test_2',
        reason: 'Should create new event outside window',
      );
    });

    test('creates new event if target differs', () async {
      final shownAt = DateTime(2026, 5, 16, 6);
      final id1 = await repository.recordShownOnce(
        id: 'dup_test_1',
        recommendationType: SmartRecommendationType.personalHabit,
        reasonCode: SmartReasonCode.afterFajrHabit,
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        shownAt: shownAt,
      );

      final id2 = await repository.recordShownOnce(
        id: 'dup_test_2',
        recommendationType: SmartRecommendationType.personalHabit,
        reasonCode: SmartReasonCode.afterFajrHabit,
        targetType: SmartItemType.amal,
        targetId: 'amal_2',
        shownAt: shownAt,
      );

      expect(id1, 'dup_test_1');
      expect(
        id2,
        'dup_test_2',
        reason: 'Should create new event for different target',
      );
    });

    test('creates new event if reason differs', () async {
      final shownAt = DateTime(2026, 5, 16, 6);
      final id1 = await repository.recordShownOnce(
        id: 'dup_test_1',
        recommendationType: SmartRecommendationType.personalHabit,
        reasonCode: SmartReasonCode.afterFajrHabit,
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        shownAt: shownAt,
      );

      final id2 = await repository.recordShownOnce(
        id: 'dup_test_2',
        recommendationType: SmartRecommendationType.personalHabit,
        reasonCode: SmartReasonCode.friday,
        targetType: SmartItemType.amal,
        targetId: 'amal_1',
        shownAt: shownAt,
      );

      expect(id1, 'dup_test_1');
      expect(
        id2,
        'dup_test_2',
        reason: 'Should create new event for different reason',
      );
    });
  });
}

Future<void> _insertRecommendation(
  HomeRecommendationEventRepository repository, {
  required String id,
  required DateTime shownAt,
  required SmartRecommendationType recommendationType,
  required SmartItemType targetType,
  required String targetId,
  required String userId,
}) {
  return repository.recordShown(
    id: id,
    shownAt: shownAt,
    recommendationType: recommendationType,
    targetType: targetType,
    targetId: targetId,
    reasonCode: SmartReasonCode.incompleteToday,
    userId: userId,
  );
}
