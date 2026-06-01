import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/enums/time_picker_style.dart';
import '../../../../core/localization/generated/app_localizations.dart';
import '../../../../core/theme/app_theme_tokens.dart';
import '../../../../core/time_picker/time_picker_style_controller.dart';
import '../../../../shared/widgets/time_picker/app_time_picker.dart';
import 'settings_section_card.dart';

class TimePickerStyleSettingsCard extends ConsumerWidget {
  const TimePickerStyleSettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selectedStyle = ref.watch(timePickerStyleControllerProvider).value;

    return SettingsSectionCard(
      title: l10n.timePicker_chooseStyle,
      description: l10n.timePicker_chooseStyleDescription,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 560;
          final options = [
            _TimePickerStyleOptionCard(
              style: TimePickerStyle.analog,
              icon: Icons.watch_later_rounded,
              title: l10n.timePicker_analogTitle,
              description: l10n.timePicker_analogDescription,
              selected: selectedStyle == TimePickerStyle.analog,
              onPreview: () => _preview(context, TimePickerStyle.analog),
              onSelect: () => ref
                  .read(timePickerStyleControllerProvider.notifier)
                  .selectStyle(TimePickerStyle.analog),
            ),
            _TimePickerStyleOptionCard(
              style: TimePickerStyle.digital,
              icon: Icons.view_carousel_rounded,
              title: l10n.timePicker_digitalTitle,
              description: l10n.timePicker_digitalDescription,
              selected: selectedStyle == TimePickerStyle.digital,
              onPreview: () => _preview(context, TimePickerStyle.digital),
              onSelect: () => ref
                  .read(timePickerStyleControllerProvider.notifier)
                  .selectStyle(TimePickerStyle.digital),
            ),
          ];

          if (compact) {
            return Column(
              children: [
                options[0],
                const SizedBox(height: AppSpacing.sm),
                options[1],
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: options[0]),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: options[1]),
            ],
          );
        },
      ),
    );
  }

  Future<void> _preview(BuildContext context, TimePickerStyle style) async {
    final l10n = AppLocalizations.of(context);
    await AppTimePicker.show(
      context: context,
      initialTime: TimeOfDay.now(),
      overrideStyle: style,
      title: l10n.timePicker_preview,
    );
  }
}

class _TimePickerStyleOptionCard extends StatelessWidget {
  const _TimePickerStyleOptionCard({
    required this.style,
    required this.icon,
    required this.title,
    required this.description,
    required this.selected,
    required this.onPreview,
    required this.onSelect,
  });

  final TimePickerStyle style;
  final IconData icon;
  final String title;
  final String description;
  final bool selected;
  final VoidCallback onPreview;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: selected
            ? tokens.primaryAccent.withValues(alpha: 0.06)
            : tokens.cardBackground,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: selected ? tokens.primaryAccent : tokens.borderColor,
          width: selected ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TimePickerMiniVisual(
                style: style,
                icon: icon,
                selected: selected,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: textTheme.bodyMedium?.copyWith(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: selected
                              ? tokens.primaryAccent
                              : tokens.borderStrongColor,
                          size: AppIconSizes.md,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      description,
                      style: textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.72,
                        ),
                        height: AppLineHeights.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onPreview,
                  child: Text(l10n.timePicker_preview),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: selected
                    ? FilledButton.icon(
                        onPressed: null,
                        icon: const Icon(Icons.check_rounded),
                        label: Text(l10n.timePicker_selected),
                      )
                    : FilledButton(
                        onPressed: onSelect,
                        child: Text(l10n.timePicker_select),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimePickerMiniVisual extends StatelessWidget {
  const _TimePickerMiniVisual({
    required this.style,
    required this.icon,
    required this.selected,
  });

  final TimePickerStyle style;
  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final accent = selected ? tokens.primaryAccent : tokens.textMuted;

    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      child: Center(
        child: style == TimePickerStyle.analog
            ? Icon(icon, color: accent, size: AppIconSizes.lg)
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: accent, size: AppIconSizes.sm),
                  const SizedBox(height: 2),
                  Text(
                    '12',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w900,
                      fontFeatures: AppTypography.digitalTimeFontFeatures,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
