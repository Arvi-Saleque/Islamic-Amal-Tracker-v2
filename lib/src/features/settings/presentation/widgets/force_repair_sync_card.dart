import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../../core/auth/application/auth_notifier.dart';
import '../../../../../core/auth/application/auth_state.dart';
import '../../../../../core/sync/application/phase6_manual_push_controller.dart';
import '../../../../../core/sync/data/local_data_adoption_service.dart';
import 'settings_section_card.dart';

class ForceRepairSyncCard extends ConsumerWidget {
  const ForceRepairSyncCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kReleaseMode) {
      return const SizedBox.shrink();
    }
    return SettingsSectionCard(
      title: 'Cloud Sync Repair',
      description: 'Repair missing defaults and refresh sync diagnostics.',
      child: Align(
        alignment: Alignment.centerLeft,
        child: ElevatedButton(
          onPressed: () => _runRepair(context, ref),
          child: const Text('Force Repair Sync (Debug)'),
        ),
      ),
    );
  }

  Future<void> _runRepair(BuildContext context, WidgetRef ref) async {
    final authState = ref.read(authNotifierProvider);
    final userId = authState is AuthAuthenticated ? authState.user.id : null;
    if (userId == null) return;

    await ref
        .read(localDataAdoptionServiceProvider)
        .repairMissingDefaultCategories(userId);
    ref.invalidate(phase6ManualPushControllerProvider);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Repair script executed and sync triggered!'),
      ),
    );
  }
}
