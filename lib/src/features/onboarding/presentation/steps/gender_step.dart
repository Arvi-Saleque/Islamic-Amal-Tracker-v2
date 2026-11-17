import 'package:flutter/material.dart';

import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../prayer/domain/prayer_gender.dart';
import '../../../prayer/presentation/widgets/prayer_gender_choices.dart';

/// "আপনি কে?": ভাই / বোন (gender plan, 2026-11-17). The prayer page and
/// the widgets offer what fits; it can be changed later in Profile.
class GenderStep extends StatelessWidget {
  const GenderStep({
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final PrayerGender? selected;
  final ValueChanged<PrayerGender> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.tokens;
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      children: [
        Text(
          l10n.prayerGenderTitle,
          style: textTheme.headlineSmall?.copyWith(
            color: tokens.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          l10n.prayerGenderSubtitle,
          style: textTheme.bodyMedium?.copyWith(
            color: tokens.textSecondary,
            height: AppLineHeights.normal,
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrayerGenderChoices(selected: selected, onSelected: onSelected),
      ],
    );
  }
}
