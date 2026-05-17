import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../shared/widgets/premium_widgets.dart';

class OptionalPrayerSegment<T> extends StatelessWidget {
  const OptionalPrayerSegment({
    required this.title,
    required this.value,
    required this.prayedValue,
    required this.missedValue,
    required this.notMarkedValue,
    required this.onChanged,
    required this.labelFor,
    super.key,
  });

  final String title;
  final T value;
  final T prayedValue;
  final T missedValue;
  final T notMarkedValue;
  final ValueChanged<T> onChanged;
  final String Function(T value) labelFor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(
            color: colorScheme.onSurface,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        PremiumSegmentedControl<T>(
          value: value,
          accent: tokens.prayer,
          options: [
            PremiumSegmentedOption(
              value: prayedValue,
              label: labelFor(prayedValue),
            ),
            PremiumSegmentedOption(
              value: missedValue,
              label: labelFor(missedValue),
              accent: Theme.of(context).colorScheme.error,
            ),
            PremiumSegmentedOption(
              value: notMarkedValue,
              label: labelFor(notMarkedValue),
              accent: tokens.warning,
            ),
          ],
          onChanged: onChanged,
        ),
      ],
    );
  }
}
