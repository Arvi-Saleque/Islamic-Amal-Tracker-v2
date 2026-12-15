import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/utils/app_date_utils.dart';
import '../../../prayer/presentation/kaza_screen.dart';
import '../../data/home_recommendation_event_repository.dart';
import '../providers/home_smart_context_provider.dart';
import '../smart/home_smart_action.dart';
import '../smart/home_smart_context.dart';
import '../smart/home_smart_rule_engine.dart';

class HomeContinueTodayCard extends ConsumerStatefulWidget {
  const HomeContinueTodayCard({super.key});

  @override
  ConsumerState<HomeContinueTodayCard> createState() =>
      _HomeContinueTodayCardState();
}

class _HomeContinueTodayCardState extends ConsumerState<HomeContinueTodayCard> {
  String? _lastLoggedFingerprint;
  String? _currentEventId;
  Future<String?>? _currentEventFuture;

  void _logRecommendationShown(
    HomeSmartAction action,
    HomeSmartContext context,
  ) {
    if (action.recommendationType == null || action.reasonCode == null) return;

    final todayStr = AppDateUtils.dateOnly(context.now).toIso8601String();
    final fingerprint =
        '${action.recommendationType!.value}_${action.reasonCode!.value}_${action.targetType?.value}_${action.targetId}_$todayStr';

    if (_lastLoggedFingerprint == fingerprint) return;

    _lastLoggedFingerprint = fingerprint;
    _currentEventId = null;
    _currentEventFuture = null;

    final future = ref
        .read(homeRecommendationEventRepositoryProvider)
        .recordShownOnce(
          recommendationType: action.recommendationType!,
          reasonCode: action.reasonCode!,
          targetType: action.targetType,
          targetId: action.targetId,
          targetTitleSnapshot: action.targetTitleSnapshot ?? action.title,
          destination: action.destination.name,
          shownAt: DateTime.now(),
          shownDate: context.now,
        )
        .then((eventId) {
          if (mounted && _lastLoggedFingerprint == fingerprint) {
            _currentEventId = eventId;
          }
          return eventId;
        })
        .catchError((_) => '');
    _currentEventFuture = future;
    // ignore: discarded_futures
    future;
  }

  void _handleTap(HomeSmartAction action) {
    if (_currentEventId != null) {
      ref
          .read(homeRecommendationEventRepositoryProvider)
          .markTapped(_currentEventId!)
          .catchError((_) => false);
    } else if (_currentEventFuture != null) {
      // Await the future to obtain the event ID, then mark tapped.
      _currentEventFuture!.then((eventId) {
        if (eventId != null && eventId.isNotEmpty) {
          ref
              .read(homeRecommendationEventRepositoryProvider)
              .markTapped(eventId)
              .catchError((_) => false);
        }
      });
    }
    _openAction(context, action.destination);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final smartContextAsync = ref.watch(homeSmartContextProvider);
    if (smartContextAsync.isLoading) {
      return _SmartStatusCard(
        title: l10n.homeSmartLoadingTitle,
        subtitle: l10n.homeSmartLoadingSubtitle,
        isLoading: true,
      );
    }
    if (smartContextAsync.hasError) {
      return _SmartStatusCard(
        title: l10n.homeSmartErrorTitle,
        subtitle: l10n.homeSmartErrorSubtitle,
      );
    }
    final smartContext = smartContextAsync.requireValue;
    final action = HomeSmartRuleEngine().resolve(smartContext);
    final accent = _actionAccent(tokens, action.destination);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _logRecommendationShown(action, smartContext);
      }
    });

    return Material(
      color: tokens.cardBackground.withValues(alpha: 0),
      child: InkWell(
        onTap: () => _handleTap(action),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tokens.homeContinueCardBackground,
                tokens.elevatedCardBackground,
              ],
            ),
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: accent.withValues(alpha: 0.32)),
            boxShadow: context.lightShadows([
              BoxShadow(
                color: tokens.shadowColor.withValues(alpha: 0.1),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ]),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: -34,
                child: _DecorativeHalo(accent: accent),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ActionIcon(icon: action.icon, accent: accent),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.homeSmartGuidanceTitle.toUpperCase(),
                            style: TextStyle(
                              color: accent,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            action.subtitle,
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 15.5,
                              height: AppLineHeights.compact,
                              letterSpacing: -0.1,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            action.title,
                            style: TextStyle(
                              color: tokens.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              height: AppLineHeights.normal,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _ReasonLine(reason: action.reason, accent: accent),
                          const SizedBox(height: AppSpacing.sm),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: _ActionChip(
                              label: action.ctaLabel,
                              accent: accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SmartStatusCard extends StatelessWidget {
  const _SmartStatusCard({
    required this.title,
    required this.subtitle,
    this.isLoading = false,
  });

  final String title;
  final String subtitle;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final accent = isLoading ? tokens.primaryAccent : tokens.warningColor;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.homeContinueCardBackground,
            tokens.elevatedCardBackground,
          ],
        ),
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: tokens.shadowColor.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ]),
      ),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(color: accent.withValues(alpha: 0.2)),
            ),
            alignment: Alignment.center,
            child: isLoading
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: accent,
                      strokeWidth: 2,
                    ),
                  )
                : Icon(Icons.info_outline_rounded, color: accent, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.homeSmartGuidanceTitle.toUpperCase(),
                  style: TextStyle(
                    color: accent,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    letterSpacing: 0.75,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    height: AppLineHeights.compact,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: TextStyle(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    height: AppLineHeights.normal,
                  ),
                ),
                if (isLoading) ...[
                  const SizedBox(height: AppSpacing.sm),
                  const _LoadingSkeleton(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Row(
      children: [
        _SkeletonBar(width: 64, color: tokens.primaryAccent),
        const SizedBox(width: AppSpacing.xs),
        _SkeletonBar(width: 42, color: tokens.homeProgressAccent),
      ],
    );
  }
}

class _SkeletonBar extends StatelessWidget {
  const _SkeletonBar({required this.width, required this.color});

  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 4,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    );
  }
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon({required this.icon, required this.accent});

  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        shape: BoxShape.circle,
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: accent, size: 18),
    );
  }
}

class _ReasonLine extends StatelessWidget {
  const _ReasonLine({required this.reason, required this.accent});

  final String reason;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(Icons.auto_awesome_outlined, color: accent, size: 13),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${l10n.homeSmartWhyThisSuggestion}: ',
                  style: TextStyle(color: accent, fontWeight: FontWeight.w700),
                ),
                TextSpan(text: reason),
              ],
            ),
            style: TextStyle(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
              height: AppLineHeights.normal,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({required this.label, required this.accent});

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: accent,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        boxShadow: context.lightShadows([
          BoxShadow(
            color: accent.withValues(alpha: 0.2),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ]),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: tokens.textInverse,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.arrow_forward_rounded,
            color: tokens.textInverse,
            size: 14,
          ),
        ],
      ),
    );
  }
}

class _DecorativeHalo extends StatelessWidget {
  const _DecorativeHalo({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 86,
      height: 86,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: accent.withValues(alpha: 0.08), width: 12),
      ),
    );
  }
}

Color _actionAccent(
  AppThemeTokens tokens,
  HomeSmartActionDestination destination,
) {
  return switch (destination) {
    HomeSmartActionDestination.prayer => tokens.prayerAccent,
    HomeSmartActionDestination.kaza => tokens.warningColor,
    HomeSmartActionDestination.amal => tokens.amalAccent,
    HomeSmartActionDestination.dhikr => tokens.dhikrAccent,
    HomeSmartActionDestination.stats => tokens.homeProgressAccent,
  };
}

void _openAction(BuildContext context, HomeSmartActionDestination destination) {
  switch (destination) {
    case HomeSmartActionDestination.prayer:
      context.go('/prayer');
    case HomeSmartActionDestination.kaza:
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const KazaScreen()));
    case HomeSmartActionDestination.amal:
      context.go('/amal');
    case HomeSmartActionDestination.dhikr:
      context.go('/dhikr');
    case HomeSmartActionDestination.stats:
      context.go('/stats');
  }
}
