import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../quran/data/quran_audio_service.dart';
import '../../quran/domain/quran_models.dart';
import 'quran_lock_snapshot.dart';

/// J0, prototype C: the ayah being recited drawn as the media's picture, so
/// the lock screen's media card shows the Arabic and its meaning while the
/// recitation plays. Off unless turned on on the developer page; how well
/// each phone shows it is what the prototype checks.
///
/// Pictures are 720 × 720 PNG files in the app's cache, made one ayah ahead
/// and kept for the last [keep] ayahs.
class QuranAyahArtwork implements QuranMediaArtwork {
  QuranAyahArtwork({
    required this.textOf,
    required this.palette,
    required this.fontFamily,
    this.keep = 4,
    Future<Directory> Function()? cacheDir,
  }) : _cacheDir = cacheDir ?? getTemporaryDirectory;

  /// The ayah's Arabic (already as the font draws it) and translation.
  final ({String arabic, String? translation, String label})? Function(
    QuranRef ref,
  )
  textOf;
  final QuranLockPalette palette;
  final String fontFamily;
  final int keep;
  final Future<Directory> Function() _cacheDir;

  /// Called when a picture becomes ready (the handler sends it then).
  @override
  VoidCallback? onReady;

  final Map<QuranRef, Uri> _ready = {};
  final Set<QuranRef> _making = {};
  final List<QuranRef> _order = [];

  /// The picture of [ref] if it is ready; else starts making it and
  /// returns null.
  @override
  Uri? uriFor(QuranRef ref) {
    final ready = _ready[ref];
    if (ready != null) return ready;
    unawaited(prepare(ref));
    return null;
  }

  Future<void> prepare(QuranRef ref) async {
    if (_ready.containsKey(ref) || !_making.add(ref)) return;
    try {
      final text = textOf(ref);
      if (text == null) return;
      final bytes = await renderQuranAyahArtwork(
        arabic: text.arabic,
        translation: text.translation,
        label: text.label,
        palette: palette,
        fontFamily: fontFamily,
      );
      if (bytes == null) return;
      final dir = Directory(p.join((await _cacheDir()).path, 'quran_art'));
      await dir.create(recursive: true);
      final file = File(
        p.join(
          dir.path,
          'ayah_${ref.surah}_${ref.ayah}_${palette.background}.png',
        ),
      );
      await file.writeAsBytes(bytes, flush: true);
      _ready[ref] = file.uri;
      _order.add(ref);
      while (_order.length > keep) {
        final old = _order.removeAt(0);
        final uri = _ready.remove(old);
        if (uri != null) {
          unawaited(
            File.fromUri(uri).delete().then((_) {}, onError: (Object _) {}),
          );
        }
      }
      onReady?.call();
    } on Object catch (e) {
      debugPrint('quran artwork $ref failed: $e');
    } finally {
      _making.remove(ref);
    }
  }
}

/// Draws one ayah as a square PNG: the Arabic in the middle, the meaning
/// under it (cut to a few lines), the surah and ayah at the bottom, in the
/// theme's colours. Null when drawing fails.
Future<Uint8List?> renderQuranAyahArtwork({
  required String arabic,
  String? translation,
  required String label,
  required QuranLockPalette palette,
  required String fontFamily,
  int size = 720,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final s = size.toDouble();
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, s, s),
    ui.Paint()..color = ui.Color(palette.background),
  );
  const pad = 48.0;
  final width = s - pad * 2;

  ui.Paragraph para(
    String text, {
    required double fontSize,
    required int color,
    String? family,
    ui.TextDirection direction = ui.TextDirection.ltr,
    int? maxLines,
    double height = 1.5,
  }) {
    final b =
        ui.ParagraphBuilder(
            ui.ParagraphStyle(
              textAlign: ui.TextAlign.center,
              textDirection: direction,
              maxLines: maxLines,
              ellipsis: maxLines == null ? null : '…',
              fontFamily: family,
              fontSize: fontSize,
              height: height,
            ),
          )
          ..pushStyle(ui.TextStyle(color: ui.Color(color)))
          ..addText(text);
    return b.build()..layout(ui.ParagraphConstraints(width: width));
  }

  // The Arabic gets smaller until it fits in about half the picture.
  var arabicSize = 46.0;
  var ar = para(
    arabic,
    fontSize: arabicSize,
    color: palette.text,
    family: fontFamily,
    direction: ui.TextDirection.rtl,
    height: 1.8,
  );
  while (ar.height > s * 0.5 && arabicSize > 20) {
    arabicSize -= 4;
    ar = para(
      arabic,
      fontSize: arabicSize,
      color: palette.text,
      family: fontFamily,
      direction: ui.TextDirection.rtl,
      height: 1.8,
    );
  }
  final tr = translation == null || translation.isEmpty
      ? null
      : para(
          translation,
          fontSize: 26,
          color: palette.muted,
          family: 'HindSiliguri',
          maxLines: 5,
        );
  final lbl = para(
    label,
    fontSize: 22,
    color: palette.accent,
    family: 'HindSiliguri',
    maxLines: 1,
  );
  final block = ar.height + (tr == null ? 0 : 24 + tr.height);
  var y = ((s - lbl.height - pad) - block) / 2;
  if (y < pad) y = pad;
  canvas.drawParagraph(ar, ui.Offset(pad, y));
  y += ar.height;
  if (tr != null) {
    y += 24;
    canvas.drawParagraph(tr, ui.Offset(pad, y));
  }
  canvas.drawParagraph(lbl, ui.Offset(pad, s - pad - lbl.height));
  final image = await recorder.endRecording().toImage(size, size);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
