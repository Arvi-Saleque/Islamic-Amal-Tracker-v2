import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

/// Provides access to the Supabase client.
/// Returns null if Supabase is not configured or initialized.
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (SupabaseConfig.isValid) {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }
  return null;
});
