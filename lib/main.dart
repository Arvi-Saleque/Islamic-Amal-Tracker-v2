import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/auth/application/password_recovery_tracker.dart';
import 'core/supabase/secure_storage.dart';
import 'core/supabase/supabase_config.dart';
import 'core/utils/log_sanitizer.dart';
import 'src/app/amal_tracker_app.dart';
import 'src/core/onboarding/application/showcase_tour_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Edge-to-edge support with transparent system bars for Android 15+
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  // Enforce required cloud configuration for release builds (C6)
  SupabaseConfig.ensureValidForRelease();

  if (SupabaseConfig.isValid) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
        authOptions: const FlutterAuthClientOptions(
          localStorage: SecureStorage(),
        ),
      );
      // Catch a password-reset link that opened the app, before any screen
      // exists to react to it.
      PasswordRecoveryTracker.instance.attach(
        Supabase.instance.client.auth.onAuthStateChange.map(
          (data) => data.event == AuthChangeEvent.passwordRecovery,
        ),
      );
    } catch (e) {
      debugPrint(
        'Error initializing Supabase: ${LogSanitizer.sanitizeString(e.toString())}',
      );
      if (kReleaseMode) {
        rethrow;
      }
    }
  } else {
    debugPrint(
      'WARNING: SUPABASE_URL or SUPABASE_ANON_KEY is missing. '
      'Running app in local-only offline mode.',
    );
  }

  final sharedPreferences = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      ],
      child: const AmalTrackerApp(),
    ),
  );
}
