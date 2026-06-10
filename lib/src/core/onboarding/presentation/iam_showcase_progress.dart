import 'package:flutter/material.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import 'iam_showcase_theme.dart';

/// Renders the step progress indicator (e.g. "1 of 4" + linear bar).
class IamShowcaseProgress extends StatelessWidget {
  const IamShowcaseProgress({
    super.key,
    required this.currentStep,
    required this.totalSteps,
  });

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    if (totalSteps <= 1) return const SizedBox.shrink();

    final progress = currentStep / totalSteps;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          AppLocalizations.of(
            context,
          ).showcaseProgressLabel(currentStep, totalSteps),
          style: IamShowcaseTheme.progressTextStyle(context),
        ),
        const SizedBox(height: AppSpacing.xs),
        LinearProgressIndicator(
          value: progress,
          backgroundColor: IamShowcaseTheme.progressTrackColor(context),
          valueColor: AlwaysStoppedAnimation<Color>(
            IamShowcaseTheme.progressValueColor(context),
          ),
          minHeight: 4,
          borderRadius: BorderRadius.circular(2),
        ),
      ],
    );
  }
}
