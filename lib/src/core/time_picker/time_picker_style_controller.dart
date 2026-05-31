import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../database/database_provider.dart';
import '../enums/time_picker_style.dart';

const timePickerStyleSettingKey = 'time_picker_style';

final timePickerStyleSettingsRepositoryProvider =
    Provider<TimePickerStyleSettingsRepository>((ref) {
      return TimePickerStyleSettingsRepository(
        database: ref.watch(appDatabaseProvider),
      );
    });

final timePickerStyleControllerProvider =
    NotifierProvider<TimePickerStyleController, TimePickerStyle>(
      TimePickerStyleController.new,
    );

class TimePickerStyleSettingsRepository {
  TimePickerStyleSettingsRepository({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  Future<TimePickerStyle> getStyle() async {
    final query = _database.select(_database.appSettings)
      ..where((setting) => setting.key.equals(timePickerStyleSettingKey));
    final storageKey = (await query.getSingleOrNull())?.value;
    return timePickerStyleFromStorageKey(storageKey);
  }

  Future<void> setStyle(TimePickerStyle style) {
    return _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: timePickerStyleSettingKey,
            value: style.storageKey,
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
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
