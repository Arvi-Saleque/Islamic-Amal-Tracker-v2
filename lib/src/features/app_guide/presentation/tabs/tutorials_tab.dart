import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../application/app_guide_providers.dart';
import '../../data/app_guide_repository.dart';
import '../../domain/feature_guide.dart';
import '../../../prayer/presentation/kaza_screen.dart';
import '../../../prayer/presentation/screens/kaza_monthly_summary_screen.dart';
import '../../../tracker/presentation/reflection/reflection_screen.dart';
import '../app_guide_showcase.dart';

class TutorialsTab extends ConsumerStatefulWidget {
  const TutorialsTab({super.key, this.onPreviousTab});

  final VoidCallback? onPreviousTab;

  @override
  ConsumerState<TutorialsTab> createState() => _TutorialsTabState();
}

class _TutorialsTabState extends ConsumerState<TutorialsTab> {
  String? _selectedFilterId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = context.tokens;
    final tutorials = ref.watch(appGuideRepositoryProvider).getTutorials(l10n);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppSpacing.md),
          ...tutorials.asMap().entries.map((entry) {
            final isFirst = entry.key == 0;
            final t = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _buildTutorialCard(context, ref, t, tokens, l10n, isFirst: isFirst),
            );
          }),
        ],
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
                    child: _buildThumbnail(tokens),
                  )
                : _buildThumbnail(tokens),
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
                                    targetId: AppGuideShowcaseTargetId.interactiveReplay,
                                    onPrevious: widget.onPreviousTab,
                                    child: _buildReplayButton(context, ref, tutorial, tokens, l10n),
                                  )
                                : _buildReplayButton(context, ref, tutorial, tokens, l10n),
                          ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () {
                              launchUrl(
                                Uri.parse(
                                  'https://www.youtube.com/watch?v=jturW5IPKtg',
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.play_arrow_rounded,
                              size: 14,
                            ),
                            label: Text(
                              l10n.appGuideWatchVideo,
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

  Widget _buildThumbnail(AppThemeTokens tokens) {
    return InkWell(
      onTap: () {
        launchUrl(
          Uri.parse('https://www.youtube.com/watch?v=jturW5IPKtg'),
        );
      },
      child: SizedBox(
        width: 120,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              'https://img.youtube.com/vi/jturW5IPKtg/hqdefault.jpg',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: tokens.textMuted.withValues(alpha: 0.1),
                  child: Center(
                    child: Icon(
                      Icons.play_circle_fill_rounded,
                      size: 48,
                      color: tokens.textSecondary.withValues(
                        alpha: 0.5,
                      ),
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
      onPressed: () => _triggerShowcase(
        context,
        ref,
        tutorial.showcaseTourId!,
        l10n,
      ),
      icon: const Icon(
        Icons.phone_android_rounded,
        size: 14,
      ),
      label: Text(
        l10n.appGuideViewInApp,
        style: const TextStyle(fontSize: 11),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: tokens.primaryAccent,
        side: BorderSide(
          color: tokens.primaryAccent.withValues(
            alpha: 0.5,
          ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 0,
        ),
        minimumSize: const Size(0, 32),
      ),
    );
  }

  Future<void> _triggerShowcase(
    BuildContext context,
    WidgetRef ref,
    ShowcaseTourId tourId,
    AppLocalizations l10n,
  ) async {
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

      switch (tourId) {
        case ShowcaseTourId.home:
          context.go('/');
          break;
        case ShowcaseTourId.prayer:
          context.go('/prayer');
          break;
        case ShowcaseTourId.kaza:
        case ShowcaseTourId.kazaLifetime:
          Navigator.of(
            context,
          ).push(MaterialPageRoute<void>(builder: (_) => const KazaScreen()));
          break;
        case ShowcaseTourId.kazaMonthlySummary:
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  KazaMonthlySummaryScreen(initialDate: DateTime.now()),
            ),
          );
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
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ReflectionScreen(),
            ),
          );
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
      }
    }
  }
}
