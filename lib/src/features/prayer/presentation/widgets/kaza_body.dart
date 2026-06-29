import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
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

  void _checkAndStartLifetimeShowcase() {
    if (_selectedTabIndex == 1) {
      final monthStart = DateTime(
        widget.selectedDate.year,
        widget.selectedDate.month,
      );
      final trackersAsync = ref.read(kazaTrackersProvider);
      final logsAsync = ref.read(kazaLogsForMonthProvider(monthStart));

      if (trackersAsync is AsyncData &&
          !trackersAsync.isLoading &&
          logsAsync is AsyncData &&
          !logsAsync.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _handleLifetimeShowcaseStart();
        });
      }
    }
  }

  void _onTabChanged(int index) {
    setState(() => _selectedTabIndex = index);
    if (index == 1) {
      _checkAndStartLifetimeShowcase();
    }
  }

  void _handleLifetimeShowcaseStart() {
    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final tourController = ref.read(showcaseTourControllerProvider);
    final config = KazaShowcase.configLifetime(context);

    if (pendingReplay == ShowcaseTourId.kazaLifetime) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    final monthStart = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
    );
    ref.listen(
      kazaTrackersProvider,
      (_, _) => _checkAndStartLifetimeShowcase(),
    );

    ref.listen(
      kazaLogsForMonthProvider(monthStart),
      (_, _) => _checkAndStartLifetimeShowcase(),
    );

    // Handle an already-queued Lifetime replay when this screen opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final pendingReplay = ref.read(pendingShowcaseReplayProvider);

      if (pendingReplay == ShowcaseTourId.kazaLifetime &&
          _selectedTabIndex != 1) {
        _onTabChanged(1);
        return;
      }

      _checkAndStartLifetimeShowcase();
    });

    // Handle pending replay for Lifetime Tab
    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (
      previous,
      next,
    ) {
      if (next == ShowcaseTourId.kazaLifetime && _selectedTabIndex != 1) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _onTabChanged(1);
          }
        });
      }
    });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KazaShowcase.buildTarget(
          context,
          stepIndex: 1,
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
        Container(
          decoration: BoxDecoration(
            color: tokens.cardBackgroundSoft,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              KazaShowcase.buildTarget(
                context,
                stepIndex: 2,
                child: _buildTab(
                  title: l10n.kazaRecentKazas,
                  isSelected: _selectedTabIndex == 0,
                  onTap: () => _onTabChanged(0),
                ),
              ),
              KazaShowcase.buildTarget(
                context,
                stepIndex: 3,
                child: _buildTab(
                  title: l10n.kazaLifetimeBacklogTab,
                  isSelected: _selectedTabIndex == 1,
                  onTap: () => _onTabChanged(1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),

        if (_selectedTabIndex == 0) ...[
          KazaShowcase.buildTarget(
            context,
            stepIndex: 4,
            child: KazaTopSummary(
              data: widget.data,
              selectedDate: widget.selectedDate,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          KazaShowcase.buildTarget(
            context,
            stepIndex: 5,
            child: KazaCalendar(
              data: widget.data,
              selectedDate: widget.selectedDate,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          KazaShowcase.buildTarget(
            context,
            stepIndex: 6,
            child: KazaDailyDetailsCard(
              selectedDate: widget.selectedDate,
              logs: widget.data.selectedDateLogs,
            ),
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
