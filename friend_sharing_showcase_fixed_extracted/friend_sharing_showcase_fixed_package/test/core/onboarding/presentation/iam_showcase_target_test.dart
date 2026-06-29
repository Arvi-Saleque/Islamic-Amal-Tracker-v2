import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:showcaseview/showcaseview.dart';

import 'package:islamic_amal_tracker_v2/src/core/onboarding/application/showcase_tour_providers.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/domain/showcase_tour_id.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_scope.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_target.dart';
import 'package:islamic_amal_tracker_v2/src/core/onboarding/presentation/iam_showcase_tooltip.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Widget buildTestApp(Widget child) {
    return ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromPreset(
          AppThemePreset.iamLight,
        ), // Provides context.tokens
        home: IamShowcaseScope(
          child: Scaffold(body: Center(child: child)),
        ),
      ),
    );
  }

  group('IamShowcaseTarget and Tooltip', () {
    testWidgets('builds without crashing and displays tooltip when triggered', (
      tester,
    ) async {
      final showcaseKey = GlobalKey();

      await tester.pumpWidget(
        buildTestApp(
          IamShowcaseTarget(
            showcaseKey: showcaseKey,
            tourId: ShowcaseTourId.home,
            title: 'Test Title',
            description: 'Test Description',
            stepIndex: 1,
            totalSteps: 2,
            child: const Text('Target Widget'),
          ),
        ),
      );
      expect(find.text('Target Widget'), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(showcaseKey.currentContext, isNotNull);
      // Tooltip is not visible yet
      expect(find.byType(IamShowcaseTooltip), findsNothing);

      // Trigger showcase
      final BuildContext context = tester.element(
        find.byType(IamShowcaseTarget),
      );
      // ignore: deprecated_member_use
      ShowCaseWidget.of(context).startShowCase([showcaseKey]);
      await tester.pump(const Duration(seconds: 1));

      // Tooltip should be visible
      expect(find.byType(IamShowcaseTooltip), findsOneWidget);
      expect(find.text('Test Title'), findsOneWidget);
      expect(find.text('Test Description'), findsOneWidget);
      expect(find.text('1 of 2'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets(
      'tooltip shows Done button on last step and marks completed by default',
      (tester) async {
        final showcaseKey = GlobalKey();

        await tester.pumpWidget(
          buildTestApp(
            IamShowcaseTarget(
              showcaseKey: showcaseKey,
              tourId: ShowcaseTourId.home,
              title: 'Test Title',
              description: 'Test Description',
              stepIndex: 2,
              totalSteps: 2,
              child: const Text('Target Widget'),
            ),
          ),
        );

        final BuildContext context = tester.element(
          find.byType(IamShowcaseTarget),
        );
        // ignore: deprecated_member_use
        ShowCaseWidget.of(context).startShowCase([showcaseKey]);
        await tester.pump(const Duration(seconds: 1));

        expect(find.text('2 of 2'), findsOneWidget);
        expect(find.text('Done'), findsOneWidget);

        await tester.tap(find.byType(FilledButton));
        await tester.pump(const Duration(seconds: 1));

        expect(prefs.getBool(ShowcaseTourId.home.storageKey), isTrue);

        await tester.pumpWidget(const SizedBox());
      },
    );

    testWidgets('markCompletedOnFinish=false does not mark completed', (
      tester,
    ) async {
      final showcaseKey = GlobalKey();

      await tester.pumpWidget(
        buildTestApp(
          IamShowcaseTarget(
            showcaseKey: showcaseKey,
            tourId: ShowcaseTourId.home,
            title: 'Test Title',
            description: 'Test Description',
            stepIndex: 2,
            totalSteps: 2,
            markCompletedOnFinish: false,
            child: const Text('Target Widget'),
          ),
        ),
      );

      final BuildContext context = tester.element(
        find.byType(IamShowcaseTarget),
      );
      // ignore: deprecated_member_use
      ShowCaseWidget.of(context).startShowCase([showcaseKey]);
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.byType(FilledButton));
      await tester.pump(const Duration(seconds: 1));

      expect(prefs.getBool(ShowcaseTourId.home.storageKey), null);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('markCompletedOnSkip=false does not mark completed on Skip', (
      tester,
    ) async {
      final showcaseKey = GlobalKey();

      await tester.pumpWidget(
        buildTestApp(
          IamShowcaseTarget(
            showcaseKey: showcaseKey,
            tourId: ShowcaseTourId.home,
            title: 'Test Title',
            description: 'Test Description',
            stepIndex: 1,
            totalSteps: 2,
            markCompletedOnSkip: false,
            child: const Text('Target Widget'),
          ),
        ),
      );

      final BuildContext context = tester.element(
        find.byType(IamShowcaseTarget),
      );
      // ignore: deprecated_member_use
      ShowCaseWidget.of(context).startShowCase([showcaseKey]);
      await tester.pump(const Duration(seconds: 1));

      await tester.tap(find.text('Skip').last);
      await tester.pump(const Duration(seconds: 1));

      expect(prefs.getBool(ShowcaseTourId.home.storageKey), null);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('barrier click removes tour and optionally marks completed', (
      tester,
    ) async {
      final showcaseKey = GlobalKey();

      await tester.pumpWidget(
        buildTestApp(
          IamShowcaseTarget(
            showcaseKey: showcaseKey,
            tourId: ShowcaseTourId.home,
            title: 'Test Title',
            description: 'Test Description',
            stepIndex: 1,
            totalSteps: 2,
            disableBarrierInteraction: false,
            child: const Text('Target Widget'),
          ),
        ),
      );

      final BuildContext context = tester.element(
        find.byType(IamShowcaseTarget),
      );
      // ignore: deprecated_member_use
      ShowCaseWidget.of(context).startShowCase([showcaseKey]);
      await tester.pump(const Duration(seconds: 1));

      // Tap outside the tooltip/target
      await tester.tapAt(const Offset(10, 10));
      await tester.pump(const Duration(seconds: 1));

      expect(
        prefs.getBool(ShowcaseTourId.home.storageKey),
        isTrue,
      ); // defaults to true on skip

      await tester.pumpWidget(const SizedBox());
    });
  });
}
