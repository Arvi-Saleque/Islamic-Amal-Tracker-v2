import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_error_mapper.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/auth/presentation/widgets/resend_email_button.dart';

void main() {
  group('resendSecondsLeft', () {
    final sentAt = DateTime(2026, 11, 22, 10);

    test('is 0 when nothing was sent', () {
      expect(resendSecondsLeft(sentAt: null, now: sentAt), 0);
    });

    test('counts down the whole interval, rounding up', () {
      expect(resendSecondsLeft(sentAt: sentAt, now: sentAt), 60);
      expect(
        resendSecondsLeft(
          sentAt: sentAt,
          now: sentAt.add(const Duration(milliseconds: 15500)),
        ),
        45,
      );
      expect(
        resendSecondsLeft(
          sentAt: sentAt,
          now: sentAt.add(const Duration(seconds: 59, milliseconds: 1)),
        ),
        1,
      );
    });

    test('is 0 once the interval is over', () {
      expect(
        resendSecondsLeft(
          sentAt: sentAt,
          now: sentAt.add(authEmailResendCooldown),
        ),
        0,
      );
      expect(
        resendSecondsLeft(
          sentAt: sentAt,
          now: sentAt.add(const Duration(minutes: 5)),
        ),
        0,
      );
    });
  });

  group('ResendEmailButton', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late DateTime now;
    late int calls;

    setUp(() {
      now = DateTime(2026, 11, 22, 10);
      calls = 0;
    });

    Future<void> pumpButton(
      WidgetTester tester, {
      required bool justSent,
      AuthErrorResult? result,
    }) {
      return tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ResendEmailButton(
              justSent: justSent,
              now: () => now,
              errorText: (key) => 'error:$key',
              onResend: () async {
                calls++;
                return result;
              },
            ),
          ),
        ),
      );
    }

    testWidgets('waits out the interval after an email just went out', (
      tester,
    ) async {
      await pumpButton(tester, justSent: true);

      expect(find.text(l10n.authResendIn('60')), findsOneWidget);
      await tester.tap(find.text(l10n.authResendIn('60')));
      await tester.pump();
      expect(calls, 0);

      now = now.add(const Duration(seconds: 61));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(l10n.authResendEmail), findsOneWidget);

      await tester.tap(find.text(l10n.authResendEmail));
      await tester.pump();
      expect(calls, 1);
      expect(find.text(l10n.authResendSent), findsOneWidget);
      expect(find.text(l10n.authResendIn('60')), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('can send at once when nothing went out yet', (tester) async {
      await pumpButton(tester, justSent: false);

      expect(find.text(l10n.authResendEmail), findsOneWidget);
      await tester.tap(find.text(l10n.authResendEmail));
      await tester.pump();
      expect(calls, 1);

      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a rate-limit refusal shows the error and waits again', (
      tester,
    ) async {
      await pumpButton(
        tester,
        justSent: false,
        result: const AuthErrorResult(
          'authErrorTooManyRequests',
          AuthFailureReason.tooManyRequests,
        ),
      );

      await tester.tap(find.text(l10n.authResendEmail));
      await tester.pump();
      expect(find.text('error:authErrorTooManyRequests'), findsOneWidget);
      expect(find.text(l10n.authResendIn('60')), findsOneWidget);
      expect(find.text(l10n.authResendSent), findsNothing);

      await tester.pumpWidget(const SizedBox());
    });
  });
}
