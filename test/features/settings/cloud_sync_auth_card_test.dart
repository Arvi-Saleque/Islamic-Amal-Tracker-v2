import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_notifier.dart';
import 'package:islamic_amal_tracker_v2/core/auth/application/auth_state.dart';
import 'package:islamic_amal_tracker_v2/core/auth/domain/auth_user.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme.dart';
import 'package:islamic_amal_tracker_v2/src/core/theme/app_theme_preset.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/widgets/cloud_sync_auth_card.dart';

class _AuthenticatedAuthNotifier extends AuthNotifier {
  @override
  AuthState build() => const AuthAuthenticated(
    AuthUser(id: 'user-1', email: 'user@example.com', displayName: 'Test User'),
    restoreStatus: AuthRestoreStatus.normalPullComplete,
  );
}

void main() {
  testWidgets('steady-state automatic sync failure is visible and retryable', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(_AuthenticatedAuthNotifier.new),
          autoSyncHealthProvider.overrideWithValue(
            const AutoSyncHealth(
              status: AutoSyncHealthStatus.failed,
              errorMessage: 'Push: cloud unavailable',
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.fromPreset(AppThemePreset.iamLight),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const Scaffold(body: CloudSyncAuthCard()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Signed in, but the latest sync failed'),
      findsOneWidget,
    );
    expect(find.textContaining('Push: cloud unavailable'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);
  });
}
