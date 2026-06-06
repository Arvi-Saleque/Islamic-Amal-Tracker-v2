part of '../stats_screen.dart';

final statsPartnerStatusProvider =
    FutureProvider.autoDispose<partner.PartnerConnectionStatus>((ref) async {
      try {
        return await ref
            .watch(partnerSharingRepositoryProvider)
            .getPartnerStatus();
      } on PartnerSharingException catch (error) {
        if (error.reason == PartnerSharingFailureReason.noInternet ||
            error.reason == PartnerSharingFailureReason.notSignedIn) {
          return partner.PartnerConnectionStatus.empty();
        }
        rethrow;
      }
    });

final statsPartnerSnapshotProvider = FutureProvider.autoDispose
    .family<partner.PartnerStatsSnapshot, StatsPartnerSnapshotRequest>((
      ref,
      request,
    ) {
      return ref
          .watch(partnerSharingRepositoryProvider)
          .getPartnerStatsSnapshot(
            period: _statsPeriodForMode(request.mode),
            summaryDate: request.summaryDate,
          );
    });

final _statsSnapshotPublisherProvider = Provider<_StatsSnapshotPublisher>((
  ref,
) {
  return _StatsSnapshotPublisher();
});

class StatsPartnerSnapshotRequest {
  StatsPartnerSnapshotRequest({required this.mode, required DateTime anchor})
    : summaryDate = normalizedPartnerStatsSummaryDate(
        mode: mode,
        anchor: anchor,
      );

  final StatsViewMode mode;
  final DateTime summaryDate;

  @override
  bool operator ==(Object other) {
    return other is StatsPartnerSnapshotRequest &&
        other.mode == mode &&
        other.summaryDate == summaryDate;
  }

  @override
  int get hashCode => Object.hash(mode, summaryDate);
}

class _StatsSnapshotPublisher {
  final _publishedKeys = <String>{};

  void publishOnce({
    required String key,
    required Future<void> Function() publish,
  }) {
    if (!_publishedKeys.add(key)) return;
    unawaited(
      publish().catchError((Object _) {
        _publishedKeys.remove(key);
      }),
    );
  }
}
