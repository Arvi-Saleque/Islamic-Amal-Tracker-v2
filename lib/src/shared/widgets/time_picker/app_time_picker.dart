import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/enums/time_picker_style.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../../core/time_picker/time_picker_style_controller.dart';
import 'digital_time_picker.dart';

class AppTimePicker {
  const AppTimePicker._();

  static Future<TimeOfDay?> show({
    required BuildContext context,
    required TimeOfDay initialTime,
    TimePickerStyle? overrideStyle,
    String? title,
  }) async {
    final TimePickerStyle style;
    if (overrideStyle != null) {
      style = overrideStyle;
    } else {
      final container = ProviderScope.containerOf(context, listen: false);
      style = await container
          .read(timePickerStyleSettingsRepositoryProvider)
          .getStyle();
      if (!context.mounted) return null;
    }

    return switch (style) {
      TimePickerStyle.analog => _showAnalogPicker(
        context: context,
        initialTime: initialTime,
        title: title,
      ),
      TimePickerStyle.digital => DigitalTimePicker.show(
        context: context,
        initialTime: initialTime,
        title: title,
        use24HourFormat: MediaQuery.of(context).alwaysUse24HourFormat,
      ),
    };
  }

  static Future<TimeOfDay?> _showAnalogPicker({
    required BuildContext context,
    required TimeOfDay initialTime,
    String? title,
  }) {
    final l10n = AppLocalizations.of(context);

    return showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: title ?? l10n.timePicker_selectTime,
    );
  }
}
