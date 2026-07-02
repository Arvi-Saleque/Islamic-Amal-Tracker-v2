import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/shared/widgets/inputs/premium_number_field.dart';

Widget buildTestApp({required Locale locale, required Widget child}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: AppTheme.fromPreset(AppThemePreset.iamLight),
    home: Scaffold(body: child),
  );
}

String displayedText(WidgetTester tester) {
  return tester.widget<EditableText>(find.byType(EditableText)).controller.text;
}

void main() {
  testWidgets('shows Bengali digits while controller keeps ASCII digits', (
    tester,
  ) async {
    final controller = TextEditingController(text: '123.5');
    addTearDown(controller.dispose);

    String? changedValue;

    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('bn'),
        child: PremiumNumberField(
          controller: controller,
          allowDecimal: true,
          onChanged: (value) {
            changedValue = value;
          },
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(displayedText(tester), '১২৩.৫');
    expect(controller.text, '123.5');

    await tester.enterText(find.byType(TextFormField), '৪৫.৬');

    await tester.pump();

    expect(displayedText(tester), '৪৫.৬');
    expect(controller.text, '45.6');
    expect(changedValue, '45.6');
  });

  testWidgets('accepts English input but displays Bengali digits', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('bn'),
        child: PremiumNumberField(controller: controller, allowDecimal: true),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '78.9');

    await tester.pump();

    expect(displayedText(tester), '৭৮.৯');
    expect(controller.text, '78.9');
  });

  testWidgets('English locale displays and stores English digits', (
    tester,
  ) async {
    final controller = TextEditingController(text: '১২৩');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('en'),
        child: PremiumNumberField(controller: controller),
      ),
    );

    await tester.pumpAndSettle();

    expect(displayedText(tester), '123');
    expect(controller.text, '123');
  });

  testWidgets('validator receives normalized ASCII digits', (tester) async {
    final formKey = GlobalKey<FormState>();
    String? validatedValue;

    await tester.pumpWidget(
      buildTestApp(
        locale: const Locale('bn'),
        child: Form(
          key: formKey,
          child: PremiumNumberField(
            validator: (value) {
              validatedValue = value;
              return null;
            },
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '৪২');

    await tester.pump();

    expect(formKey.currentState!.validate(), isTrue);
    expect(validatedValue, '42');
  });
}
