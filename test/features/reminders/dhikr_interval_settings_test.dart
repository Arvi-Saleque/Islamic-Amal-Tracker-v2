import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_settings.dart';
import 'package:islamic_amal_tracker_v2/src/features/settings/presentation/widgets/dhikr_interval_settings_card.dart';

void main() {
  const kind = DhikrIntervalKind.durood;

  test(
    'both kinds default ON, every 30m, until 10pm, sound, lock screen, 11/tap',
    () {
      for (final kind in DhikrIntervalKind.values) {
        final s = DhikrIntervalSettings.decode(kind, null);
        expect(s.enabled, isTrue);
        expect(s.intervalMinutes, 30);
        expect(s.endMinute, 22 * 60);
        expect(s.audio, isTrue);
        expect(s.fullScreen, isTrue);
        expect(s.countPerTap, 11);
        expect(s.quietSlots, isEmpty);
        expect(kind.settingKey, 'dhikr_interval.${kind.id}');
      }
    },
  );

  test('explicitly disabled settings stay disabled across updates', () {
    const saved = DhikrIntervalSettings(
      kind: kind,
      enabled: false,
      intervalMinutes: 90,
      audio: false,
      fullScreen: false,
    );
    final reloaded = DhikrIntervalSettings.decode(kind, saved.encode());
    expect(reloaded.enabled, isFalse);
    expect(reloaded.intervalMinutes, 90);
    expect(reloaded.audio, isFalse);
    expect(reloaded.fullScreen, isFalse);
  });

  test(
    'missing fields inherit the new defaults without changing explicit OFF',
    () {
      final missing = DhikrIntervalSettings.decode(kind, '{}');
      expect(missing.enabled, isTrue);
      expect(missing.intervalMinutes, 30);
      expect(missing.fullScreen, isTrue);
      final explicitlyOff = DhikrIntervalSettings.decode(
        kind,
        jsonEncode({'enabled': false, 'fullScreen': false}),
      );
      expect(explicitlyOff.enabled, isFalse);
      expect(explicitlyOff.fullScreen, isFalse);
    },
  );

  test('round trip keeps every field', () {
    const s = DhikrIntervalSettings(
      kind: kind,
      enabled: true,
      intervalMinutes: 90,
      endMinute: 30,
      quietSlots: [DhikrQuietSlot(startMinute: 14 * 60, endMinute: 17 * 60)],
      audio: false,
      fullScreen: true,
      countPerTap: 33,
      trackerItemId: 'item-1',
    );
    final back = DhikrIntervalSettings.decode(kind, s.encode());
    expect(back.enabled, isTrue);
    expect(back.intervalMinutes, 90);
    expect(back.endMinute, 30);
    expect(back.quietSlots, s.quietSlots);
    expect(back.audio, isFalse);
    expect(back.fullScreen, isTrue);
    expect(back.countPerTap, 33);
    expect(back.trackerItemId, 'item-1');
  });

  test('broken or out-of-range values fall back safely', () {
    expect(DhikrIntervalSettings.decode(kind, '{oops').enabled, isTrue);
    final s = DhikrIntervalSettings.decode(
      kind,
      jsonEncode({
        'enabled': true,
        'intervalMinutes': 2,
        'endMinute': 5000,
        'countPerTap': 0,
        'quietSlots': [
          {'start': 60, 'end': 120},
          {'start': -1, 'end': 3},
          'x',
          {'start': 1, 'end': 2},
          {'start': 3, 'end': 4},
          {'start': 5, 'end': 6},
        ],
      }),
    );
    expect(s.intervalMinutes, DhikrIntervalSettings.minIntervalMinutes);
    expect(s.endMinute, DhikrIntervalSettings.defaultEndMinute);
    expect(s.countPerTap, 1);
    expect(s.quietSlots.length, DhikrIntervalSettings.maxQuietSlots);
    expect(
      s.quietSlots.first,
      const DhikrQuietSlot(startMinute: 60, endMinute: 120),
    );
  });

  test('native config carries both kinds and the texts', () {
    const labels = DhikrIntervalNativeLabels(
      duroodTitle: 'dt',
      duroodBody: 'db',
      istighfarTitle: 'it',
      istighfarBody: 'ib',
      bothTitle: 'bt',
      bothBody: 'bb',
      duroodDone: 'dd',
      istighfarDone: 'id',
      notToday: 'nt',
      duroodAdded: 'da',
      istighfarAdded: 'ia',
      channelSilent: 'cs',
      channelDurood: 'cd',
      channelIstighfar: 'ci',
      channelDescription: 'cx',
      close: 'cl',
    );
    final json =
        jsonDecode(
              buildDhikrIntervalNativeConfig([
                const DhikrIntervalSettings(
                  kind: DhikrIntervalKind.durood,
                  enabled: true,
                ),
                const DhikrIntervalSettings(kind: DhikrIntervalKind.istighfar),
              ], labels),
            )
            as Map<String, dynamic>;
    expect(json['schemaVersion'], 1);
    final rules = json['rules'] as List;
    expect(rules.map((r) => r['kind']), ['durood', 'istighfar']);
    expect(rules.first['enabled'], isTrue);
    expect(rules.first['countPerTap'], 11);
    expect((json['labels'] as Map)['notToday'], 'nt');
    expect((json['labels'] as Map)['close'], 'cl');
    expect(rules.first['fullScreen'], isTrue);
  });

  test('number input accepts Bangla digits', () {
    expect(parseDhikrIntervalNumber('১১'), 11);
    expect(parseDhikrIntervalNumber(' 90 '), 90);
    expect(parseDhikrIntervalNumber('x'), isNull);
  });
}
