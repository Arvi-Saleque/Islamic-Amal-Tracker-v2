import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_handle.dart';
import 'package:islamic_amal_tracker_v2/src/features/challenge/data/challenge_server.dart';
import 'package:islamic_amal_tracker_v2/src/features/home/presentation/providers/home_date_provider.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/application/leaderboard_providers.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/data/leaderboard_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/domain/leaderboard_period.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/presentation/leaderboard_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/leaderboard/presentation/nickname_dialog.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';

/// The server's one-name-per-account rule (challenge_handles): "abdullah"
/// is someone else's.
class _FakeServer extends ChallengeServer {
  _FakeServer({this.handle}) : super(null, _NoSettings());

  String? handle;
  final claims = <String>[];

  @override
  Future<String?> myHandle() async => handle;

  @override
  Future<ChallengeHandleProblem?> claim(String name) async {
    final local = checkChallengeHandle(name);
    if (local != null) return local;
    final normal = normalizeChallengeHandle(name);
    claims.add(normal);
    if (normal.toLowerCase() == 'abdullah') {
      return ChallengeHandleProblem.taken;
    }
    handle = normal;
    return null;
  }
}

class _NoSettings implements SettingsRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NotJoined implements LeaderboardRepository {
  final joins = <LeaderboardMode>[];
  final modes = <LeaderboardMode>[];

  @override
  Future<LeaderboardStatus> status(PrayerGender? gender) async =>
      LeaderboardStatus.notJoined;

  @override
  Future<LeaderboardStatus> join(
    PrayerGender gender,
    LeaderboardMode mode,
  ) async {
    joins.add(mode);
    return LeaderboardStatus.notJoined;
  }

  // The server's answer for someone not on the boards yet.
  @override
  Future<LeaderboardStatus> setMode(LeaderboardMode mode) async {
    modes.add(mode);
    throw const LeaderboardException(LeaderboardProblem.notJoined);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _app(
  _FakeServer server, {
  PrayerGender? gender,
  _NotJoined? repository,
}) => ProviderScope(
  overrides: [
    leaderboardEnabledProvider.overrideWithValue(true),
    leaderboardSignedInProvider.overrideWithValue(true),
    leaderboardGenderProvider.overrideWithValue(gender),
    todayDateProvider.overrideWithValue(DateTime(2026, 12, 20)),
    leaderboardRepositoryProvider.overrideWithValue(repository ?? _NotJoined()),
    challengeServerProvider.overrideWithValue(server),
  ],
  child: MaterialApp(
    locale: const Locale('bn'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromPreset(AppThemePreset.iamLight),
    themeAnimationDuration: Duration.zero,
    home: const Scaffold(body: SizedBox()),
  ),
);

Future<AppLocalizations> _bn() =>
    AppLocalizations.delegate.load(const Locale('bn'));

void main() {
  testWidgets('first open without a nickname: asks it, then ভাই / বোন', (
    tester,
  ) async {
    final server = _FakeServer();
    await tester.pumpWidget(_app(server));
    openLeaderboard(tester.element(find.byType(SizedBox).first));
    await tester.pumpAndSettle();
    final bn = await _bn();

    expect(find.byKey(const ValueKey('nickname-dialog')), findsOneWidget);
    expect(find.text(bn.nicknameAskTitle), findsOneWidget);

    // Someone else's name: the dialog stays and says so.
    await tester.enterText(
      find.byKey(const ValueKey('nickname-field')),
      'Abdullah',
    );
    await tester.tap(find.byKey(const ValueKey('nickname-save')));
    await tester.pumpAndSettle();
    expect(find.text(bn.challengeHandleTaken), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('nickname-field')),
      'মুসাফির ২৭',
    );
    await tester.tap(find.byKey(const ValueKey('nickname-save')));
    await tester.pumpAndSettle();
    expect(server.handle, 'মুসাফির ২৭');
    expect(find.byKey(const ValueKey('nickname-dialog')), findsNothing);

    // Then ভাই / বোন.
    expect(find.byKey(const ValueKey('prayer-gender.male')), findsOneWidget);
    expect(find.byKey(const ValueKey('prayer-gender.female')), findsOneWidget);
  });

  testWidgets('"পরে" closes it and the page still opens', (tester) async {
    final server = _FakeServer();
    await tester.pumpWidget(_app(server, gender: PrayerGender.male));
    openLeaderboard(tester.element(find.byType(SizedBox).first));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nickname-later')));
    await tester.pumpAndSettle();
    final bn = await _bn();
    expect(find.byKey(const ValueKey('nickname-dialog')), findsNothing);
    expect(find.text(bn.leaderboardJoinTitle), findsOneWidget);
    expect(server.claims, isEmpty);
  });

  testWidgets('a nickname and ভাই / বোন already there: nothing is asked', (
    tester,
  ) async {
    final server = _FakeServer(handle: 'Musafir');
    await tester.pumpWidget(_app(server, gender: PrayerGender.male));
    openLeaderboard(tester.element(find.byType(SizedBox).first));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nickname-dialog')), findsNothing);
    expect(find.byKey(const ValueKey('prayer-gender.male')), findsNothing);
  });

  testWidgets('changing it from the profile: filled in, saved once', (
    tester,
  ) async {
    final server = _FakeServer(handle: 'Musafir');
    String? saved;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leaderboardEnabledProvider.overrideWithValue(true),
          challengeServerProvider.overrideWithValue(server),
        ],
        child: MaterialApp(
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => TextButton(
                onPressed: () async => saved = await showNicknameDialog(
                  context,
                  ref,
                  current: 'Musafir',
                ),
                child: const Text('edit'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('edit'));
    await tester.pumpAndSettle();
    final bn = await _bn();
    expect(find.text(bn.nicknameEditTitle), findsOneWidget);
    expect(find.text('Musafir'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('nickname-field')),
      'Musafir 2',
    );
    await tester.tap(find.byKey(const ValueKey('nickname-save')));
    await tester.pumpAndSettle();
    expect(saved, 'Musafir 2');
    expect(server.claims, ['Musafir 2']);
  });

  testWidgets('joining shows the member by nickname, asking it first', (
    tester,
  ) async {
    final server = _FakeServer();
    final repository = _NotJoined();
    await tester.pumpWidget(
      _app(server, gender: PrayerGender.male, repository: repository),
    );
    openLeaderboard(tester.element(find.byType(SizedBox).first));
    await tester.pumpAndSettle();
    final bn = await _bn();
    await tester.tap(find.byKey(const ValueKey('nickname-later')));
    await tester.pumpAndSettle();

    // No "only me" or "without a name" choice anywhere.
    expect(find.text(bn.leaderboardModeSelf), findsNothing);
    expect(find.text(bn.leaderboardModeAnon), findsNothing);
    expect(find.text(bn.leaderboardJoinBody), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('leaderboard-join')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nickname-dialog')), findsOneWidget);
    expect(repository.joins, isEmpty);

    await tester.enterText(
      find.byKey(const ValueKey('nickname-field')),
      'Musafir',
    );
    await tester.tap(find.byKey(const ValueKey('nickname-save')));
    await tester.pumpAndSettle();
    expect(repository.joins, [LeaderboardMode.handle]);
  });

  testWidgets('with a nickname, joining asks nothing', (tester) async {
    final server = _FakeServer(handle: 'Musafir');
    final repository = _NotJoined();
    await tester.pumpWidget(
      _app(server, gender: PrayerGender.male, repository: repository),
    );
    openLeaderboard(tester.element(find.byType(SizedBox).first));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('leaderboard-join')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('nickname-dialog')), findsNothing);
    expect(repository.joins, [LeaderboardMode.handle]);
  });

  testWidgets('a saved nickname moves a member onto it', (tester) async {
    final server = _FakeServer();
    final repository = _NotJoined();
    await tester.pumpWidget(_app(server, repository: repository));
    openLeaderboard(tester.element(find.byType(SizedBox).first));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('nickname-field')),
      'Musafir',
    );
    await tester.tap(find.byKey(const ValueKey('nickname-save')));
    await tester.pumpAndSettle();
    // Not on the boards here: the server says so and nothing breaks.
    expect(repository.modes, [LeaderboardMode.handle]);
  });
}
