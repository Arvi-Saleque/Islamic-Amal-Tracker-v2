import 'package:flutter/services.dart';

import '../platform/app_platform.dart';

/// Arabic fonts the browser build does not download before its first
/// screen (tool/web/slim_web_build.dart takes them out of the font
/// manifest). They are loaded here the first time they are needed. Keep
/// this list and the script's `_lazy` the same.
const webLazyFontAssets = <String, List<String>>{
  'ScheherazadeNew': [
    'assets/fonts/Arabic/ScheherazadeNew-Regular.ttf',
    'assets/fonts/Arabic/ScheherazadeNew-Bold.ttf',
  ],
  'AmiriQuran': ['assets/fonts/Arabic/AmiriQuran-Regular.ttf'],
  'AmiriQuranColored': ['assets/fonts/Arabic/AmiriQuranColored.ttf'],
};

final _loading = <String, Future<void>>{};

/// Loads [family] in the browser build when it is one of the lazy fonts.
/// Does nothing on the phone (every font is there already) and for any
/// other family. Text drawn with it is laid out again once it arrives.
Future<void> ensureWebFont(String family) {
  if (!isWebApp) return Future.value();
  final assets = webLazyFontAssets[family];
  if (assets == null) return Future.value();
  return _loading[family] ??= _load(family, assets);
}

/// Every lazy font, for a screen that shows them all (the font picker).
Future<void> ensureAllWebFonts() => Future.wait([
  for (final family in webLazyFontAssets.keys) ensureWebFont(family),
]);

Future<void> _load(String family, List<String> assets) async {
  try {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  } catch (_) {
    // Try again next time; until then the text uses a fallback font.
    _loading.remove(family);
  }
}
