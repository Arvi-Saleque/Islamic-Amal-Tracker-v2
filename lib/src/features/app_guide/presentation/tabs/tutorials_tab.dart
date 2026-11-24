import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:showcaseview/showcaseview.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../data/app_guide_repository.dart';
import '../../domain/feature_guide.dart';
import '../../../prayer/presentation/kaza_screen.dart';
import '../../../prayer/presentation/providers/selected_kaza_date_controller.dart';
import '../../../prayer/presentation/providers/selected_prayer_date_controller.dart';
import '../../../prayer/presentation/screens/kaza_monthly_summary_screen.dart';
import '../../../stats/presentation/stats_screen.dart';
import '../../../tracker/presentation/daily_amal/providers/selected_daily_amal_category_controller.dart';
import '../../../tracker/presentation/daily_amal/providers/selected_daily_amal_date_controller.dart';
import '../../../tracker/presentation/dhikr/providers/pending_dhikr_input_provider.dart';
import '../../../tracker/presentation/dhikr/providers/selected_dhikr_date_controller.dart';
import '../../../tracker/presentation/dhikr/providers/selected_dhikr_item_controller.dart';
import '../../../tracker/presentation/reading/providers/selected_reading_date_controller.dart';
import '../../../tracker/presentation/reflection/reflection_screen.dart';
import '../../../dua/presentation/providers/selected_dua_filter_controller.dart';
import '../app_guide_showcase.dart';
import '../../../../core/utils/app_links.dart';
import '../../../focus/presentation/time_stats_providers.dart';
import '../../../goals/presentation/providers/goals_providers.dart';
import '../../../settings/presentation/locks_hub_page.dart';
import '../../../settings/presentation/settings_detail_pages.dart';
import '../../../strict/presentation/daily_limits_screen.dart';
import '../../../strict/presentation/focus_lock_screen.dart';
import '../../../strict/presentation/salah_lock_screen.dart';
import '../../../strict/presentation/sleep_lock_screen.dart';

class TutorialsTab extends ConsumerStatefulWidget {
  const TutorialsTab({super.key, this.onPreviousTab});

  final VoidCallback? onPreviousTab;

  @override
  ConsumerState<TutorialsTab> createState() => _TutorialsTabState();
}

class _TutorialsTabState extends ConsumerState<TutorialsTab> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final tutorials = ref.watch(appGuideRepositoryProvider).getTutorials(l10n);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.md),
          _buildReplayInstructionHeaderCard(context, ref, tokens, l10n),
          ...tutorials.asMap().entries.map((entry) {
            final isFirst = entry.key == 0;
            final t = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _buildTutorialCard(
                context,
                ref,
                t,
                tokens,
                l10n,
                isFirst: isFirst,
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildReplayInstructionHeaderCard(
    BuildContext context,
    WidgetRef ref,
    AppThemeTokens tokens,
    AppLocalizations l10n,
  ) {
    final isBn = l10n.localeName == 'bn';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Container(
        decoration: BoxDecoration(
          color: tokens.cardBackground,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(
            color: tokens.primaryAccent.withValues(alpha: 0.3),
          ),
          boxShadow: [
            BoxShadow(
              color: tokens.primaryAccent.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: tokens.primaryAccent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: tokens.primaryAccent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    isBn
                        ? 'অ্যাপের পরিচিতি আবার দেখুন'
                        : 'Replay Interactive App Instruction',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              isBn
                  ? 'অ্যাপের সব ফিচার স্ক্রিনে হাতে-কলমে (Step-by-step) দেখার জন্য গাইড ট্যুরটি প্লে/রিপ্লে করুন।'
                  : 'Restart the full step-by-step interactive showcase tour across all features.',
              style: TextStyle(
                fontSize: 12,
                color: tokens.textSecondary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () =>
                    _triggerShowcase(context, ref, ShowcaseTourId.home, l10n),
                icon: const Icon(Icons.play_circle_fill_rounded, size: 16),
                label: Text(
                  isBn
                      ? 'সম্পূর্ণ অ্যাপ গাইড ট্যুর শুরু করুন'
                      : 'Start Full App Showcase Tour',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.primaryAccent,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTutorialCard(
    BuildContext context,
    WidgetRef ref,
    TutorialVideo tutorial,
    AppThemeTokens tokens,
    AppLocalizations l10n, {
    bool isFirst = false,
  }) {
    final tourConfig = AppGuideShowcase.config(context);
    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            isFirst
                ? AppGuideShowcase.buildTarget(
                    config: tourConfig,
                    targetId: AppGuideShowcaseTargetId.videoTutorial,
                    child: _buildThumbnail(tokens, tutorial),
                  )
                : _buildThumbnail(tokens, tutorial),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            tutorial.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: tokens.textPrimary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        if (tutorial.showcaseTourId != null)
                          Expanded(
                            child: isFirst
                                ? AppGuideShowcase.buildTarget(
                                    config: tourConfig,
                                    targetId: AppGuideShowcaseTargetId
                                        .interactiveReplay,
                                    onPrevious: widget.onPreviousTab,
                                    deferNavigationUntilNextFrame:
                                        widget.onPreviousTab != null,
                                    child: _buildReplayButton(
                                      context,
                                      ref,
                                      tutorial,
                                      tokens,
                                      l10n,
                                    ),
                                  )
                                : _buildReplayButton(
                                    context,
                                    ref,
                                    tutorial,
                                    tokens,
                                    l10n,
                                  ),
                          ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            // A tour with no video yet: the web guide.
                            onPressed: tutorial.videoUrl == null
                                ? () => openWebGuide(context)
                                : () =>
                                      launchUrl(Uri.parse(tutorial.videoUrl!)),
                            icon: Icon(
                              tutorial.videoUrl == null
                                  ? Icons.menu_book_rounded
                                  : Icons.play_arrow_rounded,
                              size: 14,
                            ),
                            label: Text(
                              tutorial.videoUrl == null
                                  ? l10n.appGuideReadGuide
                                  : l10n.appGuideWatchVideo,
                              style: const TextStyle(fontSize: 11),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: tokens.primaryAccent,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 0,
                              ),
                              minimumSize: const Size(0, 32),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail(AppThemeTokens tokens, TutorialVideo tutorial) {
    if (tutorial.videoUrl == null) {
      // No video yet: a guide tile that opens the web guide.
      return InkWell(
        onTap: () => openWebGuide(context),
        child: Container(
          width: 120,
          color: tokens.primaryAccent.withValues(alpha: 0.1),
          child: Center(
            child: Icon(
              Icons.menu_book_rounded,
              size: 40,
              color: tokens.primaryAccent,
            ),
          ),
        ),
      );
    }
    final videoUrl =
        tutorial.videoUrl ?? 'https://www.youtube.com/watch?v=Kxksq4ZrDtQ';
    final uri = Uri.parse(videoUrl);
    String videoId = 'Kxksq4ZrDtQ';
    if (uri.queryParameters.containsKey('v')) {
      videoId = uri.queryParameters['v']!;
    } else {
      final segments = uri.pathSegments;
      if (segments.isNotEmpty) {
        videoId = segments.last;
      }
    }
    return InkWell(
      onTap: () {
        launchUrl(Uri.parse(videoUrl));
      },
      child: SizedBox(
        width: 120,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              'https://img.youtube.com/vi/$videoId/hqdefault.jpg',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: tokens.textMuted.withValues(alpha: 0.1),
                  child: Center(
                    child: Icon(
                      Icons.play_circle_fill_rounded,
                      size: 48,
                      color: tokens.textSecondary.withValues(alpha: 0.5),
                    ),
                  ),
                );
              },
            ),
            Center(
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  size: 32,
                  color: Colors.white,
                ),
              ),
            ),
            if (tutorial.timestampLabel != null)
              Positioned(
                bottom: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    tutorial.timestampLabel!,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildReplayButton(
    BuildContext context,
    WidgetRef ref,
    TutorialVideo tutorial,
    AppThemeTokens tokens,
    AppLocalizations l10n,
  ) {
    return OutlinedButton.icon(
      onPressed: () =>
          _triggerShowcase(context, ref, tutorial.showcaseTourId!, l10n),
      icon: const Icon(Icons.phone_android_rounded, size: 14),
      label: Text(l10n.appGuideViewInApp, style: const TextStyle(fontSize: 11)),
      style: OutlinedButton.styleFrom(
        foregroundColor: tokens.primaryAccent,
        side: BorderSide(color: tokens.primaryAccent.withValues(alpha: 0.5)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
        minimumSize: const Size(0, 32),
      ),
    );
  }

  void _resetProviderBackedReplayState(WidgetRef ref, ShowcaseTourId tourId) {
    switch (tourId) {
      case ShowcaseTourId.prayer:
        ref.read(selectedPrayerDateProvider.notifier).today();
        break;
      case ShowcaseTourId.kaza:
      case ShowcaseTourId.kazaLifetime:
        ref.read(selectedKazaDateProvider.notifier).today();
        break;
      case ShowcaseTourId.amal:
        ref.read(selectedDailyAmalDateProvider.notifier).today();
        ref.read(selectedDailyAmalCategoryProvider.notifier).select(null);
        break;
      case ShowcaseTourId.dhikr:
        ref.read(selectedDhikrDateProvider.notifier).today();
        ref.invalidate(selectedDhikrItemIdProvider);
        ref.read(pendingDhikrInputProvider.notifier).set(null);
        break;
      case ShowcaseTourId.reading:
        ref.read(selectedReadingDateProvider.notifier).today();
        break;
      case ShowcaseTourId.dua:
      case ShowcaseTourId.duaBookIndex:
        ref.read(selectedDuaFilterProvider.notifier).select(null);
        break;
      case ShowcaseTourId.stats:
        ref
            .read(selectedStatsModeProvider.notifier)
            .select(StatsViewMode.today);
        ref.read(selectedStatsOwnerProvider.notifier).select(StatsOwner.me);
        ref.read(selectedStatsDateProvider.notifier).select(DateTime.now());
        ref.read(selectedStatsFriendConnectionIdProvider.notifier).select(null);
        break;
      case ShowcaseTourId.routineTime:
        ref.read(timeViewProvider.notifier).setPeriod(TimePeriod.day);
        break;
      case ShowcaseTourId.routineGoals:
      case ShowcaseTourId.dhikrReminders:
      case ShowcaseTourId.locks:
      case ShowcaseTourId.salahLock:
      case ShowcaseTourId.focusLock:
      case ShowcaseTourId.sleepLock:
      case ShowcaseTourId.dailyLimits:
      case ShowcaseTourId.home:
      case ShowcaseTourId.kazaMonthlySummary:
      case ShowcaseTourId.reminders:
      case ShowcaseTourId.routine:
      case ShowcaseTourId.reflection:
      case ShowcaseTourId.reflectionSelfCorrection:
      case ShowcaseTourId.sharing:
      case ShowcaseTourId.settings:
      case ShowcaseTourId.appGuide:
        break;
    }
  }

  Future<void> _triggerShowcase(
    BuildContext context,
    WidgetRef ref,
    ShowcaseTourId tourId,
    AppLocalizations l10n,
  ) async {
    try {
      // Dismiss any active showcase overlay on the current screen first
      // ignore: deprecated_member_use
      ShowCaseWidget.of(context).dismiss();
    } catch (_) {}

    _resetProviderBackedReplayState(ref, tourId);
    await ref.read(showcaseTourControllerProvider).resetTour(tourId);
    ref.read(pendingShowcaseReplayProvider.notifier).queueReplay(tourId);

    if (context.mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.appGuideStartingGuide),
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Pop the detail AppGuideScreen route if it was pushed from Settings or Navigation
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.pop();
      }

      switch (tourId) {
        case ShowcaseTourId.home:
          context.go('/');
          break;
        case ShowcaseTourId.prayer:
          context.go('/prayer');
          break;
        case ShowcaseTourId.kaza:
        case ShowcaseTourId.kazaLifetime:
          context.go('/prayer');
          Future.microtask(() {
            if (context.mounted) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const KazaScreen()),
              );
            }
          });
          break;
        case ShowcaseTourId.kazaMonthlySummary:
          context.go('/prayer');
          Future.microtask(() {
            if (context.mounted) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      KazaMonthlySummaryScreen(initialDate: DateTime.now()),
                ),
              );
            }
          });
          break;
        case ShowcaseTourId.amal:
          context.go('/amal');
          break;
        case ShowcaseTourId.dhikr:
          context.go('/dhikr');
          break;
        case ShowcaseTourId.reading:
          context.go('/reading');
          break;
        case ShowcaseTourId.dua:
          context.go('/dua');
          break;
        case ShowcaseTourId.reminders:
          context.go('/reminders');
          break;
        case ShowcaseTourId.routine:
          context.go('/routines');
          break;
        case ShowcaseTourId.stats:
          context.go('/stats');
          break;
        case ShowcaseTourId.reflection:
        case ShowcaseTourId.reflectionSelfCorrection:
          context.go('/amal');
          Future.microtask(() {
            if (context.mounted) {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ReflectionScreen(),
                ),
              );
            }
          });
          break;
        case ShowcaseTourId.sharing:
          context.go('/friend-sharing');
          break;
        case ShowcaseTourId.settings:
          context.go('/settings');
          break;
        case ShowcaseTourId.appGuide:
          widget.onPreviousTab?.call();
          break;
        case ShowcaseTourId.duaBookIndex:
          context.go('/dua');
          break;
        case ShowcaseTourId.routineGoals:
        case ShowcaseTourId.routineTime:
          ref
              .read(routinePageTabProvider.notifier)
              .show(
                tourId == ShowcaseTourId.routineGoals
                    ? RoutinePageTab.goals
                    : RoutinePageTab.time,
              );
          context.go('/routines');
          break;
        case ShowcaseTourId.dhikrReminders:
        case ShowcaseTourId.locks:
        case ShowcaseTourId.salahLock:
        case ShowcaseTourId.focusLock:
        case ShowcaseTourId.sleepLock:
        case ShowcaseTourId.dailyLimits:
          final Widget page = switch (tourId) {
            ShowcaseTourId.dhikrReminders => const RemindersSettingsPage(),
            ShowcaseTourId.salahLock => const SalahLockScreen(),
            ShowcaseTourId.focusLock => const FocusLockScreen(),
            ShowcaseTourId.sleepLock => const SleepLockScreen(),
            ShowcaseTourId.dailyLimits => const DailyLimitsScreen(),
            _ => const LocksHubPage(),
          };
          context.go('/settings');
          Future.microtask(() {
            if (context.mounted) {
              Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => page));
            }
          });
          break;
      }
    }
  }
}
