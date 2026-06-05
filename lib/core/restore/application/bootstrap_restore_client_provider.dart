import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../supabase/supabase_client_provider.dart';
import '../domain/bootstrap_restore_client.dart';
import '../domain/bootstrap_restore_models.dart';
import '../infrastructure/supabase_bootstrap_restore_client.dart';

final bootstrapRestoreClientProvider = Provider<BootstrapRestoreClient>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return const _UnavailableBootstrapRestoreClient();
  return SupabaseBootstrapRestoreClient(client);
});

final class _UnavailableBootstrapRestoreClient
    implements BootstrapRestoreClient {
  const _UnavailableBootstrapRestoreClient();

  @override
  Future<BootstrapRestoreResponse> bootstrapRestore({
    required String deviceId,
    required int schemaVersion,
    String? snapshotCursor,
    String? sinceCursor,
  }) {
    throw const BootstrapRestoreAuthException(
      'Supabase is not configured for bootstrap restore.',
    );
  }
}
