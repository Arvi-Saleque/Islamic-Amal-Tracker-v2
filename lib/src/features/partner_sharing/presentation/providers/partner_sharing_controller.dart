import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/app_date_utils.dart';
import '../../../stats/data/period_stats_repository.dart';
import '../../../stats/data/stats_models.dart';
import '../../../stats/data/stats_repository_provider.dart';
import '../../../stats/presentation/stats_screen.dart';
import '../../application/partner_stats_snapshot_sync_service.dart';
import '../../data/partner_access_models.dart';
import '../../data/partner_sharing_models.dart';
import '../../data/partner_sharing_repository.dart';
import 'partner_access_providers.dart';

final partnerSharingControllerProvider =
    NotifierProvider<PartnerSharingController, PartnerSharingState>(
      PartnerSharingController.new,
    );

final class PartnerSharingState {
  const PartnerSharingState({
    this.isLoading = false,
    this.errorMessage,
    this.searchResult,
    this.partnerStatus,
    this.selectedPartnerStatsSnapshot,
    this.isPublishingSnapshot = false,
  });

  final bool isLoading;
  final String? errorMessage;
  final PartnerUserSearchResult? searchResult;
  final PartnerConnectionStatus? partnerStatus;
  final PartnerStatsSnapshot? selectedPartnerStatsSnapshot;
  final bool isPublishingSnapshot;

  PartnerSharingState copyWith({
    bool? isLoading,
    Object? errorMessage = _notProvided,
    Object? searchResult = _notProvided,
    Object? partnerStatus = _notProvided,
    Object? selectedPartnerStatsSnapshot = _notProvided,
    bool? isPublishingSnapshot,
  }) {
    return PartnerSharingState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: identical(errorMessage, _notProvided)
          ? this.errorMessage
          : errorMessage as String?,
      searchResult: identical(searchResult, _notProvided)
          ? this.searchResult
          : searchResult as PartnerUserSearchResult?,
      partnerStatus: identical(partnerStatus, _notProvided)
          ? this.partnerStatus
          : partnerStatus as PartnerConnectionStatus?,
      selectedPartnerStatsSnapshot:
          identical(selectedPartnerStatsSnapshot, _notProvided)
          ? this.selectedPartnerStatsSnapshot
          : selectedPartnerStatsSnapshot as PartnerStatsSnapshot?,
      isPublishingSnapshot: isPublishingSnapshot ?? this.isPublishingSnapshot,
    );
  }
}

class PartnerSharingController extends Notifier<PartnerSharingState> {
  late final PartnerSharingRepository _repository;
  late final PeriodStatsRepository _periodStatsRepository;

  @override
  PartnerSharingState build() {
    _repository = ref.watch(partnerSharingRepositoryProvider);
    _periodStatsRepository = ref.watch(periodStatsRepositoryProvider);
    return const PartnerSharingState();
  }

  Future<void> loadStatus() async {
    await _run(() async {
      final partnerStatus = await _repository.getPartnerStatus();
      state = state.copyWith(partnerStatus: partnerStatus);
    });
    ref.invalidate(partnerAccessOverviewProvider);
  }

  Future<void> searchByEmail(String email) async {
    final trimmed = email.trim();
    state = state.copyWith(searchResult: null);
    if (trimmed.isEmpty || !trimmed.contains('@')) {
      state = state.copyWith(
        errorMessage: 'Please enter a valid email address.',
      );
      return;
    }
    await _run(() async {
      final result = await _repository.searchUserByEmail(trimmed);
      state = state.copyWith(searchResult: result);
    });
  }

  Future<void> sendRequest(String email) async {
    await _run(() async {
      await _repository.sendRequest(email);
      final partnerStatus = await _repository.getPartnerStatus();
      state = state.copyWith(partnerStatus: partnerStatus, searchResult: null);
      unawaited(_publishRecentSnapshotsSilently());
    });
  }

  Future<void> acceptRequest(String connectionId) async {
    await _run(() async {
      await _repository.respondRequest(connectionId, accept: true);
      final partnerStatus = await _repository.getPartnerStatus();
      state = state.copyWith(partnerStatus: partnerStatus);
      unawaited(_publishRecentSnapshotsSilently());
    });
  }

  /// Full access: a request that says what the friend will see of me.
  Future<bool> sendRequestWithAccess(
    String email,
    PartnerAccessChoice choice,
  ) async {
    return _runAccess(() async {
      await _repository.sendRequestWithAccess(email, choice);
      final partnerStatus = await _repository.getPartnerStatus();
      state = state.copyWith(partnerStatus: partnerStatus, searchResult: null);
      unawaited(_publishRecentSnapshotsSilently());
    });
  }

  /// Full access: accepting is the consent; [choice] is what I show back.
  Future<bool> acceptRequestWithAccess(
    String connectionId,
    PartnerAccessChoice choice,
  ) async {
    return _runAccess(() async {
      await _repository.respondRequestWithAccess(
        connectionId,
        accept: true,
        choice: choice,
      );
      final partnerStatus = await _repository.getPartnerStatus();
      state = state.copyWith(partnerStatus: partnerStatus);
      unawaited(_publishRecentSnapshotsSilently());
    });
  }

  /// Changes what one friend sees of me (summary, full or none).
  Future<bool> setAccess(String connectionId, PartnerAccessChoice choice) {
    return _runAccess(() => _repository.setAccess(connectionId, choice));
  }

  Future<bool> _runAccess(Future<void> Function() action) async {
    var ok = false;
    await _run(() async {
      await action();
      ok = true;
    });
    ref.invalidate(partnerAccessOverviewProvider);
    return ok;
  }

  Future<void> declineRequest(String connectionId) async {
    await _run(() async {
      await _repository.respondRequest(connectionId, accept: false);
      final partnerStatus = await _repository.getPartnerStatus();
      state = state.copyWith(partnerStatus: partnerStatus);
    });
  }

  Future<void> removePartner(String connectionId) async {
    await _run(() async {
      await _repository.removeConnection(connectionId);
      final partnerStatus = await _repository.getPartnerStatus();
      state = state.copyWith(
        partnerStatus: partnerStatus,
        selectedPartnerStatsSnapshot: null,
      );
    });
    ref.invalidate(partnerAccessOverviewProvider);
  }

  Future<void> fetchPartnerStats(
    String friendUserId,
    StatsPeriod period,
    DateTime summaryDate,
  ) async {
    state = state.copyWith(selectedPartnerStatsSnapshot: null);
    // Tapping friends quickly: only the latest request may show its result,
    // or one friend's stats could appear under another's name.
    final request = ++_statsRequest;
    await _run(() async {
      final snapshot = await _repository.getPartnerStatsSnapshot(
        friendUserId: friendUserId,
        period: period,
        summaryDate: summaryDate,
      );
      if (request != _statsRequest) return;
      state = state.copyWith(selectedPartnerStatsSnapshot: snapshot);
    });
  }

  int _statsRequest = 0;

  Future<void> publishCurrentStatsSnapshot(
    StatsPeriod period,
    DateTime summaryDate,
  ) async {
    state = state.copyWith(isPublishingSnapshot: true, errorMessage: null);
    try {
      final report = await _loadLocalStats(period, summaryDate);
      final normalizedSummaryDate = AppDateUtils.dateOnly(report.startDate);
      await _repository.publishMyStatsSnapshot(
        period: period,
        summaryDate: normalizedSummaryDate,
        payload: _shareablePayload(period, report),
      );
      state = state.copyWith(isPublishingSnapshot: false);
    } on PartnerSharingException catch (error) {
      state = state.copyWith(
        isPublishingSnapshot: false,
        errorMessage: error.message,
      );
    } on Exception {
      state = state.copyWith(
        isPublishingSnapshot: false,
        errorMessage: 'Friend sharing request failed.',
      );
    }
  }

  Future<void> _publishRecentSnapshotsSilently() async {
    try {
      await ref
          .read(partnerStatsSnapshotSyncServiceProvider)
          .publishRecentSnapshots();
    } catch (_) {
      // The connection action already succeeded; snapshot retry stays silent.
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await action();
      state = state.copyWith(isLoading: false);
    } on PartnerSharingException catch (error) {
      state = state.copyWith(isLoading: false, errorMessage: error.message);
    } on Exception {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Friend sharing request failed.',
      );
    }
  }

  Future<PeriodStatsReport> _loadLocalStats(
    StatsPeriod period,
    DateTime summaryDate,
  ) {
    return switch (period) {
      StatsPeriod.today => _periodStatsRepository.loadDaily(summaryDate),
      StatsPeriod.week => _periodStatsRepository.loadWeekly(summaryDate),
      StatsPeriod.month => _periodStatsRepository.loadMonthly(summaryDate),
    };
  }
}

Map<String, dynamic> _shareablePayload(
  StatsPeriod period,
  PeriodStatsReport report,
) {
  return StatsViewModel.local(
    period: _statsViewModeForPartnerPeriod(period),
    report: report,
  ).toSafeSnapshotPayload();
}

StatsViewMode _statsViewModeForPartnerPeriod(StatsPeriod period) {
  return switch (period) {
    StatsPeriod.today => StatsViewMode.today,
    StatsPeriod.week => StatsViewMode.week,
    StatsPeriod.month => StatsViewMode.month,
  };
}

const Object _notProvided = Object();
