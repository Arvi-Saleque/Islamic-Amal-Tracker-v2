import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';
import '../../data/kaza_repository.dart';
import '../kaza_showcase.dart';
import 'kaza_calendar.dart';
import 'kaza_daily_details_card.dart';
import 'kaza_older_balance_card.dart';
import 'kaza_top_summary.dart';

class KazaBody extends ConsumerStatefulWidget {
  const KazaBody({required this.data, required this.selectedDate, super.key});

  final KazaDashboardData data;
  final DateTime selectedDate;

  @override
  ConsumerState<KazaBody> createState() => _KazaBodyState();
}

class _KazaBodyState extends ConsumerState<KazaBody> {
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KazaShowcase.buildTarget(
          context,
          stepIndex: 0,
          child: PremiumScreenHeader(
            title: l10n.kazaManager,
            subtitle: l10n.kazaManagerSubtitle,
            accent: tokens.prayerAccent,
            leading: PremiumSquareIconButton(
              icon: Icons.arrow_back_ios_new_rounded,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.of(context).pop(),
              color: tokens.prayerAccent,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        // Segmented Tabs
        KazaShowcase.buildTarget(
          context,
          stepIndex: 1,
          child: Container(
            decoration: BoxDecoration(
              color: tokens.cardBackgroundSoft,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                _buildTab(
                  title: l10n.kazaRecentKazas,
                  isSelected: _selectedTabIndex == 0,
                  onTap: () => setState(() => _selectedTabIndex = 0),
                ),
                _buildTab(
                  title: l10n.kazaLifetimeBacklogTab,
                  isSelected: _selectedTabIndex == 1,
                  onTap: () => setState(() => _selectedTabIndex = 1),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        if (_selectedTabIndex == 0) ...[
          KazaShowcase.buildTarget(
            context,
            stepIndex: 2,
            child: KazaTopSummary(
              data: widget.data,
              selectedDate: widget.selectedDate,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          KazaShowcase.buildTarget(
            context,
            stepIndex: 3,
            child: KazaCalendar(
              data: widget.data,
              selectedDate: widget.selectedDate,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          KazaDailyDetailsCard(
            selectedDate: widget.selectedDate,
            logs: widget.data.selectedDateLogs,
          ),
          const SizedBox(height: AppSpacing.xl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: tokens.cardBackgroundSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: tokens.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    l10n.kazaCalendarInfo,
                    style: textTheme.bodySmall?.copyWith(
                      color: tokens.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          KazaOlderBalanceCard(
            data: widget.data,
            selectedDate: widget.selectedDate,
          ),
        ],

        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _buildTab({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? tokens.cardBackground : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.md),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: tokens.shadowColor.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.labelLarge?.copyWith(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: isSelected ? tokens.textPrimary : tokens.textSecondary,
                ),
              ),
              if (isSelected)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  width: 32,
                  height: 3,
                  decoration: BoxDecoration(
                    color: tokens.prayerAccent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
