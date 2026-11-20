import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/dua/presentation/widgets/quran_arabic_text.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/data/text_reading_settings_repository.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/widgets/arabic_name.dart';

const _dua = 'لا إله إلا الله وحده لا شريك له';

Widget _app(Widget child) => ProviderScope(
  overrides: [
    arabicFontSettingsProvider.overrideWith(
      (ref) => Stream.value(
        const ArabicFontSettings(
          fontSize: 30,
          scriptMode: ArabicScriptMode.uthmani,
          fontMode: ArabicFontMode.notoNaskh,
        ),
      ),
    ),
  ],
  child: MaterialApp(
    locale: const Locale('bn'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromPreset(AppThemePreset.iamLight),
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  test('Arabic in a name is found, and which way it reads', () {
    expect(hasArabicText(_dua), isTrue);
    expect(hasArabicText('সুবহানাল্লাহ ৩৩'), isFalse);
    expect(hasArabicText('Ayatul Kursi'), isFalse);
    expect(startsInArabic(_dua), isTrue);
    expect(startsInArabic('১. $_dua'), isTrue);
    expect(startsInArabic('দোয়া: $_dua'), isFalse);
  });

  testWidgets('a name without Arabic stays plain text', (tester) async {
    await tester.pumpWidget(_app(const ArabicAwareName('সুবহানাল্লাহ')));
    await tester.pump();
    expect(find.byIcon(Icons.zoom_in_rounded), findsNothing);
  });

  testWidgets('an Arabic name opens big with its note', (tester) async {
    await tester.pumpWidget(
      _app(const ArabicAwareName(_dua, note: 'আল্লাহ ছাড়া কোনো ইলাহ নেই')),
    );
    await tester.pump();
    expect(find.byIcon(Icons.zoom_in_rounded), findsOneWidget);

    await tester.tap(find.text(_dua));
    await tester.pumpAndSettle();

    final big = tester.widget<QuranArabicText>(find.byKey(arabicPopupTextKey));
    expect(big.text, _dua);
    expect(big.fontSize, 30);
    expect(big.fontMode, ArabicFontMode.notoNaskh);
    expect(find.text('আল্লাহ ছাড়া কোনো ইলাহ নেই'), findsOneWidget);
    expect(find.byIcon(Icons.text_increase_rounded), findsOneWidget);
    expect(find.byIcon(Icons.text_decrease_rounded), findsOneWidget);
  });

  test('the big view shows the name apart from the Arabic', () {
    final parts = splitArabicName('লা ইলাহা ইল্লাল্লাহু · $_dua');
    expect(parts.name, 'লা ইলাহা ইল্লাল্লাহু');
    expect(parts.arabic, _dua);
    expect(splitArabicName(_dua), (name: null, arabic: _dua));
  });
}
