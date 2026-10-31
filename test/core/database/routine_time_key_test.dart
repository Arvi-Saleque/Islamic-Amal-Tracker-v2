import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/routine_time_key.dart';

RoutineTimeKey _b(RoutineSlot slot) => RoutineTimeKey.builtin(slot);
const _customId = '3f2a9c1e-5b7d-4e8a-9c21-7d4e5f6a8b90';

void main() {
  test('parsing keeps custom and unknown keys, in order, once', () {
    final keys = RoutineTimeKey.listFromValue(
      ' after_fajr,time:$_customId, ,after_fajr,newer_key',
    );
    expect(keys.map((k) => k.value), [
      'after_fajr',
      'time:$_customId',
      'newer_key',
    ]);
    expect(keys[0].builtin, RoutineSlot.afterFajr);
    expect(keys[1].isCustom, isTrue);
    expect(keys[1].customRemoteId, _customId);
    expect(keys[2].isBuiltin, isFalse);
    expect(keys[2].isCustom, isFalse);
    expect(RoutineTimeKey.listFromValue(null), isEmpty);
    expect(RoutineTimeKey.listFromValue('  '), isEmpty);
    expect(RoutineTimeKey.tryParse('time:')!.isCustom, isFalse);
  });

  test('joining writes the stored value, null when empty', () {
    expect(
      RoutineTimeKey.joinValue([
        _b(RoutineSlot.afterIsha),
        RoutineTimeKey.custom(_customId),
        _b(RoutineSlot.afterIsha),
      ]),
      'after_isha,time:$_customId',
    );
    expect(RoutineTimeKey.joinValue(const []), isNull);
  });

  test('replaceInList moves only the shown time and keeps custom ones', () {
    final current = [
      _b(RoutineSlot.afterFajr),
      RoutineTimeKey.custom(_customId),
    ];
    expect(
      RoutineTimeKey.replaceInList(
        current,
        from: _b(RoutineSlot.afterFajr),
        to: _b(RoutineSlot.beforeSleep),
      ),
      [_b(RoutineSlot.beforeSleep), RoutineTimeKey.custom(_customId)],
    );
    expect(
      RoutineTimeKey.replaceInList(
        const [],
        from: null,
        to: _b(RoutineSlot.afterFajr),
      ),
      [_b(RoutineSlot.afterFajr)],
    );
    expect(
      RoutineTimeKey.replaceInList(current, from: null, to: null),
      isEmpty,
    );
  });
}
