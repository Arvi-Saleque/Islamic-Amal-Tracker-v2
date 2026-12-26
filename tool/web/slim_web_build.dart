// Makes the browser build lighter to open. Run it after every web build:
//
//   flutter build web --release --dart-define-from-file=.env.release
//   dart run tool/web/slim_web_build.dart
//
// Flutter's web engine downloads every font in FontManifest.json before it
// draws the first screen, about 5.8 MB for this app. This keeps only the
// fonts the first screen needs in the manifest:
// - [_eager]: Hind Siliguri (the app's text), Mehdi Ekushey (its fallback),
//   Noorehuda (the default Arabic font), Noto Naskh Arabic (Arabic names)
//   and Hafs (the Quran text's fallback);
// - [_lazy]: the other Arabic fonts leave the manifest but stay in the
//   build; the app loads one when the user picks it or opens the font
//   picker (lib/src/core/theme/web_lazy_fonts.dart, same list);
// - everything else the app never draws with (the old Bangla display fonts)
//   is left out, files too.
// The phone app is not touched: this edits only build/web.
import 'dart:convert';
import 'dart:io';

const _eager = {
  'MaterialIcons',
  'packages/cupertino_icons/CupertinoIcons',
  'HindSiliguri',
  'MehdiEkushey',
  'Noorehuda',
  'NotoNaskhArabic',
  'Hafs',
};

const _lazy = {'ScheherazadeNew', 'AmiriQuran', 'AmiriQuranColored'};

void main(List<String> args) {
  final root = args.isEmpty ? 'build/web' : args.first;
  final manifestFile = File('$root/assets/FontManifest.json');
  if (!manifestFile.existsSync()) {
    stderr.writeln('No ${manifestFile.path}: run "flutter build web" first.');
    exitCode = 1;
    return;
  }
  final families = (jsonDecode(manifestFile.readAsStringSync()) as List)
      .cast<Map<String, dynamic>>();
  final kept = <Map<String, dynamic>>[];
  var removedBytes = 0;
  for (final family in families) {
    final name = family['family'] as String;
    if (_eager.contains(name)) {
      kept.add(family);
      continue;
    }
    if (_lazy.contains(name)) {
      stdout.writeln('lazy:    $name');
      continue;
    }
    // Never drawn with: drop the files as well.
    for (final font in (family['fonts'] as List).cast<Map>()) {
      final asset = Uri.decodeComponent(font['asset'] as String);
      final file = File('$root/assets/$asset');
      if (file.existsSync()) {
        removedBytes += file.lengthSync();
        file.deleteSync();
      }
    }
    stdout.writeln('removed: $name');
  }
  manifestFile.writeAsStringSync(jsonEncode(kept));
  stdout.writeln(
    'FontManifest.json: ${kept.length} of ${families.length} families; '
    '${(removedBytes / 1024 / 1024).toStringAsFixed(1)} MB of unused fonts '
    'removed.',
  );
}
