import 'package:flutter/material.dart';

import '../../../core/theme/app_theme_tokens.dart';
import '../../../shared/widgets/layout/app_bottom_sheet.dart';
import '../../quran/presentation/widgets/quran_look.dart';
import '../domain/journey_models.dart';
import 'journey_texts.dart';

/// A sheet over the whole app (above the bottom bar), on the page colour.
Future<T?> showModalBottomSheetSafe<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) => showAppBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  backgroundColor: context.tokens.pageBackground,
  builder: builder,
);

IconData journeyModeIcon(JourneyMode m) => switch (m) {
  JourneyMode.listenAlong => Icons.record_voice_over_rounded,
  JourneyMode.read => Icons.chrome_reader_mode_rounded,
  JourneyMode.listen => Icons.headphones_rounded,
  JourneyMode.readTranslation => Icons.translate_rounded,
};

/// The setup's step dots: done ones filled, the current one long.
class JourneyStepDots extends StatelessWidget {
  const JourneyStepDots({required this.count, required this.index, super.key});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      children: [
        for (var i = 0; i < count; i++)
          Expanded(
            flex: i == index ? 3 : 1,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: i <= index ? tokens.quranAccent : tokens.progressTrack,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
      ],
    );
  }
}

/// One answer of a setup question: icon, title, a line under it, a tick
/// when chosen.
class JourneyChoiceTile extends StatelessWidget {
  const JourneyChoiceTile({
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.badge,
    this.dense = false,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? badge;
  final bool selected;
  final bool dense;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(tokens.cardRadius);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? tokens.quranSoft : tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? tokens.quranAccent : tokens.borderColor,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: dense ? AppSpacing.md : AppSpacing.lg,
            ),
            child: Row(
              children: [
                Container(
                  width: dense ? 40 : 46,
                  height: dense ? 40 : 46,
                  decoration: BoxDecoration(
                    color: selected ? tokens.quranAccent : tokens.quranSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    size: dense ? 22 : 24,
                    color: selected ? tokens.quranOnAccent : tokens.quranInk,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: 2,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (badge != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.quranAccent,
                                borderRadius: BorderRadius.circular(
                                  tokens.pillRadius,
                                ),
                              ),
                              child: Text(
                                badge!,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: tokens.quranOnAccent,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? tokens.quranAccent : tokens.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A big round minutes chip (2, 3, 5, 10, custom).
class JourneyMinuteChip extends StatelessWidget {
  const JourneyMinuteChip({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final radius = BorderRadius.circular(tokens.pillRadius);
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? tokens.quranAccent : tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? tokens.quranAccent : tokens.borderColor,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 88),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: selected ? tokens.quranOnAccent : tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Own minutes, 1 to 30, on a slider.
Future<int?> pickJourneyMinutes(BuildContext context, int current) {
  var value = current.clamp(journeyMinMinutes, journeyMaxMinutes).toDouble();
  final t = JourneyTexts.of(context);
  return showModalBottomSheetSafe<int>(
    context,
    builder: (c) => StatefulBuilder(
      builder: (c, setState) {
        final tokens = c.tokens;
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.all(tokens.pagePadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.howLong,
                  style: Theme.of(c).textTheme.titleMedium?.copyWith(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  t.minutes(value.round()),
                  textAlign: TextAlign.center,
                  style: Theme.of(c).textTheme.headlineMedium?.copyWith(
                    color: tokens.quranInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Slider(
                  value: value,
                  min: journeyMinMinutes.toDouble(),
                  max: journeyMaxMinutes.toDouble(),
                  divisions: journeyMaxMinutes - journeyMinMinutes,
                  activeColor: tokens.quranAccent,
                  inactiveColor: tokens.progressTrack,
                  label: t.minutes(value.round()),
                  onChanged: (v) => setState(() => value = v),
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.quranAccent,
                    foregroundColor: tokens.quranOnAccent,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () => Navigator.of(c).pop(value.round()),
                  child: Text(t.done),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
