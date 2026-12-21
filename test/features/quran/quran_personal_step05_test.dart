import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_mark_palette.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/sync/sync_write_identity.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_reader_store.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/data/quran_translation_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_models.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/domain/quran_translation.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_highlights_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_note_editor_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_notes_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/quran_reader_screen.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_highlight_sheet.dart';
import 'package:islamic_amal_tracker_v2/src/features/quran/presentation/widgets/quran_reminder_sheet.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/reminder_notification_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'quran_fixture.dart';

/// app_settings kept in memory, so the real store runs in widget tests.
class _MemorySettings implements SettingsRepository {
  final _values = <String, String>{};
  final _changes = StreamController<String>.broadcast();

  @override
  Future<String?> getSettingValue(String key) async => _values[key];

  @override
  Stream<String?> watchSettingValue(String key) async* {
    yield _values[key];
    yield* _changes.stream.where((k) => k == key).map((k) => _values[k]);
  }

  @override
  Future<void> setSettingValue(
    String key,
    String value, {
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) => setSettingValuesAtomic({key: value});

  @override
  Future<void> setSettingValuesAtomic(
    Map<String, String> values, {
    SyncWriteIntent intent = SyncWriteIntent.userEdit,
  }) async {
    _values.addAll(values);
    values.keys.forEach(_changes.add);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Notifications that are off on this phone.
class _NoNotifications implements ReminderNotificationService {
  @override
  Future<void> initialize({
    ReminderNotificationChannelLabels? channelLabels,
  }) async {}

  @override
  Future<bool> checkNotificationPermission() async => false;

  @override
  Future<bool> requestNotificationPermission() async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

late QuranReaderStore _store;

void _phone(WidgetTester tester, {Size size = const Size(390, 844)}) {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<AppLocalizations> _bn() =>
    AppLocalizations.delegate.load(const Locale('bn'));

Future<void> _pump(
  WidgetTester tester,
  Widget home, {
  AppThemePreset preset = AppThemePreset.iamLight,
}) async {
  final data = fixtureQuran();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        quranDataProvider.overrideWith((ref) async => data),
        quranReaderStoreProvider.overrideWithValue(_store),
        quranReaderPrefsProvider.overrideWith(
          (ref) => Stream.value(const QuranReaderPrefs(keepScreenOn: false)),
        ),
        quranShownTranslationsProvider.overrideWithValue([
          QuranTranslation(
            info: quranTranslationBnZakaria,
            texts: [for (var i = 0; i < data.ayahCount; i++) 'অর্থ $i'],
            notice: '',
          ),
        ]),
        arabicFontSettingsProvider.overrideWith(
          (ref) => Stream.value(ArabicFontSettings.defaults),
        ),
        quranNoteDraftOwnerProvider.overrideWithValue('user-1'),
        reminderNotificationServiceProvider.overrideWithValue(
          _NoNotifications(),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('bn'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.fromPreset(preset),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 6));
}

Widget _button(void Function(BuildContext) onTap) => Builder(
  builder: (context) => Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => onTap(context),
        child: const Text('go'),
      ),
    ),
  ),
);

void main() {
  setUp(() {
    _store = QuranReaderStore(_MemorySettings());
    SharedPreferences.setMockInitialValues({});
  });

  const fatiha2 = QuranRef(1, 2);

  for (final preset in [AppThemePreset.iamLight, AppThemePreset.iamDark]) {
    testWidgets('screen 04: a colour shows on the ayah at once, is kept on '
        'save, and closing without saving drops it ($preset)', (tester) async {
      _phone(tester);
      await _pump(
        tester,
        const QuranReaderScreen(start: fatiha2),
        preset: preset,
      );
      final bn = await _bn();
      QuranHighlightFrame frame() => tester
          .widgetList<QuranHighlightFrame>(find.byType(QuranHighlightFrame))
          .firstWhere(
            (f) => f.color != null,
            orElse: () =>
                const QuranHighlightFrame(color: null, child: SizedBox()),
          );

      await tester.tap(find.byTooltip(bn.quranMore).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text(bn.quranHighlightAction));
      await tester.pumpAndSettle();
      expect(find.text(bn.quranHighlightRemove), findsNothing);
      await tester.tap(find.bySemanticsLabel(bn.quranColorGreen));
      await tester.pumpAndSettle();
      expect(frame().color, AppHighlightColor.green);
      expect(await _store.getHighlights(), isEmpty);

      // Closing drops the preview.
      await tester.tap(find.byTooltip(bn.close).last);
      await tester.pumpAndSettle();
      expect(frame().color, isNull);

      await tester.tap(find.byTooltip(bn.quranMore).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text(bn.quranHighlightAction));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(bn.quranColorYellow));
      await tester.pump();
      await tester.tap(find.text(bn.quranSaveChoice));
      await tester.pumpAndSettle();
      expect(
        (await _store.getHighlights()).single.color,
        AppHighlightColor.yellow,
      );
      expect(frame().color, AppHighlightColor.yellow);
      expect(tester.takeException(), isNull);
      await _close(tester);
    });
  }

  testWidgets('screen 05: the note is written without a bookmark, its draft '
      'is kept while typing, and the ayah then shows "আমার নোট"', (
    tester,
  ) async {
    _phone(tester);
    await _pump(tester, _button((c) => openQuranNoteEditor(c, fatiha2)));
    final bn = await _bn();
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranNoteTitle), findsOneWidget);
    expect(find.text(bn.quranNotePrivate), findsWidgets);

    await tester.enterText(
      find.byType(TextField),
      'আজ থেকে শুকরিয়া আদায় করব',
    );
    await tester.pump(const Duration(milliseconds: 700));
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString(quranNoteDraftKey('user-1', fatiha2)),
      'আজ থেকে শুকরিয়া আদায় করব',
    );
    await tester.tap(find.text(bn.quranSaveChoice));
    await tester.pumpAndSettle();
    expect((await _store.getNotes()).single.text, 'আজ থেকে শুকরিয়া আদায় করব');
    expect(await _store.getBookmarks(), isEmpty);
    expect(prefs.getString(quranNoteDraftKey('user-1', fatiha2)), isNull);
    expect(find.text(bn.quranNoteSaved), findsOneWidget);
    await _close(tester);

    await _pump(tester, const QuranReaderScreen(start: fatiha2));
    expect(find.byType(QuranNoteTag), findsOneWidget);
    await tester.ensureVisible(find.byType(QuranNoteTag));
    await tester.tap(find.byType(QuranNoteTag));
    await tester.pumpAndSettle();
    expect(find.text('আজ থেকে শুকরিয়া আদায় করব'), findsOneWidget);
    expect(find.text(bn.edit), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets(
    'screen 05: an unsaved draft comes back and is not saved by itself',
    (tester) async {
      _phone(tester);
      SharedPreferences.setMockInitialValues({
        quranNoteDraftKey('user-1', fatiha2): 'অর্ধেক লেখা',
      });
      await _store.saveNote(fatiha2, 'আগের লেখা');
      await _pump(tester, _button((c) => openQuranNoteEditor(c, fatiha2)));
      final bn = await _bn();
      await tester.tap(find.text('go'));
      await tester.pumpAndSettle();
      expect(find.text('অর্ধেক লেখা'), findsOneWidget);
      expect(find.text(bn.quranDraftRestored), findsOneWidget);
      // Not saved by itself.
      expect((await _store.getNotes()).single.text, 'আগের লেখা');
      expect(tester.takeException(), isNull);
      await _close(tester);
    },
  );

  testWidgets('screen 09: notes by last edit; search by '
      'words; delete asks and can be undone', (tester) async {
    _phone(tester);
    final t0 = DateTime(2026, 12, 18, 9);
    await _store.saveNote(
      const QuranRef(1, 1),
      'বিসমিল্লাহ দিয়ে শুরু',
      now: t0,
    );
    await _store.saveNote(
      fatiha2,
      'শুকরিয়া',
      now: t0.add(const Duration(days: 1)),
    );
    await _pump(tester, const QuranNotesScreen());
    final bn = await _bn();
    expect(find.text(bn.quranNotesCount('২')), findsOneWidget);
    final texts = tester
        .widgetList<QuranNoteCard>(find.byType(QuranNoteCard))
        .map((c) => c.note.text);
    expect(texts, ['শুকরিয়া', 'বিসমিল্লাহ দিয়ে শুরু']);

    await tester.enterText(find.byType(TextField), 'বিসমিল্লাহ');
    await tester.pumpAndSettle();
    expect(find.byType(QuranNoteCard), findsOneWidget);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(bn.quranMore).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(bn.delete).last);
    await tester.pumpAndSettle();
    expect(find.text(bn.quranDeleteNoteTitle), findsOneWidget);
    await tester.tap(find.text(bn.delete).last);
    await tester.pumpAndSettle();
    expect(await _store.getNotes(), hasLength(1));
    await tester.tap(find.text(bn.quranFindUndo));
    await tester.pumpAndSettle();
    expect(await _store.getNotes(), hasLength(2));
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('screen 10: "সব" shows all; picking colours shows only those, '
      'more than one at a time', (tester) async {
    _phone(tester);
    await _store.setHighlight(const QuranRef(1, 1), AppHighlightColor.green);
    await _store.setHighlight(fatiha2, AppHighlightColor.yellow);
    await _store.setHighlight(const QuranRef(1, 3), AppHighlightColor.purple);
    await _pump(tester, const QuranHighlightsScreen());
    final bn = await _bn();
    int cards() => find.byType(QuranHighlightSwatch).evaluate().length;
    expect(cards(), 5);
    int shown() => tester
        .widgetList(
          find.byWidgetPredicate(
            (w) => w.runtimeType.toString() == 'QuranSavedAyahCard',
          ),
        )
        .length;
    expect(shown(), 3);
    await tester.tap(find.bySemanticsLabel(bn.quranColorGreen));
    await tester.pumpAndSettle();
    expect(shown(), 1);
    await tester.tap(find.bySemanticsLabel(bn.quranColorPurple));
    await tester.pumpAndSettle();
    expect(shown(), 2);
    await tester.tap(find.text(bn.quranSavedFilterAll));
    await tester.pumpAndSettle();
    expect(shown(), 3);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

  testWidgets('screen 11: a reminder is kept even when notifications are '
      'off, and the user is told', (tester) async {
    _phone(tester);
    await _pump(tester, _button((c) => showQuranReminderSheet(c, fatiha2)));
    final bn = await _bn();
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranReminderOnce), findsOneWidget);
    await tester.tap(find.text(bn.quranReminderInDays('৩')));
    await tester.pump();
    await tester.tap(find.text(bn.quranReminderSet));
    await tester.pumpAndSettle();
    final list = await _store.getAyahReminders();
    expect(list.single.ref, fatiha2);
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day + 3, 7, 30);
    expect(list.single.at, day);
    expect(find.textContaining(bn.quranReminderNoPermission), findsOneWidget);

    // Open again: it shows the one set, with cancel.
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text(bn.quranReminderUpdate), findsOneWidget);
    await tester.tap(find.text(bn.quranReminderCancel));
    await tester.pumpAndSettle();
    expect(await _store.getAyahReminders(), isEmpty);
    expect(tester.takeException(), isNull);
    await _close(tester);
  });
}
