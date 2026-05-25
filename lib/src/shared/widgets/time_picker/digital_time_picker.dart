import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../chips/premium_segmented_control.dart';

enum _TimePeriod { am, pm }

@visibleForTesting
TimeOfDay resolveDigitalTimePickerTime({
  required int selectedHour,
  required int selectedMinute,
  required bool use24HourFormat,
  required bool isPm,
}) {
  if (use24HourFormat) {
    return TimeOfDay(hour: selectedHour, minute: selectedMinute);
  }

  final hour = switch ((selectedHour, isPm)) {
    (12, false) => 0,
    (12, true) => 12,
    (_, true) => selectedHour + 12,
    _ => selectedHour,
  };

  return TimeOfDay(hour: hour, minute: selectedMinute);
}

class DigitalTimePicker extends StatefulWidget {
  const DigitalTimePicker({
    required this.initialTime,
    super.key,
    this.title,
    this.use24HourFormat = false,
  });

  final TimeOfDay initialTime;
  final String? title;
  final bool use24HourFormat;

  static Future<TimeOfDay?> show({
    required BuildContext context,
    required TimeOfDay initialTime,
    String? title,
    bool? use24HourFormat,
  }) {
    final effectiveUse24HourFormat =
        use24HourFormat ?? MediaQuery.of(context).alwaysUse24HourFormat;

    return showDialog<TimeOfDay>(
      context: context,
      builder: (context) {
        return DigitalTimePicker(
          initialTime: initialTime,
          title: title,
          use24HourFormat: effectiveUse24HourFormat,
        );
      },
    );
  }

  @override
  State<DigitalTimePicker> createState() => _DigitalTimePickerState();
}

class _DigitalTimePickerState extends State<DigitalTimePicker> {
  static const double _wheelHeight = 176;
  static const double _wheelItemExtent = 42;

  late int _selectedHour;
  late int _selectedMinute;
  late _TimePeriod _selectedPeriod;
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;

  bool? _lastUse24HourFormat;

  @override
  void initState() {
    super.initState();
    _selectedHour = widget.initialTime.hour;
    _selectedMinute = widget.initialTime.minute;
    _selectedPeriod = widget.initialTime.hour >= 12
        ? _TimePeriod.pm
        : _TimePeriod.am;
    _hourController = FixedExtentScrollController(
      initialItem: widget.initialTime.hour,
    );
    _minuteController = FixedExtentScrollController(
      initialItem: widget.initialTime.minute,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final use24HourFormat =
        widget.use24HourFormat || MediaQuery.of(context).alwaysUse24HourFormat;
    if (_lastUse24HourFormat == use24HourFormat) return;
    _lastUse24HourFormat = use24HourFormat;
    _syncStateFromTime(widget.initialTime, use24HourFormat);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  void _syncStateFromTime(TimeOfDay time, bool use24HourFormat) {
    _selectedMinute = time.minute;
    _selectedPeriod = time.hour >= 12 ? _TimePeriod.pm : _TimePeriod.am;
    _selectedHour = use24HourFormat ? time.hour : _to12Hour(time.hour);

    _hourController.jumpToItem(_hourIndex(use24HourFormat));
    _minuteController.jumpToItem(_selectedMinute);
  }

  int _to12Hour(int hour) {
    final converted = hour % 12;
    return converted == 0 ? 12 : converted;
  }

  int _hourIndex(bool use24HourFormat) {
    return use24HourFormat ? _selectedHour : _selectedHour - 1;
  }

  TimeOfDay get _selectedTime {
    return resolveDigitalTimePickerTime(
      selectedHour: _selectedHour,
      selectedMinute: _selectedMinute,
      use24HourFormat: _lastUse24HourFormat ?? widget.use24HourFormat,
      isPm: _selectedPeriod == _TimePeriod.pm,
    );
  }

  String _previewText(BuildContext context, bool use24HourFormat) {
    final time = _selectedTime;
    if (!use24HourFormat) return time.format(context);

    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final l10n = AppLocalizations.of(context);
    final materialLocalizations = MaterialLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final use24HourFormat =
        widget.use24HourFormat || MediaQuery.of(context).alwaysUse24HourFormat;

    final title = widget.title ?? l10n.timePicker_selectTime;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      backgroundColor: tokens.bottomSheetBackground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.panelRadius),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 430,
          maxHeight: MediaQuery.sizeOf(context).height * 0.86,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.cardBackgroundSoft,
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  border: Border.all(color: tokens.borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: tokens.cardShadow.withValues(alpha: 0.06),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.lg,
                  ),
                  child: Text(
                    _previewText(context, use24HourFormat),
                    textAlign: TextAlign.center,
                    style: AppTypography.digitalTimeDisplay(tokens),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: _DigitalWheel(
                      controller: _hourController,
                      values: [
                        for (
                          var value = use24HourFormat ? 0 : 1;
                          value <= (use24HourFormat ? 23 : 12);
                          value++
                        )
                          value,
                      ],
                      selectedValue: _selectedHour,
                      itemExtent: _wheelItemExtent,
                      height: _wheelHeight,
                      onSelected: (hour) {
                        setState(() => _selectedHour = hour);
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Text(
                      ':',
                      style: AppTypography.digitalTimeDisplay(
                        tokens,
                      ).copyWith(color: tokens.primaryAccent),
                    ),
                  ),
                  Expanded(
                    child: _DigitalWheel(
                      controller: _minuteController,
                      values: [for (var value = 0; value < 60; value++) value],
                      selectedValue: _selectedMinute,
                      itemExtent: _wheelItemExtent,
                      height: _wheelHeight,
                      onSelected: (minute) {
                        setState(() => _selectedMinute = minute);
                      },
                    ),
                  ),
                ],
              ),
              if (!use24HourFormat) ...[
                const SizedBox(height: AppSpacing.lg),
                PremiumSegmentedControl<_TimePeriod>(
                  value: _selectedPeriod,
                  accent: tokens.primaryAccent,
                  options: [
                    PremiumSegmentedOption(
                      value: _TimePeriod.am,
                      label: materialLocalizations.anteMeridiemAbbreviation,
                    ),
                    PremiumSegmentedOption(
                      value: _TimePeriod.pm,
                      label: materialLocalizations.postMeridiemAbbreviation,
                    ),
                  ],
                  onChanged: (period) {
                    setState(() => _selectedPeriod = period);
                  },
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.timePicker_cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(_selectedTime),
                      child: Text(l10n.timePicker_confirm),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DigitalWheel extends StatelessWidget {
  const _DigitalWheel({
    required this.controller,
    required this.values,
    required this.selectedValue,
    required this.itemExtent,
    required this.height,
    required this.onSelected,
  });

  final FixedExtentScrollController controller;
  final List<int> values;
  final int selectedValue;
  final double itemExtent;
  final double height;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          IgnorePointer(
            child: Container(
              height: itemExtent,
              decoration: BoxDecoration(
                color: tokens.primaryAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(tokens.pillRadius),
                border: Border.all(
                  color: tokens.primaryAccent.withValues(alpha: 0.24),
                ),
              ),
            ),
          ),
          ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: itemExtent,
            physics: const FixedExtentScrollPhysics(),
            diameterRatio: 1.45,
            perspective: 0.002,
            squeeze: 1.04,
            overAndUnderCenterOpacity: 0.42,
            onSelectedItemChanged: (index) => onSelected(values[index]),
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: values.length,
              builder: (context, index) {
                final value = values[index];
                final selected = value == selectedValue;

                return Center(
                  child: AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 140),
                    curve: Curves.easeOut,
                    style:
                        Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: selected
                              ? tokens.primaryAccent
                              : tokens.textMuted,
                          fontWeight: selected
                              ? FontWeight.w900
                              : FontWeight.w700,
                          fontFeatures: AppTypography.digitalTimeFontFeatures,
                        ) ??
                        TextStyle(
                          color: selected
                              ? tokens.primaryAccent
                              : tokens.textMuted,
                          fontWeight: selected
                              ? FontWeight.w900
                              : FontWeight.w700,
                          fontFeatures: AppTypography.digitalTimeFontFeatures,
                        ),
                    child: Text(value.toString().padLeft(2, '0')),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
