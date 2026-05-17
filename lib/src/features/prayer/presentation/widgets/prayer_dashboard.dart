import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../kaza_screen.dart';
import '../providers/expanded_prayer_log_controller.dart';
import 'prayer_checklist_title.dart';
import 'prayer_helpers.dart';
import 'prayer_log_card.dart';

class PrayerDashboard extends ConsumerWidget {
  const PrayerDashboard({required this.logs, super.key});

  final List<PrayerLog> logs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selectedLogId = ref.watch(expandedPrayerLogIdProvider);
    final expandedId = effectiveExpandedId(logs, selectedLogId);
    final completeFard = logs.where(isPrayerCompleted).length;
    final kaza = logs.where(isPrayerKaza).length;
    final missed = logs.where(isPrayerMissed).length;
    final jamaat = logs.where(isPrayerInCongregation).length;
    final progress = logs.isEmpty ? 0.0 : completeFard / logs.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPrayerProgressCard(
          context,
          completed: completeFard,
          total: logs.length,
          kaza: kaza,
          missed: missed,
          jamaat: jamaat,
          progress: progress,
        ),
        const SizedBox(height: AppSpacing.xl),
        PrayerChecklistTitle(title: l10n.prayerChecklist),
        const SizedBox(height: AppSpacing.md),
        for (final log in logs) ...[
          PrayerLogCard(
            log: log,
            isExpanded: log.id == expandedId,
            onSelected: () =>
                ref.read(expandedPrayerLogIdProvider.notifier).select(log.id),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

Widget _buildPrayerProgressCard(
  BuildContext context, {
  required int completed,
  required int total,
  required int kaza,
  required int missed,
  required int jamaat,
  required double progress,
}) {
  final l10n = AppLocalizations.of(context);
  final tokens = context.tokens;
  final percent = (progress * 100).round();

  return PremiumProgressCard(
    title: l10n.prayerProgress,
    subtitle: l10n.fardComplete,
    progress: progress,
    icon: Icons.trending_up_rounded,
    accent: tokens.prayer,
    valueLabel: '$percent%',
    heroValue: '$completed',
    heroSuffix: '/$total',
    heroLabel: l10n.completed,
    backgroundIcon: Icons.auto_awesome_rounded,
    metrics: [
      PremiumMetricChip(
        icon: Icons.check_circle_outline_rounded,
        label: l10n.kaza,
        value: '$kaza',
        accent: tokens.prayer,
      ),
      PremiumMetricChip(
        icon: Icons.error_outline_rounded,
        label: l10n.missed,
        value: '$missed',
        accent: Theme.of(context).colorScheme.error,
      ),
      PremiumMetricChip(
        icon: Icons.groups_rounded,
        label: l10n.congregation,
        value: '$jamaat/$completed',
        accent: tokens.warning,
      ),
    ],
    footer: Align(
      alignment: AlignmentDirectional.centerEnd,
      child: TextButton.icon(
        onPressed: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const KazaScreen())),
        icon: Icon(
          Icons.history_edu_rounded,
          size: AppIconSizes.sm,
          color: tokens.prayer,
        ),
        label: Text(
          l10n.kazaManager,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: tokens.prayer,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
  );
}
