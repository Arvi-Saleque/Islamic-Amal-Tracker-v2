import 'package:flutter/widgets.dart';

import '../../../core/localization/generated/app_localizations.dart';
import '../data/quran_audio_player.dart';
import '../domain/quran_audio.dart';
import '../domain/quran_models.dart';
import 'quran_l10n.dart';

/// Small shared pieces of the audio screens (docs/notes/quran-audio-ui.md).
abstract final class QuranAudioUi {
  /// How many full players are open; the mini player hides while any is.
  static final fullPlayerOpen = ValueNotifier<int>(0);

  /// The last completion (Scene 20) shown, so it shows once.
  static int? shownCompletion;
}

/// The reciter's name in the app's language.
String quranReciterName(BuildContext context, String id) {
  final r = quranReciterById(id);
  if (r == null) return id;
  return context.isBangla ? r.nameBn : r.nameEn;
}

/// "৩য়", "১১তম" in Bangla, "3rd" in English.
String quranOrdinal(BuildContext context, int n) {
  if (context.isBangla) {
    final suffix = switch (n) {
      1 || 5 || 7 || 8 || 9 || 10 => 'ম',
      2 || 3 => 'য়',
      4 => 'র্থ',
      6 => 'ষ্ঠ',
      _ => 'তম',
    };
    return '${context.qn(n)}$suffix';
  }
  final tens = n % 100;
  final suffix = tens >= 11 && tens <= 13
      ? 'th'
      : switch (n % 10) {
          1 => 'st',
          2 => 'nd',
          3 => 'rd',
          _ => 'th',
        };
  return '$n$suffix';
}

/// "০:০৬", "১২:০৫", "১:০২:০৩".
String quranClock(BuildContext context, Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  final text = h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
  return context.qn(text);
}

/// "আয়াত ৩০–৪০", "আয়াত ৫"; across surahs "২:২৮৫ – ৩:৫".
String quranAyahsLabel(BuildContext context, QuranRange range) {
  final l10n = AppLocalizations.of(context);
  if (!range.isOneSurah) {
    return '${context.refLabel(range.start)} – ${context.refLabel(range.end)}';
  }
  if (range.isSingleAyah) {
    return l10n.quranAyahNumberLabel(context.qn(range.start.ayah));
  }
  return l10n.quranFindRangeShortMany(
    context.qn(range.start.ayah),
    context.qn(range.end.ayah),
  );
}

/// The player's state in a few words ("তিলাওয়াত চলছে").
String quranAudioStatusLabel(BuildContext context, QuranAudioState s) {
  final l10n = AppLocalizations.of(context);
  return switch (s.status) {
    QuranAudioStatus.playing => l10n.quranPlayerPlaying,
    QuranAudioStatus.paused => l10n.quranPlayerPaused,
    QuranAudioStatus.loading => l10n.quranPlayerLoading,
    QuranAudioStatus.buffering => l10n.quranPlayerBuffering,
    QuranAudioStatus.ended => l10n.quranPlayerEnded,
    QuranAudioStatus.error => l10n.quranPlayerError,
    QuranAudioStatus.idle => l10n.quranPlayerNothing,
  };
}

/// Whether [s] holds something the listener can see and control: a
/// range, or a playlist, a collection or bookmarks in order (Playlist
/// Phase 06).
bool quranAudioActive(QuranAudioState s) =>
    s.plan != null &&
    (s.plan!.range != null || s.plan!.isPlaylist) &&
    s.status != QuranAudioStatus.idle;

bool quranAudioPlaying(QuranAudioState s) =>
    s.status == QuranAudioStatus.playing ||
    s.status == QuranAudioStatus.buffering ||
    (s.status == QuranAudioStatus.loading && !s.inGap);

/// The ayah of the clip now playing: 1-based place among the range's
/// ayahs (a bismillah counts with the ayah after it).
int quranAyahPlace(QuranAudioPlan plan, int clip) {
  var n = 0;
  for (var i = 0; i <= clip && i < plan.clips.length; i++) {
    if (!plan.clips[i].isBismillah) n++;
  }
  return n == 0 ? 1 : n;
}

/// The label of the clip now playing: "আয়াত ৩২" or "বিসমিল্লাহ".
String quranClipLabel(BuildContext context, QuranAudioClip clip) {
  final l10n = AppLocalizations.of(context);
  return clip.isBismillah
      ? l10n.quranListenBismillah
      : l10n.quranAyahNumberLabel(context.qn(clip.ref.ayah));
}

/// A file size in the listener's language: "১৩.৭ এমবি", "1.2 GB".
String quranAudioSize(BuildContext context, int bytes) {
  final l10n = AppLocalizations.of(context);
  final mb = bytes / 1000000;
  if (mb >= 1000) {
    return l10n.quranDlGb(context.qn((mb / 1000).toStringAsFixed(2)));
  }
  return l10n.quranDlMb(
    context.qn(mb >= 10 ? mb.toStringAsFixed(0) : mb.toStringAsFixed(1)),
  );
}
