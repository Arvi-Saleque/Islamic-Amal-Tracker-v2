import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/onboarding/application/showcase_tour_providers.dart';
import '../../../../core/onboarding/domain/showcase_tour_id.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../application/app_guide_providers.dart';
import '../../data/app_guide_repository.dart';
import '../../domain/feature_guide.dart';

class TutorialsTab extends ConsumerStatefulWidget {
  const TutorialsTab({super.key});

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

    final filters = [
      {'id': 'all', 'label': l10n.appGuideFilterAll},
      {'id': 'home', 'label': l10n.appGuideFilterStart},
      {'id': 'prayer', 'label': l10n.appGuideFilterPrayer},
      {'id': 'amal', 'label': l10n.appGuideFilterAmal},
      {'id': 'reminders', 'label': l10n.appGuideFilterReminders},
      {'id': 'more', 'label': l10n.appGuideFilterMore},
    ];

    _selectedFilterId ??= 'all';

    final filteredTutorials = tutorials.where((t) {
      if (_selectedFilterId == 'all') return true;
      if (_selectedFilterId == 'home' && t.categoryId == 'home') return true;
      if (_selectedFilterId == 'prayer' && t.categoryId == 'prayer') return true;
      if (_selectedFilterId == 'amal' && t.categoryId == 'amal') return true;
      if (_selectedFilterId == 'reminders' && t.categoryId == 'reminders') return true;
      if (_selectedFilterId == 'more' &&
          !['home', 'prayer', 'amal', 'reminders'].contains(t.categoryId)) return true;
      return false;
    }).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: filters.map((f) {
                final id = f['id']!;
                final label = f['label']!;
                final isSelected = _selectedFilterId == id;
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _selectedFilterId = id;
                        });
                      }
                    },
                    selectedColor: tokens.primaryAccent.withValues(alpha: 0.2),
                    backgroundColor: tokens.cardBackground,
                    labelStyle: TextStyle(
                      color: isSelected ? tokens.primaryAccent : tokens.textSecondary,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    side: BorderSide(
                      color: isSelected ? tokens.primaryAccent : tokens.borderColor,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ...filteredTutorials.map((t) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _buildTutorialCard(context, ref, t, tokens, l10n),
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
    AppLocalizations l10n,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 120,
            height: 120,
            color: tokens.textMuted.withValues(alpha: 0.1),
            child: Icon(
              Icons.play_circle_fill_rounded,
              size: 48,
              color: tokens.textSecondary.withValues(alpha: 0.5),
            ),
          ),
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
                      if (tutorial.isNew) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: tokens.dangerColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            l10n.appGuideBadgeNew,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: tokens.dangerColor,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.appGuideDurationStr(tutorial.durationStr),
                    style: TextStyle(
                      fontSize: 11,
                      color: tokens.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      if (tutorial.showcaseTourId != null)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _triggerShowcase(context, ref, tutorial.showcaseTourId!, l10n),
                            icon: const Icon(Icons.phone_android_rounded, size: 14),
                            label: Text(l10n.appGuideViewInApp, style: const TextStyle(fontSize: 11)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: tokens.primaryAccent,
                              side: BorderSide(color: tokens.primaryAccent.withValues(alpha: 0.5)),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                              minimumSize: const Size(0, 32),
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n.appGuideComingSoon)),
                            );
                          },
                          icon: const Icon(Icons.play_arrow_rounded, size: 14),
                          label: Text(l10n.appGuideWatchVideo, style: const TextStyle(fontSize: 11)),
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.primaryAccent,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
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
    );
  }

  Future<void> _triggerShowcase(BuildContext context, WidgetRef ref, ShowcaseTourId tourId, AppLocalizations l10n) async {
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
        case ShowcaseTourId.stats:
          context.go('/stats');
          break;
        case ShowcaseTourId.settings:
          context.go('/settings');
          break;
      }
    }
  }
}
