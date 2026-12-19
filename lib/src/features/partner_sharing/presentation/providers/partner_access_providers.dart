import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/feature_flags.dart';
import '../../data/partner_access_models.dart';
import '../../data/partner_sharing_repository.dart';

/// Trusted Circle full access on or off ([FeatureFlags.partnerFullAccess]);
/// a provider so tests can turn it on.
final partnerFullAccessEnabledProvider = Provider<bool>(
  (ref) => FeatureFlags.partnerFullAccess,
);

/// No automatic retry for Trusted Circle reads. Riverpod 3 retries a failed
/// provider up to 10 times and keeps it in loading the whole time, so a
/// server error showed a spinner for minutes instead of the error and its
/// retry button. The screens offer their own retry.
Duration? noPartnerRetry(int retryCount, Object error) => null;

/// The longest a friend's days may take before the page shows an error
/// (the request itself gives up after 20 s; this also covers the
/// connectivity check).
const sharedDaysTimeout = Duration(seconds: 30);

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
    }, retry: noPartnerRetry);

/// One request for a friend's days ([previewViewerId]: my own days as that
/// friend sees them).
typedef SharedDaysQuery = ({
  String ownerId,
  DateTime from,
  DateTime to,
  String? previewViewerId,
});

final sharedDaysProvider = FutureProvider.autoDispose
    .family<SharedDays, SharedDaysQuery>((ref, query) async {
      final repository = ref.watch(partnerSharingRepositoryProvider);
      try {
        return await repository
            .getSharedDays(
              ownerId: query.ownerId,
              from: query.from,
              to: query.to,
              previewViewerId: query.previewViewerId,
            )
            .timeout(sharedDaysTimeout);
      } on TimeoutException catch (error, stackTrace) {
        debugPrint('[shared-days] timed out after $sharedDaysTimeout');
        throw PartnerSharingException(
          'Friend days request timed out.',
          reason: PartnerSharingFailureReason.rpcError,
          cause: error,
          stackTrace: stackTrace,
        );
      } catch (error) {
        debugPrint('[shared-days] failed: $error ${_causeOf(error)}');
        rethrow;
      }
    }, retry: noPartnerRetry);

String _causeOf(Object error) =>
    error is PartnerSharingException && error.cause != null
    ? '(${error.cause})'
    : '';

/// The owner's history for one friend (last 30 days).
final partnerAccessHistoryProvider = FutureProvider.autoDispose
    .family<List<PartnerAccessLogEntry>, String>((ref, connectionId) {
      return ref
          .watch(partnerSharingRepositoryProvider)
          .getAccessHistory(connectionId);
    }, retry: noPartnerRetry);
