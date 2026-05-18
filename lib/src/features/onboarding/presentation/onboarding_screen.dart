import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/premium_widgets.dart';
import '../../prayer/presentation/prayer_time_settings_panel.dart';
import '../data/onboarding_repository.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final pages = [
      _OnboardingPageData(
        icon: Icons.auto_awesome_rounded,
        title: l10n.onboardingWelcomeTitle,
        description: l10n.onboardingWelcomeDescription,
        accent: tokens.primaryAccent,
      ),
      _OnboardingPageData(
        icon: Icons.lock_outline_rounded,
        title: l10n.onboardingPrivateTitle,
        description: l10n.onboardingPrivateDescription,
        accent: tokens.reflectionAccent,
      ),
      _OnboardingPageData(
        icon: Icons.location_on_outlined,
        title: l10n.onboardingPrayerTimesTitle,
        description: l10n.onboardingPrayerTimesDescription,
        accent: tokens.prayerAccent,
      ),
      _OnboardingPageData(
        icon: Icons.checklist_rounded,
        title: l10n.onboardingReadyTitle,
        description: l10n.onboardingReadyDescription,
        accent: tokens.amalAccent,
      ),
    ];
    final isLastPage = _currentPage == pages.length - 1;

    return PremiumPageScaffold(
      bottomPadding: AppSpacing.xl,
      child: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: pages.length,
              onPageChanged: (index) {
                setState(() => _currentPage = index);
              },
              itemBuilder: (context, index) {
                return _OnboardingPage(data: pages[index]);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _OnboardingDots(
            count: pages.length,
            selectedIndex: _currentPage,
            accent: pages[_currentPage].accent,
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (_currentPage == 2)
                PremiumPillButton(
                  label: l10n.onboardingSetLocation,
                  leadingIcon: Icons.my_location_rounded,
                  accentColor: tokens.prayerAccent,
                  onPressed: _showPrayerSettings,
                ),
              PremiumPillButton(
                label: isLastPage
                    ? l10n.onboardingStartTracking
                    : l10n.onboardingNext,
                trailingIcon: isLastPage
                    ? Icons.check_rounded
                    : Icons.arrow_forward_rounded,
                accentColor: pages[_currentPage].accent,
                onPressed: isLastPage ? _completeOnboarding : _nextPage,
              ),
              if (!isLastPage)
                TextButton(
                  onPressed: _completeOnboarding,
                  child: Text(l10n.onboardingSkipForNow),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _nextPage() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _completeOnboarding() {
    return ref.read(onboardingRepositoryProvider).setCompleted(true);
  }

  void _showPrayerSettings() {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.cardBackground.withValues(alpha: 0),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.86,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, controller) {
            return PremiumBottomSheet(
              controller: controller,
              title: l10n.prayerTimeSettingsTitle,
              subtitle: l10n.onboardingLocationSheetSubtitle,
              children: const [PrayerTimeSettingsPanel()],
            );
          },
        );
      },
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.data});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: PremiumCard(
        accent: data.accent,
        glow: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PremiumRoundIconBadge(
              icon: data.icon,
              accent: data.accent,
              size: AppIconSizes.summary,
              iconSize: AppIconSizes.lg,
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              data.title,
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              data.description,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
                height: AppLineHeights.relaxed,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingDots extends StatelessWidget {
  const _OnboardingDots({
    required this.count,
    required this.selectedIndex,
    required this.accent,
  });

  final int count;
  final int selectedIndex;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var index = 0; index < count; index++) ...[
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: selectedIndex == index ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: selectedIndex == index ? accent : tokens.dividerColor,
              borderRadius: BorderRadius.circular(tokens.pillRadius),
            ),
          ),
          if (index < count - 1) const SizedBox(width: AppSpacing.xs),
        ],
      ],
    );
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.icon,
    required this.title,
    required this.description,
    required this.accent,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color accent;
}
