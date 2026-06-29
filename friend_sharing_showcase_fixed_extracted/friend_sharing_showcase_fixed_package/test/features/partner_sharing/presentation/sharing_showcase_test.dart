import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_controller.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_providers.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/data/local_showcase_tour_storage.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/data/showcase_tour_storage.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_config.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_scope.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/data/partner_sharing_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/presentation/friend_sharing_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/presentation/providers/partner_sharing_controller.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/presentation/sharing_showcase.dart';
import 'package:islamic_amal_tracker_v2/src/features/partner_sharing/presentation/widgets/friend_sharing_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TestShowcaseTourController extends ShowcaseTourController {
  TestShowcaseTourController(ShowcaseTourStorage storage)
      : super(storage: storage, enableAutoStart: true);

  int startTourIfNeededCount = 0;
  int startTourCount = 0;
  bool lastForce = false;
  bool? allKeysMountedAtAutoStart;
  bool? allKeysMountedAtForcedStart;
  ShowcaseTourConfig? lastAutoStartConfig;
  ShowcaseTourConfig? lastForcedStartConfig;

  @override
  Future<void> startTourIfNeeded(
    BuildContext context,
    ShowcaseTourConfig config,
  ) async {
    startTourIfNeededCount++;
    lastAutoStartConfig = config;
    allKeysMountedAtAutoStart = config.steps.every(
      (step) => step.key.currentContext != null,
    );
  }

  @override
  Future<void> startTour(
    BuildContext context,
    ShowcaseTourConfig config, {
    bool force = false,
  }) async {
    startTourCount++;
    lastForce = force;
    lastForcedStartConfig = config;
    allKeysMountedAtForcedStart = config.steps.every(
      (step) => step.key.currentContext != null,
    );
  }
}

class FakePartnerSharingController extends PartnerSharingController {
  FakePartnerSharingController(this._initialState);

  final PartnerSharingState _initialState;

  @override
  PartnerSharingState build() => _initialState;

  @override
  Future<void> loadStatus() async {}

  void emitState(PartnerSharingState newState) {
    state = newState;
  }
}

PartnerConnection _acceptedFriend() {
  return PartnerConnection(
    id: 'conn_1',
    requesterId: 'req_1',
    receiverId: 'rec_1',
    partnerUserId: 'usr_1',
    partnerEmail: 'friend@test.com',
    partnerDisplayName: 'Test Friend',
    status: 'accepted',
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
    direction: PartnerConnectionDirection.accepted,
  );
}

PartnerConnectionStatus _status({bool withAcceptedFriend = false}) {
  return PartnerConnectionStatus(
    acceptedFriends: withAcceptedFriend ? [_acceptedFriend()] : [],
    incomingRequests: [],
    outgoingRequests: [],
  );
}

void main() {
  final testTheme = AppTheme.fromPreset(AppThemePreset.iamLight);

  Widget buildScreen({
    required SharedPreferences prefs,
    required FakePartnerSharingController sharingController,
    required TestShowcaseTourController tourController,
  }) {
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        showcaseTourControllerProvider.overrideWithValue(tourController),
        partnerSharingControllerProvider.overrideWith(
          () => sharingController,
        ),
      ],
      child: MaterialApp(
        theme: testTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const IamShowcaseScope(
          child: FriendSharingScreen(),
        ),
      ),
    );
  }

  group('SharingShowcase configuration', () {
    testWidgets('English empty-state configuration has exact five steps', (
      tester,
    ) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              testContext = context;
              return const SizedBox();
            },
          ),
        ),
      );

      final config = SharingShowcase.config(
        testContext,
        hasAcceptedFriends: false,
      );

      expect(config.tourId, ShowcaseTourId.sharing);
      expect(
        config.steps.map((step) => step.key),
        [
          SharingShowcase.headerKey,
          SharingShowcase.summaryKey,
          SharingShowcase.connectedTabKey,
          SharingShowcase.requestsTabKey,
          SharingShowcase.addFriendTabKey,
        ],
      );
      expect(
        config.steps.map((step) => step.title),
        [
          'Trusted Circle',
          'Sharing Status',
          'Connected Friends',
          'Pending Connections',
          'Add Friend',
        ],
      );
    });

    testWidgets('Bengali empty-state configuration text is correct', (
      tester,
    ) async {
      late BuildContext testContext;

      await tester.pumpWidget(
        MaterialApp(
          theme: testTheme,
          locale: const Locale('bn'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) {
              testContext = context;
              return const SizedBox();
            },
          ),
        ),
      );

      final config = SharingShowcase.config(
        testContext,
        hasAcceptedFriends: false,
      );

      expect(
        config.steps.map((step) => step.title),
        [
          'বিশ্বস্ত বলয়',
          'শেয়ারিং স্ট্যাটাস',
          'গ্রহণ করা সংযোগ',
          'অপেক্ষমাণ সংযোগ',
          'বন্ধুকে যুক্ত করা',
        ],
      );
    });

    testWidgets(
      'Accepted-friend configuration places disconnect before interactive tabs',
      (tester) async {
        late BuildContext testContext;

        await tester.pumpWidget(
          MaterialApp(
            theme: testTheme,
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) {
                testContext = context;
                return const SizedBox();
              },
            ),
          ),
        );

        final config = SharingShowcase.config(
          testContext,
          hasAcceptedFriends: true,
        );

        expect(
          config.steps.map((step) => step.key),
          [
            SharingShowcase.headerKey,
            SharingShowcase.summaryKey,
            SharingShowcase.connectedTabKey,
            SharingShowcase.disconnectKey,
            SharingShowcase.requestsTabKey,
            SharingShowcase.addFriendTabKey,
          ],
        );
        expect(config.steps[3].title, 'Disconnect Anytime');
      },
    );
  });

  group('Friend Sharing showcase mounting and lifecycle', () {
    testWidgets('Empty state mounts five targets and starts exactly once', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tourController = TestShowcaseTourController(
        LocalShowcaseTourStorage(prefs),
      );
      final sharingController = FakePartnerSharingController(
        PartnerSharingState(partnerStatus: _status()),
      );

      await tester.pumpWidget(
        buildScreen(
          prefs: prefs,
          sharingController: sharingController,
          tourController: tourController,
        ),
      );
      await tester.pumpAndSettle();

      expect(SharingShowcase.disconnectKey.currentContext, isNull);
      expect(tourController.startTourIfNeededCount, 1);
      expect(tourController.startTourCount, 0);
      expect(tourController.lastAutoStartConfig?.steps.length, 5);
      expect(tourController.allKeysMountedAtAutoStart, isTrue);
      expect(
        tourController.lastAutoStartConfig?.steps.map((step) => step.key),
        [
          SharingShowcase.headerKey,
          SharingShowcase.summaryKey,
          SharingShowcase.connectedTabKey,
          SharingShowcase.requestsTabKey,
          SharingShowcase.addFriendTabKey,
        ],
      );
    });

    testWidgets(
      'Accepted friend mounts disconnect on the actual PopupMenuButton',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final tourController = TestShowcaseTourController(
          LocalShowcaseTourStorage(prefs),
        );
        final sharingController = FakePartnerSharingController(
          PartnerSharingState(
            partnerStatus: _status(withAcceptedFriend: true),
          ),
        );

        await tester.pumpWidget(
          buildScreen(
            prefs: prefs,
            sharingController: sharingController,
            tourController: tourController,
          ),
        );
        await tester.pumpAndSettle();

        final disconnectTarget = find.byKey(SharingShowcase.disconnectKey);
        expect(disconnectTarget, findsOneWidget);
        expect(SharingShowcase.disconnectKey.currentContext, isNotNull);
        expect(
          find.descendant(
            of: disconnectTarget,
            matching: find.byType(PopupMenuButton<String>),
          ),
          findsOneWidget,
        );
        expect(tourController.startTourIfNeededCount, 1);
        expect(tourController.lastAutoStartConfig?.steps.length, 6);
        expect(tourController.allKeysMountedAtAutoStart, isTrue);
        expect(
          tourController.lastAutoStartConfig?.steps.map((step) => step.key),
          [
            SharingShowcase.headerKey,
            SharingShowcase.summaryKey,
            SharingShowcase.connectedTabKey,
            SharingShowcase.disconnectKey,
            SharingShowcase.requestsTabKey,
            SharingShowcase.addFriendTabKey,
          ],
        );
      },
    );

    testWidgets(
      'Multiple provider emissions cannot start the automatic tour twice',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final tourController = TestShowcaseTourController(
          LocalShowcaseTourStorage(prefs),
        );
        final sharingController = FakePartnerSharingController(
          PartnerSharingState(partnerStatus: _status()),
        );

        await tester.pumpWidget(
          buildScreen(
            prefs: prefs,
            sharingController: sharingController,
            tourController: tourController,
          ),
        );
        await tester.pumpAndSettle();

        sharingController.emitState(
          PartnerSharingState(
            partnerStatus: _status(),
            isPublishingSnapshot: true,
          ),
        );
        await tester.pump();
        sharingController.emitState(
          PartnerSharingState(
            partnerStatus: _status(),
            isPublishingSnapshot: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(tourController.startTourIfNeededCount, 1);
        expect(tourController.startTourCount, 0);
      },
    );

    testWidgets(
      'Queued accepted-friend replay is consumed and forced with all targets mounted',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final tourController = TestShowcaseTourController(
          LocalShowcaseTourStorage(prefs),
        );
        final sharingController = FakePartnerSharingController(
          PartnerSharingState(
            partnerStatus: _status(withAcceptedFriend: true),
          ),
        );
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            showcaseTourControllerProvider.overrideWithValue(tourController),
            partnerSharingControllerProvider.overrideWith(
              () => sharingController,
            ),
          ],
        );
        addTearDown(container.dispose);
        container
            .read(pendingShowcaseReplayProvider.notifier)
            .queueReplay(ShowcaseTourId.sharing);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: testTheme,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const IamShowcaseScope(
                child: FriendSharingScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(container.read(pendingShowcaseReplayProvider), isNull);
        expect(tourController.startTourIfNeededCount, 0);
        expect(tourController.startTourCount, 1);
        expect(tourController.lastForce, isTrue);
        expect(tourController.lastForcedStartConfig?.steps.length, 6);
        expect(tourController.allKeysMountedAtForcedStart, isTrue);
        expect(
          tourController.lastForcedStartConfig?.steps[3].key,
          SharingShowcase.disconnectKey,
        );
      },
    );
  });

  testWidgets(
    'Accept and send-request actions display their correct localized labels',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final sharingController = FakePartnerSharingController(
        PartnerSharingState(
          partnerStatus: PartnerConnectionStatus(
            acceptedFriends: [],
            incomingRequests: [
              PartnerConnection(
                id: 'req_1',
                requesterId: 'other_user',
                receiverId: 'me',
                partnerUserId: 'other_user',
                partnerEmail: 'requester@test.com',
                partnerDisplayName: 'Requester',
                status: 'pending',
                createdAt: DateTime(2026, 1, 1),
                updatedAt: DateTime(2026, 1, 1),
                direction: PartnerConnectionDirection.incoming,
              ),
            ],
            outgoingRequests: [],
          ),
          searchResult: const PartnerUserSearchResult(
            userId: 'new_user',
            email: 'newfriend@test.com',
            displayName: 'New Friend',
          ),
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            partnerSharingControllerProvider.overrideWith(
              () => sharingController,
            ),
          ],
          child: MaterialApp(
            theme: testTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const IamShowcaseScope(
              child: Scaffold(
                body: SingleChildScrollView(
                  child: FriendSharingCard(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Requests'));
      await tester.pumpAndSettle();
      expect(find.text('Accept Trust'), findsOneWidget);

      await tester.tap(find.text('Add Friend'));
      await tester.pumpAndSettle();
      expect(find.text('Send Trust Request'), findsOneWidget);
    },
  );
}
