import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/data/settings_repository.dart';
import '../enums/time_picker_style.dart';

const timePickerStyleSettingKey = 'time_picker_style';

final timePickerStyleSettingsRepositoryProvider =
    Provider<TimePickerStyleSettingsRepository>((ref) {
      return TimePickerStyleSettingsRepository(
        settingsRepository: ref.watch(settingsRepositoryProvider),
      );
    });

final timePickerStyleControllerProvider =
    NotifierProvider<TimePickerStyleController, TimePickerStyle>(
      TimePickerStyleController.new,
    );

class TimePickerStyleSettingsRepository {
  TimePickerStyleSettingsRepository({required SettingsRepository settingsRepository})
    : _settingsRepository = settingsRepository;

  final SettingsRepository _settingsRepository;

  Future<TimePickerStyle> getStyle() async {
    final storageKey = await _settingsRepository.getSettingValue(timePickerStyleSettingKey);
    return timePickerStyleFromStorageKey(storageKey);
  }

  Future<void> setStyle(TimePickerStyle style) {
    return _settingsRepository.setSettingValue(timePickerStyleSettingKey, style.storageKey);
  }
}

class TimePickerStyleController extends Notifier<TimePickerStyle> {
  var _disposed = false;
  var _hasUserSelectedStyle = false;

  @override
  TimePickerStyle build() {
    ref.onDispose(() => _disposed = true);
    unawaited(_loadSavedStyle());
    return TimePickerStyle.analog;
  }

  void selectStyle(TimePickerStyle style) {
    _hasUserSelectedStyle = true;
    state = style;
    unawaited(
      ref.read(timePickerStyleSettingsRepositoryProvider).setStyle(style),
    );
  }

  Future<void> _loadSavedStyle() async {
    final savedStyle = await ref
        .read(timePickerStyleSettingsRepositoryProvider)
        .getStyle();
    if (_disposed || _hasUserSelectedStyle) return;

    state = savedStyle;
  }
}
