import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/app_database.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_gender_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/data/prayer_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/presentation/widgets/expanded_prayer_controls.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/data/prayer_stats_rules.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/models/prayer_widget_snapshot.dart';

/// "ভাই / বোন" (gender plan, 2026-11-17).
void main() {
  group('what is offered', () {
    test('a woman has no jamaat button, a man no excused', () {
      expect(fardMarksFor(PrayerGender.female), [FardMark.awal, FardMark.late]);
      expect(fardMarksFor(PrayerGender.male), const [
        FardMark.jamaah,
        FardMark.awal,
        FardMark.late,
      ]);
      // Not answered: everything, as before.
      expect(fardMarksFor(null), const [
        FardMark.jamaah,
        FardMark.awal,
        FardMark.late,
      ]);
      expect(excusedAllowedFor(PrayerGender.male), isFalse);
      expect(excusedAllowedFor(PrayerGender.female), isTrue);
      expect(excusedAllowedFor(null), isTrue);
      expect(jumuahAllowedFor(PrayerGender.female), isFalse);
      expect(jumuahAllowedFor(PrayerGender.male), isTrue);
    });

    test('how a mark is stored', () {
      final maleAwal = fardMarkStatuses(FardMark.awal, PrayerGender.male);
      expect(maleAwal.jamaat, JamaatStatus.alone);
      expect(maleAwal.punctuality, PunctualityStatus.onTime);

      final femaleAwal = fardMarkStatuses(FardMark.awal, PrayerGender.female);
      expect(femaleAwal.jamaat, JamaatStatus.notApplicable);

      final femaleLate = fardMarkStatuses(FardMark.late, PrayerGender.female);
      expect(femaleLate.jamaat, JamaatStatus.notApplicable);
      expect(femaleLate.punctuality, PunctualityStatus.lateWithinTime);

      // An old widget's Jamaat tap from a woman counts as awal.
      expect(
        fardMarkStatuses(FardMark.jamaah, PrayerGender.female).jamaat,
        JamaatStatus.notApplicable,
      );
      expect(
        fardMarkStatuses(FardMark.jamaah, PrayerGender.male).jamaat,
        JamaatStatus.congregation,
      );
      expect(fardMarkForWidgetType('fard_late'), FardMark.late);
      expect(fardMarkForWidgetType('kaza'), isNull);
    });

    test('which mark is selected', () {
      FardMark? of(String fard, String punctuality, String jamaat) =>
          fardMarkOf(
            fardStatus: fard,
            punctualityStatus: punctuality,
            jamaatStatus: jamaat,
          );
      expect(of('prayed', 'on_time', 'congregation'), FardMark.jamaah);
      expect(of('prayed', 'on_time', 'alone'), FardMark.awal);
      expect(of('prayed', 'on_time', 'not_applicable'), FardMark.awal);
      expect(of('prayed', 'late_within_time', 'alone'), FardMark.late);
      expect(of('kaza', 'not_applicable', 'not_applicable'), isNull);
    });
  });

  group('jamaat split (takbir-e-ula / masbuq)', () {
    test('a man with the split on gets two jamaat buttons', () {
      expect(fardMarksFor(PrayerGender.male, split: true), [
        FardMark.takbirUla,
        FardMark.masbuq,
        FardMark.awal,
        FardMark.late,
      ]);
      // The widgets: takbir-e-ula, masbuq, awal; late stays in the app.
      expect(widgetFardMarksFor(PrayerGender.male, split: true), [
        FardMark.takbirUla,
        FardMark.masbuq,
        FardMark.awal,
      ]);
      // A woman never gets it.
      expect(jamaatSplitApplies(PrayerGender.female, true), isFalse);
      expect(fardMarksFor(PrayerGender.female, split: true), [
        FardMark.awal,
        FardMark.late,
      ]);
      expect(jamaatSplitApplies(PrayerGender.male, true), isTrue);
      expect(jamaatSplitApplies(PrayerGender.male, false), isFalse);
    });

    test('stored and shown', () {
      expect(
        fardMarkStatuses(FardMark.takbirUla, PrayerGender.male).jamaat,
        JamaatStatus.congregation,
      );
      expect(
        fardMarkStatuses(FardMark.masbuq, PrayerGender.male).jamaat,
        JamaatStatus.congregationMasbuq,
      );
      expect(
        fardMarkStatuses(FardMark.masbuq, PrayerGender.female).jamaat,
        JamaatStatus.notApplicable,
      );
      FardMark? of(String jamaat, {required bool split}) => fardMarkOf(
        fardStatus: 'prayed',
        punctualityStatus: 'on_time',
        jamaatStatus: jamaat,
        split: split,
      );
      // An old "jamaat" mark is takbir-e-ula once the split is on.
      expect(of('congregation', split: true), FardMark.takbirUla);
      expect(of('congregation_masbuq', split: true), FardMark.masbuq);
      // Split off again: both show as jamaat.
      expect(of('congregation_masbuq', split: false), FardMark.jamaah);
      expect(isCongregationStatus('congregation_masbuq'), isTrue);
      expect(isCongregationStatus('alone'), isFalse);
    });
  });

  test('scores: the record says it, not the gender', () {
    double score(String fard, String punctuality, String jamaat) =>
        prayedFardScore(
          isJumuah: false,
          fardStatus: fard,
          punctualityStatus: punctuality,
          jamaatStatus: jamaat,
        );
    expect(score('prayed', 'on_time', 'congregation'), 1.0);
    // Masbuq (a rakat missed) 0.8.
    expect(score('prayed', 'on_time', 'congregation_masbuq'), 0.8);
    expect(score('prayed', 'on_time', 'alone'), 0.5);
    expect(score('prayed', 'late_within_time', 'alone'), 0.5);
    // A woman: on time 1, late 0.5.
    expect(score('prayed', 'on_time', 'not_applicable'), 1.0);
    expect(score('prayed', 'late_within_time', 'not_applicable'), 0.5);
    expect(score('kaza', 'not_applicable', 'not_applicable'), 0.3);
    // Old data: congregation then "late" kept congregation, still 1.
    expect(score('prayed', 'late_within_time', 'congregation'), 1.0);
  });

  test('the widget snapshot carries its fard buttons', () {
    final json = <String, dynamic>{
      'fardButtons': ['fard_awal', 'fard_late'],
    };
    expect(PrayerWidgetSnapshot.fromJson(json).fardButtons, [
      'fard_awal',
      'fard_late',
    ]);
    expect(
      PrayerWidgetSnapshot.fromJson(const {}).fardButtons,
      PrayerWidgetSnapshot.defaultFardButtons,
    );
  });

  group('the prayer card', () {
    final excused = lookupAppLocalizations(const Locale('bn')).excused;
    PrayerLog log() => PrayerLog(
      id: 'l1',
      remoteId: 'l1',
      prayerDate: DateTime(2026, 11, 18), // a Wednesday
      prayerName: 'asr',
      fardRakat: 4,
      fardStatus: 'not_marked',
      punctualityStatus: 'not_applicable',
      jamaatStatus: 'not_applicable',
      sunnahBeforeRakat: 0,
      sunnahBeforeStatus: 'not_applicable',
      sunnahAfterRakat: 0,
      sunnahAfterStatus: 'not_applicable',
      witrRakat: 0,
      witrStatus: 'not_applicable',
      isJumuah: false,
      jumuahStatus: 'not_marked',
      syncStatus: 'local_only',
      createdAt: DateTime(2026, 11, 18),
      updatedAt: DateTime(2026, 11, 18),
      version: 1,
      isArchived: false,
    );

    Future<void> pump(
      WidgetTester tester,
      PrayerGender? gender, {
      bool split = false,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            prayerGenderProvider.overrideWith((ref) => Stream.value(gender)),
            prayerJamaatSplitProvider.overrideWith(
              (ref) => Stream.value(split),
            ),
            jumuahTrackingEnabledProvider.overrideWith(
              (ref) => Stream.value(false),
            ),
            jumuahSwitchProvider.overrideWith((ref) => Stream.value(false)),
          ],
          child: MaterialApp(
            locale: const Locale('bn'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: AppTheme.fromPreset(AppThemePreset.iamLight),
            home: Scaffold(
              body: SingleChildScrollView(
                child: ExpandedPrayerControls(log: log()),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a woman: awal and late, excused, no jamaat', (tester) async {
      await pump(tester, PrayerGender.female);
      expect(find.byKey(const ValueKey('fard-mark.jamaah')), findsNothing);
      expect(find.byKey(const ValueKey('fard-mark.awal')), findsOneWidget);
      expect(find.byKey(const ValueKey('fard-mark.late')), findsOneWidget);
      expect(find.text(excused), findsOneWidget);
    });

    testWidgets('a man: jamaat, no excused', (tester) async {
      await pump(tester, PrayerGender.male);
      expect(find.byKey(const ValueKey('fard-mark.jamaah')), findsOneWidget);
      expect(find.text(excused), findsNothing);
    });

    testWidgets('a man with the split: takbir-e-ula and masbuq', (
      tester,
    ) async {
      await pump(tester, PrayerGender.male, split: true);
      expect(find.byKey(const ValueKey('fard-mark.jamaah')), findsNothing);
      expect(find.byKey(const ValueKey('fard-mark.takbirUla')), findsOneWidget);
      expect(find.byKey(const ValueKey('fard-mark.masbuq')), findsOneWidget);
      expect(find.byKey(const ValueKey('fard-split-hint')), findsOneWidget);
    });

    testWidgets('a woman never gets the split', (tester) async {
      await pump(tester, PrayerGender.female, split: true);
      expect(find.byKey(const ValueKey('fard-mark.masbuq')), findsNothing);
      expect(find.byKey(const ValueKey('fard-split-hint')), findsNothing);
    });

    testWidgets('not answered: everything', (tester) async {
      await pump(tester, null);
      expect(find.byKey(const ValueKey('fard-mark.jamaah')), findsOneWidget);
      expect(find.text(excused), findsOneWidget);
    });
  });
}
