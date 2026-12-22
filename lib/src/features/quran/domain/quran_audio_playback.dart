/// Quran audio, Phase 4 (docs/notes/quran-audio-phase4.md): how a range is
/// played: repeats, pauses between recitations, speed and the sleep timer.
library;

/// Total plays offered for an ayah and for the whole range (0 = without
/// end).
const quranRepeatChoices = [1, 2, 3, 5, 10, 0];

/// Speeds offered; the pitch stays the same.
const quranSpeedChoices = [0.75, 0.85, 1.0, 1.15, 1.25, 1.5];

/// Sleep timer lengths offered (a custom length can be given too).
const quranSleepChoices = [
  Duration(minutes: 15),
  Duration(minutes: 30),
  Duration(minutes: 45),
  Duration(minutes: 60),
];

/// Silence between recitations.
enum QuranGapMode {
  off(null),
  s2(Duration(seconds: 2)),
  s3(Duration(seconds: 3)),
  s5(Duration(seconds: 5)),
  s10(Duration(seconds: 10)),

  /// As long as the ayah that was just recited took (for memorising: the
  /// listener recites it back in the pause).
  adaptive(null);

  const QuranGapMode(this.fixed);

  final Duration? fixed;
}

class QuranPlaybackOptions {
  const QuranPlaybackOptions({
    this.ayahPlays = 1,
    this.rangePlays = 1,
    this.gap = QuranGapMode.off,
    this.speed = 1.0,
  });

  /// How many times each ayah is recited (0 = until the listener moves
  /// on with Next).
  final int ayahPlays;

  /// How many times the whole range is played (0 = without end).
  final int rangePlays;
  final QuranGapMode gap;
  final double speed;

  bool get ayahForever => ayahPlays == 0;
  bool get rangeForever => rangePlays == 0;

  /// Needs the player to stop after each ayah (one ayah loaded at a time)
  /// rather than one playlist for the range.
  bool get stepped => ayahPlays != 1 || gap != QuranGapMode.off;

  QuranPlaybackOptions copyWith({
    int? ayahPlays,
    int? rangePlays,
    QuranGapMode? gap,
    double? speed,
  }) => QuranPlaybackOptions(
    ayahPlays: ayahPlays ?? this.ayahPlays,
    rangePlays: rangePlays ?? this.rangePlays,
    gap: gap ?? this.gap,
    speed: speed ?? this.speed,
  );

  @override
  bool operator ==(Object other) =>
      other is QuranPlaybackOptions &&
      other.ayahPlays == ayahPlays &&
      other.rangePlays == rangePlays &&
      other.gap == gap &&
      other.speed == speed;

  @override
  int get hashCode => Object.hash(ayahPlays, rangePlays, gap, speed);

  @override
  String toString() =>
      'ayah×${ayahForever ? '∞' : ayahPlays} '
      'range×${rangeForever ? '∞' : rangePlays} '
      'gap ${gap.name} ${speed}x';
}

/// When playback stops by itself.
class QuranSleepTimer {
  /// After [after] of wall-clock time. With [finishAyah], the ayah being
  /// recited is finished first.
  const QuranSleepTimer.after(Duration this.after, {this.finishAyah = false});

  /// When the range has been played through once more (further range
  /// repeats are not played).
  const QuranSleepTimer.endOfRange() : after = null, finishAyah = false;

  final Duration? after;
  final bool finishAyah;

  bool get endOfRange => after == null;

  @override
  String toString() => endOfRange
      ? 'end of range'
      : '${after!.inMinutes} min${finishAyah ? ' (finish ayah)' : ''}';
}
