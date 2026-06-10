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
            friendUserId: request.friendUserId,
            period: _statsPeriodForMode(request.mode),
            summaryDate: request.summaryDate,
          );
    });

final _statsSnapshotPublisherProvider = Provider<_StatsSnapshotPublisher>((
  ref,
) {
  return _StatsSnapshotPublisher();
});

final selectedStatsFriendConnectionIdProvider =
    NotifierProvider<SelectedStatsFriendConnectionIdController, String?>(
      SelectedStatsFriendConnectionIdController.new,
    );

class SelectedStatsFriendConnectionIdController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) {
    state = id;
  }
}

class StatsPartnerSnapshotRequest {
  StatsPartnerSnapshotRequest({
    required this.friendUserId,
    required this.mode,
    required DateTime anchor,
  }) : summaryDate = normalizedPartnerStatsSummaryDate(
         mode: mode,
         anchor: anchor,
       );

  final String friendUserId;
  final StatsViewMode mode;
  final DateTime summaryDate;

  @override
  bool operator ==(Object other) {
    return other is StatsPartnerSnapshotRequest &&
        other.friendUserId == friendUserId &&
        other.mode == mode &&
        other.summaryDate == summaryDate;
  }

  @override
  int get hashCode => Object.hash(friendUserId, mode, summaryDate);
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
