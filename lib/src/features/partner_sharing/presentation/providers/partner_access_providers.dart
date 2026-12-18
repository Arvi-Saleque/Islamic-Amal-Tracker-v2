import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/feature_flags.dart';
import '../../data/partner_access_models.dart';
import '../../data/partner_sharing_repository.dart';

/// Trusted Circle full access on or off ([FeatureFlags.partnerFullAccess]);
/// a provider so tests can turn it on.
final partnerFullAccessEnabledProvider = Provider<bool>(
  (ref) => FeatureFlags.partnerFullAccess,
);

/// What I give each friend and what each friend gives me. Empty while the
/// feature is off or the server has no 0086 yet: everything stays summary.
final partnerAccessOverviewProvider =
    FutureProvider.autoDispose<PartnerAccessOverview>((ref) async {
      if (!ref.watch(partnerFullAccessEnabledProvider)) {
        return const PartnerAccessOverview();
      }
      try {
        return await ref.watch(partnerSharingRepositoryProvider).getMyAccess();
      } on PartnerSharingException catch (error) {
        if (error.reason == PartnerSharingFailureReason.notSignedIn) {
          return const PartnerAccessOverview();
        }
        rethrow;
      }
    });

/// One request for a friend's days ([previewViewerId]: my own days as that
/// friend sees them).
typedef SharedDaysQuery = ({
  String ownerId,
  DateTime from,
  DateTime to,
  String? previewViewerId,
});

final sharedDaysProvider = FutureProvider.autoDispose
    .family<SharedDays, SharedDaysQuery>((ref, query) {
      return ref
          .watch(partnerSharingRepositoryProvider)
          .getSharedDays(
            ownerId: query.ownerId,
            from: query.from,
            to: query.to,
            previewViewerId: query.previewViewerId,
          );
    });

/// The owner's history for one friend (last 30 days).
final partnerAccessHistoryProvider = FutureProvider.autoDispose
    .family<List<PartnerAccessLogEntry>, String>((ref, connectionId) {
      return ref
          .watch(partnerSharingRepositoryProvider)
          .getAccessHistory(connectionId);
    });
