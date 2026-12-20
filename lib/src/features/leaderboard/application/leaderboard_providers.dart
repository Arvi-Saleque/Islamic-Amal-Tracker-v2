import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';

import '../../../core/feature_flags.dart';
import '../../home/presentation/providers/home_date_provider.dart';
import '../../prayer/data/prayer_gender_service.dart';
import '../../prayer/domain/prayer_gender.dart';
import '../../stats/data/stats_repository_provider.dart';
import '../data/leaderboard_repository.dart';
import '../domain/leaderboard_period.dart';
import '../domain/points_breakdown.dart';

/// The leaderboard is shown (FeatureFlags.pointsLeaderboard; tests turn it
/// on here).
final leaderboardEnabledProvider = Provider<bool>(
  (ref) => FeatureFlags.pointsLeaderboard,
);

/// Signed in (the boards need an account).
final leaderboardSignedInProvider = Provider<bool>(
  (ref) => ref.watch(authNotifierProvider) is AuthAuthenticated,
);

/// The app's ভাই / বোন (null before it is chosen).
final leaderboardGenderProvider = Provider<PrayerGender?>(
  (ref) => ref.watch(prayerGenderProvider).value,
);

/// The member's status on the server, with the app's ভাই / বোন passed on
/// (the server moves the member's board when it changed, a few times at
/// most). Not joined when the board is off, signed out or no gender.
final leaderboardStatusProvider = FutureProvider<LeaderboardStatus>((
  ref,
) async {
  if (!ref.watch(leaderboardEnabledProvider) ||
      !ref.watch(leaderboardSignedInProvider)) {
    return LeaderboardStatus.notJoined;
  }
  final gender = ref.watch(leaderboardGenderProvider);
  final repository = ref.watch(leaderboardRepositoryProvider);
  final status = await repository.status(gender);
  if (status.joined) {
    // The member's own last two weeks counted again (at most once a minute
    // on the server); the others come from the server's own schedule.
    try {
      await repository.refreshMe();
    } on LeaderboardException {
      // The board still shows what was counted before.
    }
  }
  return status;
});

/// One board's head count, the member's row and the top three.
typedef LeaderboardSummaryRequest = ({
  LeaderboardBoard board,
  LeaderboardPeriod period,
});

final leaderboardSummaryProvider = FutureProvider.autoDispose
    .family<LeaderboardSummary, LeaderboardSummaryRequest>((
      ref,
      request,
    ) async {
      final status = await ref.watch(leaderboardStatusProvider.future);
      if (!status.joined) {
        throw const LeaderboardException(LeaderboardProblem.notJoined);
      }
      final range = leaderboardRange(
        request.period,
        ref.watch(todayDateProvider),
      );
      return ref
          .watch(leaderboardRepositoryProvider)
          .summary(request.board, range.from, range.to);
    });

/// One page (20 rows) of a board.
typedef LeaderboardPageRequest = ({
  LeaderboardBoard board,
  LeaderboardPeriod period,
  int page,
});

const leaderboardPageSize = 20;

final leaderboardPageProvider = FutureProvider.autoDispose
    .family<List<LeaderboardRow>, LeaderboardPageRequest>((ref, request) async {
      final status = await ref.watch(leaderboardStatusProvider.future);
      if (!status.joined) {
        throw const LeaderboardException(LeaderboardProblem.notJoined);
      }
      final range = leaderboardRange(
        request.period,
        ref.watch(todayDateProvider),
      );
      return ref
          .watch(leaderboardRepositoryProvider)
          .page(
            request.board,
            range.from,
            range.to,
            offset: request.page * leaderboardPageSize,
            limit: leaderboardPageSize,
          );
    });

/// Joining, leaving and who sees the member; each refreshes the boards.
class LeaderboardActions {
  const LeaderboardActions(this._ref);

  final Ref _ref;

  LeaderboardRepository get _repository =>
      _ref.read(leaderboardRepositoryProvider);

  Future<void> join(PrayerGender gender, LeaderboardMode mode) async {
    await _repository.join(gender, mode);
    _ref.invalidate(leaderboardStatusProvider);
  }

  Future<void> setMode(LeaderboardMode mode) async {
    await _repository.setMode(mode);
    _ref.invalidate(leaderboardStatusProvider);
  }

  Future<void> leave() async {
    await _repository.leave();
    _ref.invalidate(leaderboardStatusProvider);
  }

  void refresh() => _ref.invalidate(leaderboardStatusProvider);
}

final leaderboardActionsProvider = Provider<LeaderboardActions>(
  LeaderboardActions.new,
);

/// The member's own days between two dates, as the server counted them
/// (the Points Breakdown page; kept while the app runs, so going back and
/// forth between periods asks the server once each).
typedef LeaderboardDaysRequest = ({DateTime from, DateTime to});

final leaderboardDaysProvider =
    FutureProvider.family<List<LeaderboardDay>, LeaderboardDaysRequest>((
      ref,
      request,
    ) async {
      final status = await ref.watch(leaderboardStatusProvider.future);
      if (!status.joined) {
        throw const LeaderboardException(LeaderboardProblem.notJoined);
      }
      final days = await ref
          .watch(leaderboardRepositoryProvider)
          .myDays(request.from, request.to);
      return days..sort((a, b) => a.day.compareTo(b.day));
    });

/// A day as this phone has it, scored with the board's rules (the lines
/// behind each part on the Points Breakdown page).
final leaderboardLocalDayProvider = StreamProvider.autoDispose
    .family<PointsLocalDay, DateTime>((ref, day) {
      final gender = ref.watch(leaderboardGenderProvider);
      final split = jamaatSplitApplies(
        gender,
        ref.watch(prayerJamaatSplitProvider).value ?? false,
      );
      final female = gender == PrayerGender.female;
      return ref
          .watch(dayDetailRepositoryProvider)
          .watchDay(day)
          .map(
            (report) =>
                buildPointsLocalDay(report, female: female, split: split),
          );
    });
