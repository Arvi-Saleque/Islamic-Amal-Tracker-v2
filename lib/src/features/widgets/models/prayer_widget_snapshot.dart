import 'package:flutter/material.dart';

class PrayerWidgetSnapshot {
  final String fardCompactActionLabel;
  final String fardCompactCompletedLabel;
  final String openPrayerCompactLabel;
  final String nextPrayerCompactPrefix;
  final String timeRemainingPrefix;

  const PrayerWidgetSnapshot({
    required this.localeCode,
    required this.themeMode,
    this.backgroundColor = '#161410',
    this.primaryTextColor = '#F8F4E8',
    this.secondaryTextColor = '#C8BFB0',
    this.accentColor = '#D4AF37',
    this.borderColor = '#2C2415',
    this.secondarySurfaceColor = '#1E1A14',
    this.inverseTextColor = '#1A101E',
    this.disabledColor = '#A08D9E',
    this.progressTrackColor = '#2C2415',
    this.dangerColor = '#EF4444',
    this.isDark = true,
    required this.isCurrentFardActive,
    required this.currentPrayerKey,
    required this.currentPrayerLabel,
    required this.currentPrayerStartText,
    required this.currentPrayerEndText,
    required this.nextPrayerKey,
    required this.nextPrayerLabel,
    required this.nextPrayerTimeText,
    required this.nextPrayerPrefix,
    required this.nextPrayerText,
    required this.fardCompactActionLabel,
    required this.fardCompactCompletedLabel,
    required this.openPrayerCompactLabel,
    required this.nextPrayerCompactPrefix,
    required this.timeRemainingPrefix,
    required this.fardActionLabel,
    required this.undoLabel,
    required this.openAppLabel,
    required this.currentParts,
    required this.prayers,
    required this.todayFardStatuses,
    required this.missedPrayersText,
    required this.snapshotDateIso,
    required this.lastUpdatedIso,
    this.rowFardLabel = 'FARD:',
    this.rowExtraLabel = 'EXTRA:',
    this.rowMissedLabel = 'MISSED:',
    this.fardJamaahShort = 'J',
    this.fardAwalShort = 'A',
    this.fardLateShort = 'L',
    this.fardTakbirUlaShort = 'T',
    this.fardMasbuqShort = 'M',
    this.fardButtons = defaultFardButtons,
    this.missedTracking,
    this.needsLocation = false,
  });

  /// No location set: the app has no prayer times, so the widgets ask for a
  /// location (a tap opens the location setup) instead of prayer windows.
  final bool needsLocation;

  /// Jamaat, Awwal, Late.
  static const defaultFardButtons = ['fard_jamaah', 'fard_awal', 'fard_late'];

  /// The fard buttons in order (gender plan, 2026-11-17: a woman has no
  /// `fard_jamaah`). The widget-calculated days keep them (engine template).
  final List<String> fardButtons;

  /// Row labels and the short Jamaat / Awwal / Late buttons of the large
  /// widget, in the app's language (they were fixed English in the layout).
  final String rowFardLabel;
  final String rowExtraLabel;
  final String rowMissedLabel;
  final String fardJamaahShort;
  final String fardAwalShort;
  final String fardLateShort;

  /// Short labels of the takbir-e-ula and masbuq buttons (jamaat split on).
  final String fardTakbirUlaShort;
  final String fardMasbuqShort;

  /// Today's fard deadlines, so the widget lists missed prayers live (a fard
  /// is missed once its deadline passed without a mark), the same rule as
  /// widget-calculated days: `{deadlines: {key: millis}, labels: {key:
  /// label}, none: text}`. Null on error snapshots.
  final Map<String, Object?>? missedTracking;

  final String localeCode;
  final String themeMode;
  final String backgroundColor;
  final String primaryTextColor;
  final String secondaryTextColor;
  final String accentColor;
  final String borderColor;
  final String secondarySurfaceColor;
  final String inverseTextColor;
  final String disabledColor;
  final String progressTrackColor;
  final String dangerColor;
  final bool isDark;

  final bool isCurrentFardActive;
  final String currentPrayerKey;
  final String currentPrayerLabel;
  final String currentPrayerStartText;
  final String currentPrayerEndText;
  final String nextPrayerKey;
  final String nextPrayerLabel;
  final String nextPrayerTimeText;
  final String nextPrayerPrefix;
  final String nextPrayerText;
  final String fardActionLabel;
  final String undoLabel;
  final String openAppLabel;
  final List<PrayerWidgetPartSnapshot> currentParts;
  final List<PrayerWidgetPrayerSnapshot> prayers;
  final List<PrayerFardStatusSnapshot> todayFardStatuses;
  final String missedPrayersText;
  final String snapshotDateIso;
  final String lastUpdatedIso;

  Map<String, dynamic> toJson() {
    return {
      'localeCode': localeCode,
      'themeMode': themeMode,
      'backgroundColor': backgroundColor,
      'primaryTextColor': primaryTextColor,
      'secondaryTextColor': secondaryTextColor,
      'accentColor': accentColor,
      'borderColor': borderColor,
      'secondarySurfaceColor': secondarySurfaceColor,
      'inverseTextColor': inverseTextColor,
      'disabledColor': disabledColor,
      'progressTrackColor': progressTrackColor,
      'dangerColor': dangerColor,
      'isDark': isDark,
      'isCurrentFardActive': isCurrentFardActive,
      'currentPrayerKey': currentPrayerKey,
      'currentPrayerLabel': currentPrayerLabel,
      'currentPrayerStartText': currentPrayerStartText,
      'currentPrayerEndText': currentPrayerEndText,
      'nextPrayerKey': nextPrayerKey,
      'nextPrayerLabel': nextPrayerLabel,
      'nextPrayerTimeText': nextPrayerTimeText,
      'nextPrayerPrefix': nextPrayerPrefix,
      'nextPrayerText': nextPrayerText,
      'fardActionLabel': fardActionLabel,
      'fardCompactActionLabel': fardCompactActionLabel,
      'fardCompactCompletedLabel': fardCompactCompletedLabel,
      'openPrayerCompactLabel': openPrayerCompactLabel,
      'nextPrayerCompactPrefix': nextPrayerCompactPrefix,
      'timeRemainingPrefix': timeRemainingPrefix,
      'undoLabel': undoLabel,
      'openAppLabel': openAppLabel,
      'currentParts': currentParts.map((part) => part.toJson()).toList(),
      'prayers': prayers.map((prayer) => prayer.toJson()).toList(),
      'todayFardStatuses': todayFardStatuses
          .map((status) => status.toJson())
          .toList(),
      'missedPrayersText': missedPrayersText,
      'snapshotDateIso': snapshotDateIso,
      'lastUpdatedIso': lastUpdatedIso,
      'rowFardLabel': rowFardLabel,
      'rowExtraLabel': rowExtraLabel,
      'rowMissedLabel': rowMissedLabel,
      'fardJamaahShort': fardJamaahShort,
      'fardAwalShort': fardAwalShort,
      'fardLateShort': fardLateShort,
      'fardTakbirUlaShort': fardTakbirUlaShort,
      'fardMasbuqShort': fardMasbuqShort,
      'fardButtons': fardButtons,
      'missedTracking': ?missedTracking,
      'needsLocation': needsLocation,
    };
  }

  factory PrayerWidgetSnapshot.fromJson(Map<String, dynamic> json) {
    final bg = json['backgroundColor'] as String? ?? '#161410';
    final isDarkVal = json['isDark'] is bool
        ? json['isDark'] as bool
        : _isDarkHex(bg);

    return PrayerWidgetSnapshot(
      localeCode: json['localeCode'] as String? ?? 'en',
      themeMode: json['themeMode'] as String? ?? 'iamLight',
      backgroundColor: bg,
      primaryTextColor: json['primaryTextColor'] as String? ?? '#F8F4E8',
      secondaryTextColor: json['secondaryTextColor'] as String? ?? '#C8BFB0',
      accentColor: json['accentColor'] as String? ?? '#D4AF37',
      borderColor: json['borderColor'] as String? ?? '#2C2415',
      secondarySurfaceColor:
          json['secondarySurfaceColor'] as String? ?? '#1E1A14',
      inverseTextColor: json['inverseTextColor'] as String? ?? '#1A101E',
      disabledColor: json['disabledColor'] as String? ?? '#A08D9E',
      progressTrackColor: json['progressTrackColor'] as String? ?? '#2C2415',
      dangerColor: json['dangerColor'] as String? ?? '#EF4444',
      isDark: isDarkVal,
      isCurrentFardActive: json['isCurrentFardActive'] as bool? ?? false,
      currentPrayerKey: json['currentPrayerKey'] as String? ?? '',
      currentPrayerLabel: json['currentPrayerLabel'] as String? ?? 'Prayer',
      currentPrayerStartText: json['currentPrayerStartText'] as String? ?? '--',
      currentPrayerEndText: json['currentPrayerEndText'] as String? ?? '--',
      nextPrayerKey: json['nextPrayerKey'] as String? ?? '',
      nextPrayerLabel: json['nextPrayerLabel'] as String? ?? '',
      nextPrayerTimeText: json['nextPrayerTimeText'] as String? ?? '',
      nextPrayerPrefix: json['nextPrayerPrefix'] as String? ?? 'Next',
      nextPrayerText: json['nextPrayerText'] as String? ?? '',
      fardCompactActionLabel:
          json['fardCompactActionLabel'] as String? ?? 'Mark Fard',
      fardCompactCompletedLabel:
          json['fardCompactCompletedLabel'] as String? ?? 'Fard Done ✓',
      openPrayerCompactLabel:
          json['openPrayerCompactLabel'] as String? ?? 'Open Prayer',
      nextPrayerCompactPrefix:
          json['nextPrayerCompactPrefix'] as String? ?? 'Next',
      timeRemainingPrefix:
          json['timeRemainingPrefix'] as String? ?? 'Remaining',
      fardActionLabel: json['fardActionLabel'] as String? ?? 'Open app',
      undoLabel: json['undoLabel'] as String? ?? 'Undo',
      openAppLabel: json['openAppLabel'] as String? ?? 'Open app',
      currentParts: (json['currentParts'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PrayerWidgetPartSnapshot.fromJson)
          .toList(),
      prayers: (json['prayers'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PrayerWidgetPrayerSnapshot.fromJson)
          .toList(),
      todayFardStatuses:
          (json['todayFardStatuses'] as List<dynamic>? ?? const [])
              .whereType<Map<String, dynamic>>()
              .map(PrayerFardStatusSnapshot.fromJson)
              .toList(),
      missedPrayersText: json['missedPrayersText'] as String? ?? '',
      snapshotDateIso: json['snapshotDateIso'] as String? ?? '',
      lastUpdatedIso:
          json['lastUpdatedIso'] as String? ?? DateTime.now().toIso8601String(),
      rowFardLabel: json['rowFardLabel'] as String? ?? 'FARD:',
      rowExtraLabel: json['rowExtraLabel'] as String? ?? 'EXTRA:',
      rowMissedLabel: json['rowMissedLabel'] as String? ?? 'MISSED:',
      fardJamaahShort: json['fardJamaahShort'] as String? ?? 'J',
      fardAwalShort: json['fardAwalShort'] as String? ?? 'A',
      fardLateShort: json['fardLateShort'] as String? ?? 'L',
      fardTakbirUlaShort: json['fardTakbirUlaShort'] as String? ?? 'T',
      fardMasbuqShort: json['fardMasbuqShort'] as String? ?? 'M',
      fardButtons: json['fardButtons'] is List
          ? [
              for (final type in json['fardButtons'] as List)
                if (type is String) type,
            ]
          : defaultFardButtons,
      missedTracking: json['missedTracking'] is Map
          ? Map<String, Object?>.from(json['missedTracking'] as Map)
          : null,
      needsLocation: json['needsLocation'] as bool? ?? false,
    );
  }
}

bool _isDarkHex(String hexStr) {
  final cleanHex = hexStr.replaceFirst('#', '');
  if (cleanHex.length != 6 && cleanHex.length != 8) return true;
  final value = int.parse(cleanHex, radix: 16);
  final color = cleanHex.length == 6 ? Color(0xFF000000 | value) : Color(value);
  return color.computeLuminance() < 0.45;
}

class PrayerWidgetPartSnapshot {
  final String compactActionLabel;
  final String compactCompletedLabel;

  const PrayerWidgetPartSnapshot({
    required this.id,
    required this.prayerKey,
    required this.type,
    required this.label,
    required this.rakat,
    required this.status,
    required this.compactActionLabel,
    required this.compactCompletedLabel,
    required this.actionLabel,
    required this.completedActionLabel,
    required this.isPrimary,
    required this.isActionEnabled,
    this.dateIso,
  });

  final String id;
  final String prayerKey;
  final String type;
  final String label;
  final int? rakat;
  final String status;
  final String actionLabel;
  final String completedActionLabel;
  final bool isPrimary;
  final bool isActionEnabled;

  /// Prayer day this part belongs to (`yyyy-MM-dd`) when it differs from the
  /// snapshot's own date — e.g. yesterday's Isha/Witr shown in the early
  /// morning, which are still valid until Fajr. `null` means the snapshot
  /// date.
  final String? dateIso;

  PrayerWidgetPartSnapshot copyWith({String? status, bool? isActionEnabled}) {
    return PrayerWidgetPartSnapshot(
      id: id,
      prayerKey: prayerKey,
      type: type,
      label: label,
      rakat: rakat,
      status: status ?? this.status,
      compactActionLabel: compactActionLabel,
      compactCompletedLabel: compactCompletedLabel,
      actionLabel: actionLabel,
      completedActionLabel: completedActionLabel,
      isPrimary: isPrimary,
      isActionEnabled: isActionEnabled ?? this.isActionEnabled,
      dateIso: dateIso,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'prayerKey': prayerKey,
      if (dateIso != null) 'dateIso': dateIso,
      'type': type,
      'label': label,
      'rakat': rakat,
      'status': status,
      'actionLabel': actionLabel,
      'completedActionLabel': completedActionLabel,
      'compactActionLabel': compactActionLabel,
      'compactCompletedLabel': compactCompletedLabel,
      'isPrimary': isPrimary,
      'isActionEnabled': isActionEnabled,
    };
  }

  factory PrayerWidgetPartSnapshot.fromJson(Map<String, dynamic> json) {
    return PrayerWidgetPartSnapshot(
      id: json['id'] as String? ?? '',
      prayerKey: json['prayerKey'] as String? ?? '',
      type: json['type'] as String? ?? '',
      label: json['label'] as String? ?? '',
      rakat: json['rakat'] as int?,
      status: json['status'] as String? ?? 'not_marked',
      compactActionLabel:
          json['compactActionLabel'] as String? ??
          json['actionLabel'] as String? ??
          '',
      compactCompletedLabel:
          json['compactCompletedLabel'] as String? ??
          json['completedActionLabel'] as String? ??
          '',
      actionLabel:
          json['actionLabel'] as String? ?? json['label'] as String? ?? '',
      completedActionLabel:
          json['completedActionLabel'] as String? ??
          json['label'] as String? ??
          '',
      isPrimary: json['isPrimary'] as bool? ?? false,
      isActionEnabled: json['isActionEnabled'] as bool? ?? false,
      dateIso: json['dateIso'] as String?,
    );
  }
}

class PrayerWidgetPrayerSnapshot {
  const PrayerWidgetPrayerSnapshot({
    required this.prayerKey,
    required this.prayerLabel,
    required this.startText,
    required this.endText,
    required this.startMillis,
    required this.endMillis,
    required this.isJumuah,
    required this.parts,
    this.waqtEndMillis = 0,
  });

  final String prayerKey;
  final String prayerLabel;
  final String startText;
  final String endText;
  final int startMillis;
  final int endMillis;
  final bool isJumuah;
  final List<PrayerWidgetPartSnapshot> parts;

  /// When the window's shown time ends: a fard prayer's waqt end (it becomes
  /// qaza), any other window's own end; 0 = unknown. The widgets' countdown
  /// and bar run to it, [endMillis] still says when the window gives way.
  final int waqtEndMillis;

  Map<String, dynamic> toJson() {
    return {
      'prayerKey': prayerKey,
      'prayerLabel': prayerLabel,
      'startText': startText,
      'endText': endText,
      'startMillis': startMillis,
      'endMillis': endMillis,
      'isJumuah': isJumuah,
      'parts': parts.map((part) => part.toJson()).toList(),
      'waqtEndMillis': waqtEndMillis,
    };
  }

  factory PrayerWidgetPrayerSnapshot.fromJson(Map<String, dynamic> json) {
    return PrayerWidgetPrayerSnapshot(
      prayerKey: json['prayerKey'] as String? ?? '',
      prayerLabel: json['prayerLabel'] as String? ?? '',
      startText: json['startText'] as String? ?? '--',
      endText: json['endText'] as String? ?? '--',
      startMillis: json['startMillis'] as int? ?? 0,
      endMillis: json['endMillis'] as int? ?? 0,
      isJumuah: json['isJumuah'] as bool? ?? false,
      parts: (json['parts'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PrayerWidgetPartSnapshot.fromJson)
          .toList(),
      waqtEndMillis: json['waqtEndMillis'] as int? ?? 0,
    );
  }
}

class PrayerFardStatusSnapshot {
  const PrayerFardStatusSnapshot({
    required this.prayerKey,
    required this.shortLabel,
    required this.status,
    required this.isCurrent,
  });

  final String prayerKey;
  final String shortLabel;
  final String status;
  final bool isCurrent;

  Map<String, dynamic> toJson() {
    return {
      'prayerKey': prayerKey,
      'shortLabel': shortLabel,
      'status': status,
      'isCurrent': isCurrent,
    };
  }

  factory PrayerFardStatusSnapshot.fromJson(Map<String, dynamic> json) {
    return PrayerFardStatusSnapshot(
      prayerKey: json['prayerKey'] as String? ?? '',
      shortLabel: json['shortLabel'] as String? ?? '',
      status: json['status'] as String? ?? 'not_marked',
      isCurrent: json['isCurrent'] as bool? ?? false,
    );
  }
}
