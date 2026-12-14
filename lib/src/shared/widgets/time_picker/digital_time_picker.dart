import 'package:flutter/material.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/theme/app_theme_tokens.dart';
import '../../../core/utils/app_number_formatter.dart';
import '../chips/premium_segmented_control.dart';

enum _TimePeriod { am, pm }

@visibleForTesting
String localizeDigitalTimePickerText(String text, String localeName) {
  return AppNumberFormatter.localizeDigits(text, localeName);
}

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
  static const int _cycleBase = 1000;
  static const Key _hourWheelKey = ValueKey('digital_time_picker_hour_wheel');
  static const Key _minuteWheelKey = ValueKey(
    'digital_time_picker_minute_wheel',
  );
  static const double _wheelHeight = 176;
  static const double _wheelItemExtent = 42;
  static const Duration _rolloverAnimationDuration = Duration(
    milliseconds: 180,
  );

  late int _selectedHour;
  late int _selectedMinute;
  late _TimePeriod _selectedPeriod;
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;

  bool? _lastUse24HourFormat;
  var _controllersInitialized = false;

  @override
  void initState() {
    super.initState();
    _selectedHour = widget.initialTime.hour;
    _selectedMinute = widget.initialTime.minute;
    _selectedPeriod = widget.initialTime.hour >= 12
        ? _TimePeriod.pm
        : _TimePeriod.am;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final use24HourFormat =
        widget.use24HourFormat || MediaQuery.of(context).alwaysUse24HourFormat;

    if (!_controllersInitialized) {
      _syncSelectedStateFromTime(widget.initialTime, use24HourFormat);
      _hourController = FixedExtentScrollController(
        initialItem: _hourInitialIndex(use24HourFormat),
      );
      _minuteController = FixedExtentScrollController(
        initialItem: _minuteInitialIndex(),
      );
      _controllersInitialized = true;
      _lastUse24HourFormat = use24HourFormat;
      return;
    }

    if (_lastUse24HourFormat == use24HourFormat) return;
    _lastUse24HourFormat = use24HourFormat;
    _syncStateFromTime(widget.initialTime, use24HourFormat);
  }

  @override
  void dispose() {
    if (_controllersInitialized) {
      _hourController.dispose();
      _minuteController.dispose();
    }
    super.dispose();
  }

  void _syncSelectedStateFromTime(TimeOfDay time, bool use24HourFormat) {
    _selectedMinute = time.minute;
    _selectedPeriod = time.hour >= 12 ? _TimePeriod.pm : _TimePeriod.am;
    _selectedHour = use24HourFormat ? time.hour : _to12Hour(time.hour);
  }

  void _syncStateFromTime(TimeOfDay time, bool use24HourFormat) {
    _syncSelectedStateFromTime(time, use24HourFormat);

    _hourController.jumpToItem(_hourInitialIndex(use24HourFormat));
    _minuteController.jumpToItem(_minuteInitialIndex());
  }

  int _to12Hour(int hour) {
    final converted = hour % 12;
    return converted == 0 ? 12 : converted;
  }

  int _hourModulo(bool use24HourFormat) {
    return use24HourFormat ? 24 : 12;
  }

  int _hourOffset(bool use24HourFormat) {
    return use24HourFormat ? _selectedHour : _selectedHour - 1;
  }

  int _hourInitialIndex(bool use24HourFormat) {
    final modulo = _hourModulo(use24HourFormat);
    return _cycleBase * modulo + _hourOffset(use24HourFormat);
  }

  int _minuteInitialIndex() {
    return _cycleBase * 60 + _selectedMinute;
  }

  int _hourFromIndex(int index, bool use24HourFormat) {
    if (use24HourFormat) return index % 24;
    return (index % 12) + 1;
  }

  void _onHourIndexChanged(int index) {
    final use24HourFormat = _lastUse24HourFormat ?? widget.use24HourFormat;
    final hour = _hourFromIndex(index, use24HourFormat);
    if (_selectedHour == hour) return;

    setState(() => _selectedHour = hour);
  }

  void _onMinuteIndexChanged(int index) {
    final newMinute = index % 60;
    final oldMinute = _selectedMinute;
    if (oldMinute == newMinute) return;

    setState(() => _selectedMinute = newMinute);

    if (oldMinute == 59 && newMinute == 0) {
      _animateHourBy(1);
    } else if (oldMinute == 0 && newMinute == 59) {
      _animateHourBy(-1);
    }
  }

  void _animateHourBy(int delta) {
    final use24HourFormat = _lastUse24HourFormat ?? widget.use24HourFormat;
    final target = _hourController.selectedItem + delta;
    final hour = _hourFromIndex(target, use24HourFormat);

    if (_selectedHour != hour) {
      setState(() => _selectedHour = hour);
    }

    _hourController.animateToItem(
      target,
      duration: _rolloverAnimationDuration,
      curve: Curves.easeOut,
    );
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
    final localeName = AppLocalizations.of(context).localeName;

    if (!use24HourFormat) {
      return localizeDigitalTimePickerText(time.format(context), localeName);
    }

    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');

    return localizeDigitalTimePickerText('$hour:$minute', localeName);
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
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.cardBackgroundSoft,
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  border: Border.all(color: tokens.borderColor),
                  boxShadow: context.lightShadows([
                    BoxShadow(
                      color: tokens.cardShadow.withValues(alpha: 0.06),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ]),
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
              const SizedBox(height: AppSpacing.md),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.cardBackground,
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  border: Border.all(color: tokens.borderColor),
                  boxShadow: context.lightShadows([
                    BoxShadow(
                      color: tokens.cardShadow.withValues(alpha: 0.05),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.md,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: _DigitalWheel(
                          key: _hourWheelKey,
                          controller: _hourController,
                          itemCount: _hourModulo(use24HourFormat) * 2000,
                          selectedValue: _selectedHour,
                          itemExtent: _wheelItemExtent,
                          height: _wheelHeight,
                          valueFromIndex: (index) =>
                              _hourFromIndex(index, use24HourFormat),
                          onSelectedIndex: _onHourIndexChanged,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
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
                          key: _minuteWheelKey,
                          controller: _minuteController,
                          itemCount: 60 * 2000,
                          selectedValue: _selectedMinute,
                          itemExtent: _wheelItemExtent,
                          height: _wheelHeight,
                          valueFromIndex: (index) => index % 60,
                          onSelectedIndex: _onMinuteIndexChanged,
                        ),
                      ),
                    ],
                  ),
                ),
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
    super.key,
    required this.controller,
    required this.itemCount,
    required this.itemExtent,
    required this.height,
    required this.valueFromIndex,
    required this.selectedValue,
    required this.onSelectedIndex,
  });

  final FixedExtentScrollController controller;
  final int itemCount;
  final double itemExtent;
  final double height;
  final int Function(int index) valueFromIndex;
  final int selectedValue;
  final ValueChanged<int> onSelectedIndex;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final localeName = AppLocalizations.of(context).localeName;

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
            overAndUnderCenterOpacity: 0.36,
            onSelectedItemChanged: onSelectedIndex,
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: itemCount,
              builder: (context, index) {
                final value = valueFromIndex(index);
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
                              ? FontWeight.w700
                              : FontWeight.w700,
                          fontSize: selected ? 24 : 19,
                          fontFeatures: AppTypography.digitalTimeFontFeatures,
                        ) ??
                        TextStyle(
                          color: selected
                              ? tokens.primaryAccent
                              : tokens.textMuted,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w700,
                          fontSize: selected ? 24 : 19,
                          fontFeatures: AppTypography.digitalTimeFontFeatures,
                        ),
                    child: Text(
                      localizeDigitalTimePickerText(
                        value.toString().padLeft(2, '0'),
                        localeName,
                      ),
                    ),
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
