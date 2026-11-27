import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/core/utils/app_links.dart';

/// The outside links the app opens (2026-11-24).
void main() {
  test('the web guide opens in the app language', () {
    expect(AppLinks.webGuideFor('bn'), AppLinks.webGuideBn);
    expect(AppLinks.webGuideFor('en'), AppLinks.webGuideEn);
    expect(AppLinks.webGuideEn, endsWith('index.html#/en/'));
  });

  test('links are https and the new Facebook page and Instagram', () {
    for (final url in [
      AppLinks.webGuideBn,
      AppLinks.website,
      AppLinks.privacyPolicy,
      AppLinks.facebookPage,
      AppLinks.instagram,
      AppLinks.facebookGroup,
      AppLinks.whatsApp,
    ]) {
      expect(Uri.parse(url).scheme, 'https', reason: url);
    }
    expect(
      AppLinks.facebookPage,
      'https://www.facebook.com/islamicamaltracker',
    );
    expect(AppLinks.instagram, 'https://www.instagram.com/islamicamaltracker/');
  });
}
