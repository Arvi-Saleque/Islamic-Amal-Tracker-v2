import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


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
      onRefresh: () async {
        await ref.read(appSyncServiceProvider).requestSync();
            ref.invalidate(reportsSummaryProvider);
      },
      children: [
        PremiumScreenHeader(
          title: l10n.quickReport,
          subtitle: l10n.quickReportSubtitle,
          icon: Icons.insights_rounded,
          accent: tokens.reportsAccent,
        ),
        const SizedBox(height: AppSpacing.md),
        summary.when(
          data: (report) => ReportsDashboard(summary: report),
          error: (error, _) => PremiumErrorCard(message: error.toString()),
          loading: () => PremiumLoadingCard(accentColor: tokens.reportsAccent),
        ),
      ],
    );
  }
}
