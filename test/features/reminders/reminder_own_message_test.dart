import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/localization/generated/app_localizations.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_service.dart';
import 'package:islamic_amal_tracker_v2/src/features/reminders/data/dhikr_interval_settings.dart';

/// Reminder plan step 3 (2026-11-19): the user's own text on Durood and
/// Istighfar reminders. (Other reminders keep it in the rule's note, which
/// already wins over the app's text.)
void main() {
  final bn = lookupAppLocalizations(const Locale('bn'));
  const durood = DhikrIntervalKind.durood;
  const istighfar = DhikrIntervalKind.istighfar;

  group('settings', () {
    test('no message by default, and old saved settings have none', () {
      expect(DhikrIntervalSettings.decode(durood, null).message, isNull);
      expect(
        DhikrIntervalSettings.decode(durood, '{"intervalMinutes":45}').message,
        isNull,
      );
    });

    test('saved, trimmed, kept by other changes, and cleared', () {
      final own = const DhikrIntervalSettings(
        kind: durood,
      ).copyWith(message: '  দরুদ পড়ি  ');
      expect(own.message, 'দরুদ পড়ি');

      final reloaded = DhikrIntervalSettings.decode(durood, own.encode());
      expect(reloaded.message, 'দরুদ পড়ি');
      expect(reloaded.copyWith(intervalMinutes: 60).message, 'দরুদ পড়ি');

      expect(reloaded.copyWith(clearMessage: true).message, isNull);
      expect(reloaded.copyWith(message: '   ').message, isNull);
      expect(
        DhikrIntervalSettings.decode(
          durood,
          reloaded.copyWith(clearMessage: true).encode(),
        ).message,
        isNull,
      );
    });

    test('a long or broken message is cut or dropped', () {
      final long = 'ক' * 300;
      expect(
        const DhikrIntervalSettings(
          kind: durood,
        ).copyWith(message: long).message!.length,
        DhikrIntervalSettings.maxMessageLength,
      );
      expect(
        DhikrIntervalSettings.decode(durood, '{"message":42}').message,
        isNull,
      );
    });
  });

  group('notification texts', () {
    test('no own text: the app texts', () {
      final labels = dhikrIntervalNativeLabels(bn, const [
        DhikrIntervalSettings(kind: durood),
        DhikrIntervalSettings(kind: istighfar),
      ]);
      expect(labels.duroodBody, bn.dhikrIntervalNotifDuroodBody);
      expect(labels.istighfarBody, bn.dhikrIntervalNotifIstighfarBody);
      expect(labels.bothBody, bn.dhikrIntervalNotifBothBody);
    });

    test('own Durood text: used alone, and with Istighfar together', () {
      final labels = dhikrIntervalNativeLabels(bn, const [
        DhikrIntervalSettings(kind: durood, message: 'নবীজির ﷺ উপর দরুদ'),
        DhikrIntervalSettings(kind: istighfar),
      ]);
      expect(labels.duroodBody, 'নবীজির ﷺ উপর দরুদ');
      expect(labels.istighfarBody, bn.dhikrIntervalNotifIstighfarBody);
      expect(
        labels.bothBody,
        'নবীজির ﷺ উপর দরুদ\n${bn.dhikrIntervalNotifIstighfarBody}',
      );
    });
  });
}
