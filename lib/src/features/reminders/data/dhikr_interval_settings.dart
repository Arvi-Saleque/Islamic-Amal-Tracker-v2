import 'dart:convert';

/// The two interval reminders. Native code uses the same ids
/// (`DhikrIntervalKind.kt`).
enum DhikrIntervalKind {
  durood('durood'),
  istighfar('istighfar');

  const DhikrIntervalKind(this.id);

  final String id;

  /// app_settings key holding this kind's settings as JSON.
  String get settingKey => 'dhikr_interval.$id';
}

/// A time range without reminders, as minutes of the day. An end before the
/// start runs past midnight.
class DhikrQuietSlot {
  const DhikrQuietSlot({required this.startMinute, required this.endMinute});

  final int startMinute;
  final int endMinute;

  Map<String, Object?> toJson() => {'start': startMinute, 'end': endMinute};

  static DhikrQuietSlot? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final start = json['start'];
    final end = json['end'];
    if (start is! num || end is! num) return null;
    final s = start.toInt();
    final e = end.toInt();
    if (s < 0 || s >= 24 * 60 || e < 0 || e >= 24 * 60) return null;
    return DhikrQuietSlot(startMinute: s, endMinute: e);
  }

  @override
  bool operator ==(Object other) =>
      other is DhikrQuietSlot &&
      other.startMinute == startMinute &&
      other.endMinute == endMinute;

  @override
  int get hashCode => Object.hash(startMinute, endMinute);
}

/// What one day's reminders of a kind have to add up to, so the dhikr's
/// target can be the reminders × the count per tap (the user's rule,
/// 2026-11-24). Changed settings on a day keep what the reminders before
/// the change planned: [base] up to [from], the new settings after it.
class DhikrIntervalDayLedger {
  const DhikrIntervalDayLedger({
    required this.date,
    required this.base,
    required this.from,
  });

  final DateTime date;
  final int base;
  final DateTime from;

  Map<String, Object?> toJson() => {
    'date': _dateKey(date),
    'base': base,
    'from': from.millisecondsSinceEpoch,
  };

  static DhikrIntervalDayLedger? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final date = DateTime.tryParse('${json['date']}');
    final base = json['base'];
    final from = json['from'];
    if (date == null || base is! num || from is! num) return null;
    return DhikrIntervalDayLedger(
      date: DateTime(date.year, date.month, date.day),
      base: base.toInt(),
      from: DateTime.fromMillisecondsSinceEpoch(from.toInt()),
    );
  }

  bool isFor(DateTime day) => _dateKey(day) == _dateKey(date);
}

String _dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Settings of one Durood/Istighfar reminder. Reminders start after Fajr
/// begins and repeat every [intervalMinutes] until [endMinute] (bedtime).
class DhikrIntervalSettings {
  const DhikrIntervalSettings({
    required this.kind,
    this.enabled = true,
    this.intervalMinutes = defaultIntervalMinutes,
    this.endMinute = defaultEndMinute,
    this.quietSlots = const [],
    this.audio = true,
    this.fullScreen = true,
    this.countPerTap = defaultCountPerTap,
    this.trackerItemId,
    this.message,
    this.dayLedger,
  });

  static const defaultIntervalMinutes = 30;
  static const defaultEndMinute = 22 * 60;
  static const defaultCountPerTap = 11;
  static const minIntervalMinutes = 15;
  static const maxIntervalMinutes = 240;
  static const maxQuietSlots = 3;
  static const maxCountPerTap = 1000;
  static const maxMessageLength = 200;
  static const intervalPresets = [30, 45, 60, 90, 120, 180];

  final DhikrIntervalKind kind;
  final bool enabled;
  final int intervalMinutes;
  final int endMinute;
  final List<DhikrQuietSlot> quietSlots;

  /// `true` plays the kind's sound; `false` is a silent notification.
  final bool audio;

  /// Cover the lock screen like a full-screen reminder. While the phone is
  /// in use Android shows a banner at the top either way.
  final bool fullScreen;

  /// What one tap on "Recited" adds to the tracker.
  final int countPerTap;

  /// The dhikr tracker item "Recited" adds to.
  final String? trackerItemId;

  /// The user's own notification text; null shows the app's text.
  final String? message;

  /// What the reminders planned before the settings changed on a day
  /// (`dhikrIntervalDayTarget`); null when they did not change today.
  final DhikrIntervalDayLedger? dayLedger;

  DhikrIntervalSettings copyWith({
    bool? enabled,
    int? intervalMinutes,
    int? endMinute,
    List<DhikrQuietSlot>? quietSlots,
    bool? audio,
    bool? fullScreen,
    int? countPerTap,
    String? trackerItemId,
    String? message,
    bool clearMessage = false,
    DhikrIntervalDayLedger? dayLedger,
  }) {
    return DhikrIntervalSettings(
      kind: kind,
      enabled: enabled ?? this.enabled,
      intervalMinutes: clampInterval(intervalMinutes ?? this.intervalMinutes),
      endMinute: endMinute ?? this.endMinute,
      quietSlots: quietSlots ?? this.quietSlots,
      audio: audio ?? this.audio,
      fullScreen: fullScreen ?? this.fullScreen,
      countPerTap: clampCount(countPerTap ?? this.countPerTap),
      trackerItemId: trackerItemId ?? this.trackerItemId,
      message: clearMessage
          ? null
          : cleanMessage(message) ?? (message == null ? this.message : null),
      dayLedger: dayLedger ?? this.dayLedger,
    );
  }

  /// Trimmed and cut to [maxMessageLength]; empty becomes null.
  static String? cleanMessage(Object? text) {
    if (text is! String) return null;
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;
    return trimmed.length > maxMessageLength
        ? trimmed.substring(0, maxMessageLength)
        : trimmed;
  }

  static int clampInterval(int minutes) =>
      minutes.clamp(minIntervalMinutes, maxIntervalMinutes);

  static int clampCount(int count) => count.clamp(1, maxCountPerTap);

  Map<String, Object?> toJson() => {
    'enabled': enabled,
    'intervalMinutes': intervalMinutes,
    'endMinute': endMinute,
    'quietSlots': [for (final slot in quietSlots) slot.toJson()],
    'audio': audio,
    'fullScreen': fullScreen,
    'countPerTap': countPerTap,
    if (trackerItemId != null) 'trackerItemId': trackerItemId,
    if (message != null) 'message': message,
    if (dayLedger != null) 'dayLedger': dayLedger!.toJson(),
  };

  String encode() => jsonEncode(toJson());

  /// Whether [other] plans other reminders or counts (what today's target
  /// depends on), not only another sound, screen or text.
  bool plansDifferently(DhikrIntervalSettings other) {
    if (other.enabled != enabled ||
        other.intervalMinutes != intervalMinutes ||
        other.endMinute != endMinute ||
        other.countPerTap != countPerTap ||
        other.quietSlots.length != quietSlots.length) {
      return true;
    }
    for (var i = 0; i < quietSlots.length; i++) {
      if (other.quietSlots[i] != quietSlots[i]) return true;
    }
    return false;
  }

  /// Reads stored settings; anything missing or broken falls back to the
  /// defaults, so a bad value never breaks the screen.
  static DhikrIntervalSettings decode(DhikrIntervalKind kind, String? raw) {
    final defaults = DhikrIntervalSettings(kind: kind);
    if (raw == null || raw.trim().isEmpty) return defaults;
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return defaults;
      int intOr(String key, int fallback) {
        final value = json[key];
        return value is num ? value.toInt() : fallback;
      }

      final end = intOr('endMinute', defaultEndMinute);
      final rawSlots = json['quietSlots'];
      final slots = <DhikrQuietSlot>[
        if (rawSlots is List)
          for (final item in rawSlots) ?DhikrQuietSlot.tryFromJson(item),
      ];
      final trackerItemId = json['trackerItemId'];
      return DhikrIntervalSettings(
        kind: kind,
        enabled: json['enabled'] is bool
            ? json['enabled'] as bool
            : defaults.enabled,
        intervalMinutes: clampInterval(
          intOr('intervalMinutes', defaultIntervalMinutes),
        ),
        endMinute: end >= 0 && end < 24 * 60 ? end : defaultEndMinute,
        quietSlots: slots.take(maxQuietSlots).toList(growable: false),
        audio: json['audio'] != false,
        fullScreen: json['fullScreen'] is bool
            ? json['fullScreen'] as bool
            : defaults.fullScreen,
        countPerTap: clampCount(intOr('countPerTap', defaultCountPerTap)),
        trackerItemId: trackerItemId is String && trackerItemId.isNotEmpty
            ? trackerItemId
            : null,
        message: cleanMessage(json['message']),
        dayLedger: DhikrIntervalDayLedger.tryFromJson(json['dayLedger']),
      );
    } catch (_) {
      return defaults;
    }
  }
}

/// Notification texts in the user's language, rendered by the app because
/// native code has no access to the translations.
class DhikrIntervalNativeLabels {
  const DhikrIntervalNativeLabels({
    required this.duroodTitle,
    required this.duroodBody,
    required this.istighfarTitle,
    required this.istighfarBody,
    required this.bothTitle,
    required this.bothBody,
    required this.duroodDone,
    required this.istighfarDone,
    required this.notToday,
    required this.duroodAdded,
    required this.istighfarAdded,
    required this.channelSilent,
    required this.channelDurood,
    required this.channelIstighfar,
    required this.channelDescription,
    required this.close,
    this.duroodRecitedShort = '',
    this.istighfarRecitedShort = '',
    this.duroodShort = '',
    this.istighfarShort = '',
    this.localeCode = '',
  });

  final String duroodTitle;
  final String duroodBody;
  final String istighfarTitle;
  final String istighfarBody;
  final String bothTitle;
  final String bothBody;
  final String duroodDone;
  final String istighfarDone;
  final String notToday;
  final String duroodAdded;
  final String istighfarAdded;
  final String channelSilent;
  final String channelDurood;
  final String channelIstighfar;
  final String channelDescription;
  final String close;

  /// Shorter notification buttons, so Android does not cut them off:
  /// "Recited (+11)" when one kind is due, "Durood ✓" / "Istighfar ✓" when
  /// both are. Empty means the full label.
  final String duroodRecitedShort;
  final String istighfarRecitedShort;
  final String duroodShort;
  final String istighfarShort;

  /// The app's language, for the clock and digits on the native screen.
  final String localeCode;

  Map<String, Object?> toJson() => {
    'duroodTitle': duroodTitle,
    'duroodBody': duroodBody,
    'istighfarTitle': istighfarTitle,
    'istighfarBody': istighfarBody,
    'bothTitle': bothTitle,
    'bothBody': bothBody,
    'duroodDone': duroodDone,
    'istighfarDone': istighfarDone,
    'notToday': notToday,
    'duroodAdded': duroodAdded,
    'istighfarAdded': istighfarAdded,
    'channelSilent': channelSilent,
    'channelDurood': channelDurood,
    'channelIstighfar': channelIstighfar,
    'channelDescription': channelDescription,
    'close': close,
    'duroodRecitedShort': duroodRecitedShort,
    'istighfarRecitedShort': istighfarRecitedShort,
    'duroodShort': duroodShort,
    'istighfarShort': istighfarShort,
    'localeCode': localeCode,
  };
}

/// The JSON read by `DhikrIntervalConfig.parse` on the native side.
String buildDhikrIntervalNativeConfig(
  List<DhikrIntervalSettings> settings,
  DhikrIntervalNativeLabels labels,
) {
  return jsonEncode({
    'schemaVersion': 1,
    'rules': [
      for (final s in settings) {'kind': s.kind.id, ...s.toJson()},
    ],
    'labels': labels.toJson(),
  });
}
