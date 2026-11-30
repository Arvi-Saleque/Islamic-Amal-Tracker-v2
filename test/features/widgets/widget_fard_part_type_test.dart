import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/database/database_enums.dart';
import 'package:islamic_amal_tracker_v2/src/features/prayer/domain/prayer_gender.dart';
import 'package:islamic_amal_tracker_v2/src/features/widgets/services/widget_action_sync_service.dart';

/// Widget fard taps: every button type must reach the prayer log. Takbir-e-ula
/// and masbuq (jamaat split) were dropped without a word before 2.3.7.
void main() {
  test('every fard button type of the widgets marks the fard', () {
    for (final mark in FardMark.values) {
      expect(isFardWidgetPartType(mark.widgetType), isTrue, reason: mark.name);
    }
    expect(isFardWidgetPartType('fard'), isTrue);
  });

  test('sunnah and witr parts are not fard', () {
    for (final type in ['sunnah_before', 'sunnah_after', 'witr', 'nafl', '']) {
      expect(isFardWidgetPartType(type), isFalse, reason: type);
    }
  });

  test('a brother\'s split marks keep their congregation kind', () {
    final ula = fardMarkStatuses(
      fardMarkForWidgetType('fard_takbir_ula')!,
      PrayerGender.male,
    );
    expect(ula.jamaat, JamaatStatus.congregation);
    final masbuq = fardMarkStatuses(
      fardMarkForWidgetType('fard_masbuq')!,
      PrayerGender.male,
    );
    expect(masbuq.jamaat, JamaatStatus.congregationMasbuq);
  });
}
