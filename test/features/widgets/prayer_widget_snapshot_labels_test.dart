import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/models/prayer_widget_snapshot.dart';

void main() {
  test(
    'row labels, fard buttons and missed tracking survive the JSON trip',
    () {
      final snapshot = PrayerWidgetSnapshot.fromJson({
        'rowFardLabel': 'ফরজ:',
        'rowExtraLabel': 'সুন্নাহ:',
        'rowMissedLabel': 'বাদ:',
        'fardJamaahShort': 'জা',
        'fardAwalShort': 'আ',
        'fardLateShort': 'দে',
        'missedTracking': {
          'deadlines': {'fajr': 1000, 'dhuhr': 2000},
          'labels': {'fajr': 'ফজর', 'dhuhr': 'যোহর'},
          'none': 'নেই',
        },
      });
      final json = snapshot.toJson();
      expect(json['rowFardLabel'], 'ফরজ:');
      expect(json['rowMissedLabel'], 'বাদ:');
      expect(json['fardJamaahShort'], 'জা');
      expect(json['fardLateShort'], 'দে');
      final tracking = json['missedTracking'] as Map;
      expect((tracking['deadlines'] as Map)['dhuhr'], 2000);
      expect(tracking['none'], 'নেই');
    },
  );

  test('old snapshots keep the English labels and no live tracking', () {
    final json = PrayerWidgetSnapshot.fromJson(const {}).toJson();
    expect(json['rowFardLabel'], 'FARD:');
    expect(json['rowExtraLabel'], 'EXTRA:');
    expect(json['fardAwalShort'], 'A');
    expect(json.containsKey('missedTracking'), isFalse);
  });

  test('no location: the widgets are told to ask for one (2.3.9)', () {
    final json = PrayerWidgetSnapshot.fromJson(const {
      'needsLocation': true,
    }).toJson();
    expect(json['needsLocation'], isTrue);
    // Older snapshots and normal ones never ask.
    expect(PrayerWidgetSnapshot.fromJson(const {}).needsLocation, isFalse);
  });
}
