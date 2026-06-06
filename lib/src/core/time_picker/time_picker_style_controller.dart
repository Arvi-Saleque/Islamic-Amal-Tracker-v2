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
    AsyncNotifierProvider<TimePickerStyleController, TimePickerStyle>(
      TimePickerStyleController.new,
    );

class TimePickerStyleSettingsRepository {
  TimePickerStyleSettingsRepository({
    required SettingsRepository settingsRepository,
  }) : _settingsRepository = settingsRepository;

  final SettingsRepository _settingsRepository;

  Future<TimePickerStyle> getStyle() async {
    final storageKey = await _settingsRepository.getSettingValue(
      timePickerStyleSettingKey,
    );
    return timePickerStyleFromStorageKey(storageKey);
  }

  Stream<TimePickerStyle> watchStyle() {
    return _settingsRepository
        .watchSettingValue(timePickerStyleSettingKey)
        .map((storageKey) => timePickerStyleFromStorageKey(storageKey));
  }

  Future<void> setStyle(TimePickerStyle style) {
    return _settingsRepository.setSettingValue(
      timePickerStyleSettingKey,
      style.storageKey,
    );
  }
}

class TimePickerStyleController extends AsyncNotifier<TimePickerStyle> {
  @override
  Future<TimePickerStyle> build() {
    // Listen to changes from the database
    ref.listen(
      StreamProvider(
        (ref) =>
            ref.watch(timePickerStyleSettingsRepositoryProvider).watchStyle(),
      ),
      (previous, next) {
        if (next.hasValue && next.value != null) {
          state = AsyncData(next.value!);
        }
      },
    );

    return ref.watch(timePickerStyleSettingsRepositoryProvider).getStyle();
  }

  Future<void> selectStyle(TimePickerStyle style) async {
    state = AsyncData(style);
    await ref.read(timePickerStyleSettingsRepositoryProvider).setStyle(style);
  }
}
