import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/stats/presentation/stats_screen.dart';

void main() {
  group('localizeStatsDigits', () {
    test('localizes calendar and percentage digits in Bengali', () {
      expect(localizeStatsDigits('1', 'bn'), '১');
      expect(localizeStatsDigits('31', 'bn_BD'), '৩১');
      expect(localizeStatsDigits('80%', 'bn'), '৮০%');
    });

    test('keeps intentional English keywords unchanged', () {
      expect(localizeStatsDigits('Stats 7 days 80%', 'bn'), 'Stats ৭ days ৮০%');
    });

    test('normalizes digits to English in English locale', () {
      expect(localizeStatsDigits('৩১', 'en'), '31');
      expect(localizeStatsDigits('৮০%', 'en'), '80%');
    });
  });
}
