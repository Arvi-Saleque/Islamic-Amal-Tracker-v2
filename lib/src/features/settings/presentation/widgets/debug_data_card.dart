import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../reminders/presentation/reminder_diagnostics_screen.dart';
import '../../../stats/data/april_2026_demo_seed.dart';
import 'settings_action_tile.dart';
import 'settings_section_card.dart';

class DebugDataCard extends ConsumerStatefulWidget {
  const DebugDataCard({super.key});

  @override
  ConsumerState<DebugDataCard> createState() => _DebugDataCardState();
}

class _DebugDataCardState extends ConsumerState<DebugDataCard> {
  bool _isLoading = false;
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    final tokens = context.tokens;

    return SettingsSectionCard(
      title: 'Developer Tools',
      child: Column(
        children: [
          SettingsActionTile(
            icon: _done
                ? Icons.check_circle_outline_rounded
                : Icons.data_array_rounded,
            title: 'Seed April 2026 Demo Data',
            subtitle: _done
                ? 'Data seeded successfully - check Stats & Progress.'
                : 'Insert 30 days of realistic test data for April 2026.',
            accent: _done ? tokens.successColor : tokens.primaryAccent,
            trailing: _isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        tokens.primaryAccent,
                      ),
                    ),
                  )
                : null,
            onTap: _isLoading ? () {} : _runSeed,
          ),
          const Divider(height: AppSpacing.lg),
          SettingsActionTile(
            icon: Icons.bug_report_rounded,
            title: 'Reminder Alarm Diagnostics',
            subtitle:
                'Inspect rules, native alarms, local notifications, and pending actions.',
            accent: tokens.warningColor,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ReminderDiagnosticsScreen(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _runSeed() async {
    if (_isLoading || _done) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(april2026DemoSeedProvider).seedApril2026DemoData();
      if (mounted) {
        setState(() {
          _done = true;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Seed error: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}
