import 'package:flutter/material.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import 'iam_showcase_actions.dart';
import 'iam_showcase_progress.dart';
import 'iam_showcase_theme.dart';

/// The custom premium tooltip card displayed during a showcase tour.
class IamShowcaseTooltip extends StatelessWidget {
  const IamShowcaseTooltip({
    super.key,
    required this.title,
    required this.description,
    required this.currentStep,
    required this.totalSteps,
    required this.onSkip,
    required this.onComplete,
    required this.onNext,
    required this.onPrevious,
  });

  final String title;
  final String description;
  final int currentStep;
  final int totalSteps;
  final VoidCallback onSkip;
  final VoidCallback onComplete;
  final VoidCallback onNext;
  final VoidCallback onPrevious;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 340, minWidth: 280),
      decoration: BoxDecoration(
        color: IamShowcaseTheme.tooltipBackgroundColor(context),
        borderRadius: BorderRadius.circular(IamShowcaseTheme.tooltipBorderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: IamShowcaseTheme.tooltipPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: IamShowcaseTheme.titleStyle(context),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                tooltip: AppLocalizations.of(context).showcaseClose,
                onPressed: () {
                  onSkip();
                },
                constraints: const BoxConstraints(),
                padding: EdgeInsets.zero,
                color: context.tokens.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            description,
            style: IamShowcaseTheme.descriptionStyle(context),
          ),
          const SizedBox(height: AppSpacing.md),
          IamShowcaseProgress(
            currentStep: currentStep,
            totalSteps: totalSteps,
          ),
          const SizedBox(height: AppSpacing.md),
          IamShowcaseActions(
            currentStep: currentStep,
            totalSteps: totalSteps,
            onSkip: onSkip,
            onComplete: onComplete,
            onNext: onNext,
            onPrevious: onPrevious,
          ),
        ],
      ),
    );
  }
}
