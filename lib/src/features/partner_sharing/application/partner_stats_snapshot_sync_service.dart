import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../stats/data/stats_models.dart';
import '../../stats/data/stats_repository_provider.dart';
import '../../stats/presentation/stats_screen.dart';
import '../data/partner_sharing_models.dart';
import '../data/partner_sharing_repository.dart';

typedef PartnerStatsSyncPreparation = Future<void> Function();
typedef PartnerStatusLoader = Future<PartnerConnectionStatus> Function();
typedef PartnerStatsReportLoader =
    Future<PeriodStatsReport> Function(StatsPeriod period, DateTime anchor);
typedef PartnerStatsSnapshotPublisher =
    Future<void> Function({
      required StatsPeriod period,
      required DateTime summaryDate,
      required Map<String, dynamic> payload,
    });

final partnerStatsSnapshotSyncServiceProvider =
    Provider<PartnerStatsSnapshotSyncService>((ref) {
      final periodRepository = ref.watch(periodStatsRepositoryProvider);
      final sharingRepository = ref.watch(partnerSharingRepositoryProvider);

      return PartnerStatsSnapshotSyncService(
        prepare: () => ref.read(statsSnapshotBackfillProvider.future),
        loadPartnerStatus: sharingRepository.getPartnerStatus,
        loadReport: (period, anchor) {
          return switch (period) {
            StatsPeriod.today => periodRepository.loadDaily(anchor),
            StatsPeriod.week => periodRepository.loadWeekly(anchor),
            StatsPeriod.month => periodRepository.loadMonthly(anchor),
          };
        },
        publishSnapshot: sharingRepository.publishMyStatsSnapshot,
      );
    });

final partnerStatsSnapshotSyncBindingsProvider = Provider<void>((ref) {
  final database = ref.watch(appDatabaseProvider);
  final service = ref.watch(partnerStatsSnapshotSyncServiceProvider);
  final readiness = ref.read(statsSnapshotBackfillProvider.future);

  Timer? debounceTimer;
  StreamSubscription<dynamic>? updateSubscription;
  var disposed = false;

  Future<void> publishSafely() async {
    try {
      await service.publishRecentSnapshots();
    } catch (_) {
      // Friend sharing must never block local tracking or app startup.
    }
  }

  void schedulePublish() {
    if (disposed) return;
    debounceTimer?.cancel();
    debounceTimer = Timer(const Duration(milliseconds: 900), () {
      unawaited(publishSafely());
    });
  }

  final updates = TableUpdateQuery.onAllTables([
    database.prayerLogs,
    database.dailyAmalLogs,
    database.dhikrLogs,
    database.readingLogs,
    database.gunahLogs,
    database.kazaLogs,
    database.kazaTrackers,
    database.trackerItems,
    database.trackerCategories,
    database.prayerDefinitions,
  ]);

  unawaited(() async {
    try {
      await readiness;
      if (disposed) return;

      updateSubscription = database.tableUpdates(updates).listen((_) {
        schedulePublish();
      });

      await publishSafely();
    } catch (_) {
      // The app remains fully usable if startup preparation fails.
    }
  }());

  ref.onDispose(() {
    disposed = true;
    debounceTimer?.cancel();
    unawaited(updateSubscription?.cancel());
  });
});

class PartnerStatsSnapshotSyncService {
  PartnerStatsSnapshotSyncService({
    PartnerStatsSyncPreparation? prepare,
    required PartnerStatusLoader loadPartnerStatus,
    required PartnerStatsReportLoader loadReport,
    required PartnerStatsSnapshotPublisher publishSnapshot,
    DateTime Function()? now,
  }) : _prepare = prepare ?? _noPreparation,
       _loadPartnerStatus = loadPartnerStatus,
       _loadReport = loadReport,
       _publishSnapshot = publishSnapshot,
       _now = now ?? DateTime.now;

  static const int editableHistoryDays = 7;

  final PartnerStatsSyncPreparation _prepare;
  final PartnerStatusLoader _loadPartnerStatus;
  final PartnerStatsReportLoader _loadReport;
  final PartnerStatsSnapshotPublisher _publishSnapshot;
  final DateTime Function() _now;

  final Map<String, String> _publishedFingerprints = <String, String>{};

  Future<void>? _inFlight;
  bool _rerunRequested = false;

  Future<void> publishRecentSnapshots() {
    final current = _inFlight;
    if (current != null) {
      _rerunRequested = true;
      return current;
    }

    final task = _publishUntilSettled();
    _inFlight = task.whenComplete(() {
      _inFlight = null;
    });
    return _inFlight!;
  }

  Future<void> _publishUntilSettled() async {
    do {
      _rerunRequested = false;
      await _publishBatch();
    } while (_rerunRequested);
  }

  Future<void> _publishBatch() async {
    await _prepare();
    final status = await _loadPartnerStatus();
    if (status.acceptedFriends.isEmpty) return;

    final today = AppDateUtils.dateOnly(_now());
    final dailyDates = <DateTime>[
      for (var offset = editableHistoryDays - 1; offset >= 0; offset--)
        today.subtract(Duration(days: offset)),
    ];

    final drafts = <_PartnerSnapshotDraft>[];

    for (final date in dailyDates) {
      drafts.add(await _buildDraft(StatsPeriod.today, date));
    }

    // Weekly stats are a rolling 7-day window anchored at today. Building one
    // weekly draft per editable day creates seven overlapping snapshots with
    // different start dates, even though only the current rolling week is
    // meaningful to a partner.
    drafts.add(await _buildDraft(StatsPeriod.week, today));

    final monthAnchors = <DateTime>{
      for (final date in dailyDates) DateTime(date.year, date.month),
    }.toList()..sort();

    for (final monthAnchor in monthAnchors) {
      drafts.add(await _buildDraft(StatsPeriod.month, monthAnchor));
    }

    for (final draft in drafts) {
      final previousFingerprint = _publishedFingerprints[draft.key];
      if (previousFingerprint == draft.fingerprint) continue;

      await _publishSnapshot(
        period: draft.period,
        summaryDate: draft.summaryDate,
        payload: draft.payload,
      );
      _publishedFingerprints[draft.key] = draft.fingerprint;
    }
  }

  Future<_PartnerSnapshotDraft> _buildDraft(
    StatsPeriod period,
    DateTime anchor,
  ) async {
    final report = await _loadReport(period, anchor);
    final mode = switch (period) {
      StatsPeriod.today => StatsViewMode.today,
      StatsPeriod.week => StatsViewMode.week,
      StatsPeriod.month => StatsViewMode.month,
    };
    final viewModel = StatsViewModel.local(period: mode, report: report);
    final summaryDate = AppDateUtils.dateOnly(report.startDate);

    return _PartnerSnapshotDraft(
      period: period,
      summaryDate: summaryDate,
      payload: viewModel.toSafeSnapshotPayload(),
      fingerprint: viewModel.publishFingerprint,
    );
  }
}

class _PartnerSnapshotDraft {
  const _PartnerSnapshotDraft({
    required this.period,
    required this.summaryDate,
    required this.payload,
    required this.fingerprint,
  });

  final StatsPeriod period;
  final DateTime summaryDate;
  final Map<String, dynamic> payload;
  final String fingerprint;

  String get key =>
      '${period.rpcValue}|${formatPartnerSummaryDate(summaryDate)}';
}

Future<void> _noPreparation() async {}
