import 'dart:convert';

import '../../strict/domain/focus_lock.dart';

/// Content filter (free, on the phone): a local VPN that carries only DNS
/// through a family resolver with forced SafeSearch, plus (with the
/// accessibility service) short-video limits and blocked browser searches.
/// Synced app setting [contentFilterSettingKey]; counts stay on the phone.

const contentFilterSettingKey = 'content_filter';

const shortsMinMinutes = 5;
const shortsMaxMinutes = 120;
const shortsStepMinutes = 5;
const shortsDefaultMinutes = 15;

/// YouTube's Restricted Mode, forced by DNS.
enum YoutubeRestriction {
  off('off'),

  /// Hides most mature videos; most lessons and lectures still play.
  moderate('moderate'),

  /// Hides much more (also many ordinary videos).
  strict('strict');

  const YoutubeRestriction(this.value);

  final String value;

  static YoutubeRestriction fromValue(Object? value) => switch (value) {
    'off' => YoutubeRestriction.off,
    'strict' => YoutubeRestriction.strict,
    _ => YoutubeRestriction.moderate,
  };
}

/// Short videos: YouTube Shorts, Instagram Reels and TikTok-like apps.
enum ShortsMode {
  off('off'),
  block('block'),

  /// Allowed up to [ContentFilterSettings.shortsMinutes] a day.
  limit('limit');

  const ShortsMode(this.value);

  final String value;

  static ShortsMode fromValue(Object? value) => switch (value) {
    'block' => ShortsMode.block,
    'limit' => ShortsMode.limit,
    _ => ShortsMode.off,
  };
}

class ContentFilterSettings {
  const ContentFilterSettings({
    this.on = false,
    this.safeSearch = true,
    this.youtube = YoutubeRestriction.moderate,
    this.shorts = ShortsMode.off,
    this.shortsMinutes = shortsDefaultMinutes,
    this.keywords = false,
    this.difficulty = StrictDifficulty.medium,
  });

  /// The DNS filter (local VPN).
  final bool on;

  /// Google, Bing and DuckDuckGo SafeSearch (needs [on]).
  final bool safeSearch;

  /// YouTube Restricted Mode (needs [on]).
  final YoutubeRestriction youtube;
  final ShortsMode shorts;
  final int shortsMinutes;

  /// Close browser pages whose address or search has a blocked word.
  final bool keywords;

  /// How hard it is to turn the filter off (hard: with a mentor).
  final StrictDifficulty difficulty;

  /// Anything that needs the accessibility service.
  bool get needsAccessibility => shorts != ShortsMode.off || keywords;

  /// Anything at all is on.
  bool get anyOn => on || needsAccessibility;

  ContentFilterSettings copyWith({
    bool? on,
    bool? safeSearch,
    YoutubeRestriction? youtube,
    ShortsMode? shorts,
    int? shortsMinutes,
    bool? keywords,
    StrictDifficulty? difficulty,
  }) => ContentFilterSettings(
    on: on ?? this.on,
    safeSearch: safeSearch ?? this.safeSearch,
    youtube: youtube ?? this.youtube,
    shorts: shorts ?? this.shorts,
    shortsMinutes: shortsMinutes ?? this.shortsMinutes,
    keywords: keywords ?? this.keywords,
    difficulty: difficulty ?? this.difficulty,
  );

  /// True when [next] makes the filter weaker than this (turning a part
  /// off, or lowering its level). In hard mode that waits first.
  bool isWeakenedBy(ContentFilterSettings next) =>
      (on && !next.on) ||
      (safeSearch && !next.safeSearch) ||
      _youtubeRank(next.youtube) < _youtubeRank(youtube) ||
      _shortsRank(next.shorts) < _shortsRank(shorts) ||
      (shorts == ShortsMode.limit &&
          next.shorts == ShortsMode.limit &&
          next.shortsMinutes > shortsMinutes) ||
      (keywords && !next.keywords) ||
      next.difficulty.index < difficulty.index;

  static int _youtubeRank(YoutubeRestriction y) => y.index;

  static int _shortsRank(ShortsMode s) => switch (s) {
    ShortsMode.off => 0,
    ShortsMode.limit => 1,
    ShortsMode.block => 2,
  };

  Map<String, Object> toJson() => {
    'on': on,
    'safeSearch': safeSearch,
    'youtube': youtube.value,
    'shorts': shorts.value,
    'shortsMinutes': shortsMinutes,
    'keywords': keywords,
    'difficulty': difficulty.value,
  };

  String encode() => jsonEncode(toJson());

  static ContentFilterSettings decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const ContentFilterSettings();
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return const ContentFilterSettings();
      final minutes = json['shortsMinutes'];
      return ContentFilterSettings(
        on: json['on'] == true,
        safeSearch: json['safeSearch'] != false,
        youtube: YoutubeRestriction.fromValue(json['youtube']),
        shorts: ShortsMode.fromValue(json['shorts']),
        shortsMinutes: minutes is num
            ? minutes.round().clamp(shortsMinMinutes, shortsMaxMinutes)
            : shortsDefaultMinutes,
        keywords: json['keywords'] == true,
        difficulty: StrictDifficulty.fromValue(json['difficulty']),
      );
    } catch (_) {
      return const ContentFilterSettings();
    }
  }
}

/// Android's Private DNS as the phone has it.
enum PrivateDnsKind {
  /// Not readable (Android 8 or older) or unknown.
  unknown,
  off,

  /// "Automatic": the network's DNS, encrypted when it can be.
  automatic,

  /// A family filter host the guide suggests.
  family,

  /// Some other host.
  other,
}

/// Family DNS hosts for Android's Private DNS (Settings → Network →
/// Private DNS). The first one is what the guide suggests.
const familyPrivateDnsHosts = [
  'family.cloudflare-dns.com',
  'family-filter-dns.cleanbrowsing.org',
  'adult-filter-dns.cleanbrowsing.org',
];

PrivateDnsKind privateDnsKind(String? mode, String? host) {
  switch (mode) {
    case 'off':
      return PrivateDnsKind.off;
    case 'opportunistic':
      return PrivateDnsKind.automatic;
    case 'hostname':
      final h = host?.trim().toLowerCase() ?? '';
      return familyPrivateDnsHosts.contains(h)
          ? PrivateDnsKind.family
          : PrivateDnsKind.other;
    default:
      return PrivateDnsKind.unknown;
  }
}
