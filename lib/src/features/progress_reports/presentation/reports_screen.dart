import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/reports_providers.dart';
import 'widgets/reports_dashboard.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(reportsSummaryProvider);

    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      children: [
        PremiumScreenHeader(
          title: l10n.quickReport,
          subtitle: l10n.quickReportSubtitle,
          icon: Icons.insights_rounded,
          accent: tokens.reportsAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton.tonalIcon(
          onPressed: () => context.go('/stats'),
          icon: const Icon(Icons.analytics_rounded, size: 18),
          label: Text(l10n.viewDetailsStats),
          style: FilledButton.styleFrom(
            backgroundColor: tokens.reportsAccent.withValues(alpha: 0.12),
            foregroundColor: tokens.reportsAccent,
            minimumSize: const Size.fromHeight(48),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        summary.when(
          data: (report) => ReportsDashboard(summary: report),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () => PremiumLoadingCard(accentColor: tokens.reportsAccent),
        ),
      ],
    );
  }
}
