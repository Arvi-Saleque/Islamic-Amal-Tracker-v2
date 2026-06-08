import 'package:flutter/material.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';

/// Renders the bottom action row for the tooltip.
class IamShowcaseActions extends StatelessWidget {
  const IamShowcaseActions({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.onSkip,
    required this.onComplete,
    required this.onNext,
    required this.onPrevious,
  });

  final int currentStep;
  final int totalSteps;
  final VoidCallback onSkip;
  final VoidCallback onComplete;
  final VoidCallback onNext;
  final VoidCallback onPrevious;

  @override
  Widget build(BuildContext context) {
    final isFirst = currentStep == 1;
    final isLast = currentStep == totalSteps;
    final l10n = AppLocalizations.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        TextButton(
          onPressed: onSkip,
          child: Text(l10n.showcaseSkip),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isFirst)
              TextButton(
                onPressed: onPrevious,
                child: Text(l10n.showcasePrevious),
              ),
            if (!isFirst) const SizedBox(width: AppSpacing.xs),
            FilledButton(
              onPressed: isLast ? onComplete : onNext,
              child: Text(isLast ? l10n.showcaseDone : l10n.showcaseNext),
            ),
          ],
        ),
      ],
    );
  }
}
