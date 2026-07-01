import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_enums.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/kaza_repository.dart';

class EditLifetimeBacklogDialog extends ConsumerStatefulWidget {
  const EditLifetimeBacklogDialog({required this.trackers, super.key});

  final List<KazaTracker> trackers;

  static Future<void> show(BuildContext context, List<KazaTracker> trackers) {
    return showDialog(
      context: context,
      builder: (context) => EditLifetimeBacklogDialog(trackers: trackers),
    );
  }

  @override
  ConsumerState<EditLifetimeBacklogDialog> createState() =>
      _EditLifetimeBacklogDialogState();
}

class _EditLifetimeBacklogDialogState
    extends ConsumerState<EditLifetimeBacklogDialog> {
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    for (final prayer in [
      PrayerName.fajr,
      PrayerName.dhuhr,
      PrayerName.asr,
      PrayerName.maghrib,
      PrayerName.isha,
    ]) {
      final matchingTrackers = widget.trackers
          .where((t) => t.prayerName == prayer.value)
          .toList();
      final pendingCount = matchingTrackers.isNotEmpty
          ? matchingTrackers.first.pendingCount
          : 0;
      _controllers[prayer.value] = TextEditingController(
        text: pendingCount.toString(),
      );
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    final repository = ref.read(kazaRepositoryProvider);
    for (final entry in _controllers.entries) {
      final count = int.tryParse(entry.value.text) ?? 0;
      if (count >= 0) {
        repository.setPendingCount(prayerName: entry.key, count: count);
      }
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      backgroundColor: tokens.cardBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      title: Text(
        'Edit Initial Balance',
        style: textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w800,
          color: tokens.textPrimary,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Set the total number of missed prayers you had before starting to use this app.',
              style: textTheme.bodySmall?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            ...[
              PrayerName.fajr,
              PrayerName.dhuhr,
              PrayerName.asr,
              PrayerName.maghrib,
              PrayerName.isha,
            ].map((prayer) {
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        _localizePrayerName(l10n, prayer),
                        style: textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _controllers[prayer.value],
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            borderSide: BorderSide(color: tokens.borderColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            borderSide: BorderSide(color: tokens.borderColor),
                          ),
                        ),
                        style: textTheme.bodyMedium?.copyWith(
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel, style: TextStyle(color: tokens.textSecondary)),
        ),
        FilledButton(
          onPressed: _save,
          style: FilledButton.styleFrom(backgroundColor: tokens.primaryAccent),
          child: Text(l10n.save),
        ),
      ],
    );
  }

  String _localizePrayerName(AppLocalizations l10n, PrayerName prayer) {
    switch (prayer) {
      case PrayerName.fajr:
        return l10n.fajr;
      case PrayerName.dhuhr:
        return l10n.dhuhr;
      case PrayerName.asr:
        return l10n.asr;
      case PrayerName.maghrib:
        return l10n.maghrib;
      case PrayerName.isha:
        return l10n.isha;
      default:
        return prayer.value;
    }
  }
}
