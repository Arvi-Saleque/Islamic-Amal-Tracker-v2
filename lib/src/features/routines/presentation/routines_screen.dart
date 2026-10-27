import 'dart:convert';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/core/sync/application/app_sync_service.dart';
import 'package:flutter/material.dart';
import 'providers/routine_items_provider.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_time_formatter.dart';
import '../../../shared/widgets/premium_widgets.dart';
import 'providers/routine_progress_provider.dart';
import 'widgets/routine_body.dart';
import 'widgets/routine_helpers.dart';

import '../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../core/onboarding/domain/showcase_tour_id.dart';
import 'routine_showcase.dart';
export 'models/routine_slot_pick_result.dart';
export 'sheets/routine_slot_picker_dialog.dart';
export 'widgets/routine_helpers.dart';

class RoutinesScreen extends ConsumerStatefulWidget {
  const RoutinesScreen({super.key});

  @override
  ConsumerState<RoutinesScreen> createState() => _RoutinesScreenState();
}

class _RoutinesScreenState extends ConsumerState<RoutinesScreen> {
  bool _showcaseStarted = false;

  void _tryStartShowcase() {
    if (_showcaseStarted || !mounted) return;

    final routineProgress = ref.read(routineProgressProvider);
    bool hasAmal = false;
    bool hasDhikr = false;
    bool hasReading = false;
    bool hasDua = false;

    if (routineProgress.hasValue && routineProgress.value != null) {
      final summaryMap = routineProgress.value!;
      final firstSlot = RoutineSlot.values.firstWhere(
        (slot) =>
            summaryMap.containsKey(slot) && summaryMap[slot]!.items.isNotEmpty,
        orElse: () => RoutineSlot.values.first,
      );
      final slotSummary = summaryMap[firstSlot];
      if (slotSummary != null) {
        bool isDua(TrackerItem item) {
          final metaRaw = item.metadataJson;
          if (metaRaw == null || metaRaw.isEmpty) return false;
          try {
            final meta = jsonDecode(metaRaw);
            return meta['source'] == 'dua';
          } catch (_) {
            return false;
          }
        }

        for (final progress in slotSummary.items) {
          final item = progress.item;
          final sec = item.section.toLowerCase().trim();
          final isD = isDua(item);
          if ((sec == 'daily_amal' || sec == 'amal' || sec == 'dailyamal') &&
              !isD) {
            hasAmal = true;
          } else if (sec == 'dhikr') {
            hasDhikr = true;
          } else if (sec == 'reading') {
            hasReading = true;
          } else if (isD) {
            hasDua = true;
          }
        }
      }
    }

    _showcaseStarted = true;

    final tourController = ref.read(showcaseTourControllerProvider);
    final pendingReplay = ref.read(pendingShowcaseReplayProvider);
    final config = RoutineShowcase.config(
      context,
      hasAmal: hasAmal,
      hasDhikr: hasDhikr,
      hasReading: hasReading,
      hasDua: hasDua,
    );

    if (pendingReplay == ShowcaseTourId.routine) {
      ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(null);
      tourController.startTour(context, config, force: true);
    } else {
      tourController.startTourIfNeeded(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(routineProgressProvider, (previous, next) {
      if (next.hasValue && !next.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _tryStartShowcase(),
        );
      }
    });

    ref.listen<ShowcaseTourId?>(pendingShowcaseReplayProvider, (_, next) {
      if (next == ShowcaseTourId.routine) {
        _showcaseStarted = false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _tryStartShowcase();
        });
      }
    });

    final routineProgress = ref.watch(routineProgressProvider);
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return PremiumPageScaffold(
      onRefresh: () async {
        await ref.read(appSyncServiceProvider).requestSync();
        ref.invalidate(routineProgressProvider);
        ref.invalidate(routineItemsProvider);
      },
      children: [
        PremiumScreenHeader(
          title: l10n.routines,
          subtitle: l10n.routinesSubtitle,
          icon: Icons.view_timeline_outlined,
          accent: tokens.primaryAccent,
        ),
        const SizedBox(height: AppSpacing.lg),
        routineProgress.when(
          data: (summaryMap) {
            if (!_showcaseStarted) {
              WidgetsBinding.instance.addPostFrameCallback(
                (_) => _tryStartShowcase(),
              );
            }

            final isFriday = DateTime.now().weekday == DateTime.friday;
            // An item in several routines counts once (audit A5).
            final totals = overallRoutineTotals(
              summaryMap.entries
                  .where(
                    (entry) => entry.key != RoutineSlot.friday || isFriday,
                  )
                  .map((entry) => entry.value),
            );
            final totalItems = totals.total;
            final totalCompleted = totals.completed;
            final overallProgress = totalItems > 0
                ? (totalCompleted / totalItems)
                : 0.0;

            bool hasAmal = false;
            bool hasDhikr = false;
            bool hasReading = false;
            bool hasDua = false;

            final firstSlot = RoutineSlot.values.firstWhere(
              (slot) =>
                  summaryMap.containsKey(slot) &&
                  summaryMap[slot]!.items.isNotEmpty,
              orElse: () => RoutineSlot.values.first,
            );
            final slotSummary = summaryMap[firstSlot];
            if (slotSummary != null) {
              bool isDua(TrackerItem item) {
                final metaRaw = item.metadataJson;
                if (metaRaw == null || metaRaw.isEmpty) return false;
                try {
                  final meta = jsonDecode(metaRaw);
                  return meta['source'] == 'dua';
                } catch (_) {
                  return false;
                }
              }

              for (final progress in slotSummary.items) {
                final item = progress.item;
                final sec = item.section.toLowerCase().trim();
                final isD = isDua(item);
                if ((sec == 'daily_amal' ||
                        sec == 'amal' ||
                        sec == 'dailyamal') &&
                    !isD) {
                  hasAmal = true;
                } else if (sec == 'dhikr') {
                  hasDhikr = true;
                } else if (sec == 'reading') {
                  hasReading = true;
                } else if (isD) {
                  hasDua = true;
                }
              }
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RoutineShowcase.buildTarget(
                  context,
                  key: RoutineShowcase.summaryKey,
                  hasAmal: hasAmal,
                  hasDhikr: hasDhikr,
                  hasReading: hasReading,
                  hasDua: hasDua,
                  child: totalItems == 0
                      ? PremiumEmptyState(
                          icon: Icons.view_timeline_outlined,
                          title: l10n.noRoutinesYet,
                          body: l10n.noRoutinesDescription,
                          accentColor: tokens.primaryAccent,
                        )
                      : _RoutineSummaryCard(
                          completed: totalCompleted,
                          total: totalItems,
                          progress: overallProgress,
                        ),
                ),
                SizedBox(
                  height: totalItems == 0 ? AppSpacing.xxl : AppSpacing.xl,
                ),
                RoutineBody(summaryMap: summaryMap),
              ],
            );
          },
          loading: () => PremiumLoadingCard(accentColor: tokens.primaryAccent),
          error: (_, _) =>
              PremiumErrorCard(message: l10n.commonSomethingWentWrong),
        ),
      ],
    );
  }
}

class _RoutineSummaryCard extends ConsumerWidget {
  const _RoutineSummaryCard({
    required this.completed,
    required this.total,
    required this.progress,
  });

  final int completed;
  final int total;
  final double progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    final percent = (progress * 100).round();

    return PremiumCard(
      accent: tokens.primaryAccent,
      glow: true,
      child: Stack(
        children: [
          PositionedDirectional(
            top: -16,
            end: -16,
            child: Icon(
              Icons.schedule_rounded,
              color: tokens.primaryAccent.withValues(alpha: 0.08),
              size: AppIconSizes.display,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.todaysRoutine.toUpperCase(),
                style: textTheme.labelMedium?.copyWith(
                  color: tokens.primaryAccent,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: Text(
                      l10n.routineCompletedCount(
                        AppTimeFormatter.localizeDigits(
                          completed.toString(),
                          l10n.localeName,
                        ),
                        AppTimeFormatter.localizeDigits(
                          total.toString(),
                          l10n.localeName,
                        ),
                      ),
                      style: textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    AppTimeFormatter.localizeDigits(
                      '$percent%',
                      l10n.localeName,
                    ),
                    style: textTheme.displaySmall?.copyWith(
                      color: tokens.primaryAccent,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              PremiumProgressBar(
                progress: progress,
                color: tokens.primaryAccent,
                height: 8,
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Icon(
                    Icons.star_outline_rounded,
                    color: tokens.primaryAccent.withValues(alpha: 0.8),
                    size: AppIconSizes.sm,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      l10n.routineFocusSubtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
