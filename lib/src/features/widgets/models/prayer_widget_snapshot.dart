class PrayerWidgetSnapshot {
  final String fardCompactActionLabel;
  final String fardCompactCompletedLabel;
  final String openPrayerCompactLabel;
  final String nextPrayerCompactPrefix;
  final String timeRemainingPrefix;

  const PrayerWidgetSnapshot({
    required this.localeCode,
    required this.themeMode,
    required this.bgColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.borderColor,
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
    required this.fardLabel,
    required this.extraLabel,
    required this.missedLabel,
    required this.noneLabel,
    required this.jamaahShortLabel,
    required this.awalShortLabel,
    required this.lateShortLabel,
    required this.currentParts,
    required this.prayers,
    required this.todayFardStatuses,
    required this.missedPrayersText,
    required this.snapshotDateIso,
    required this.lastUpdatedIso,
  });

  final String localeCode;
  final String themeMode;
  final String bgColor;
  final String primaryTextColor;
  final String secondaryTextColor;
  final String accentColor;
  final String borderColor;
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
  final String fardLabel;
  final String extraLabel;
  final String missedLabel;
  final String noneLabel;
  final String jamaahShortLabel;
  final String awalShortLabel;
  final String lateShortLabel;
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
      'bgColor': bgColor,
      'primaryTextColor': primaryTextColor,
      'secondaryTextColor': secondaryTextColor,
      'accentColor': accentColor,
      'borderColor': borderColor,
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
      'fardLabel': fardLabel,
      'extraLabel': extraLabel,
      'missedLabel': missedLabel,
      'noneLabel': noneLabel,
      'jamaahShortLabel': jamaahShortLabel,
      'awalShortLabel': awalShortLabel,
      'lateShortLabel': lateShortLabel,
      'currentParts': currentParts.map((part) => part.toJson()).toList(),
      'prayers': prayers.map((prayer) => prayer.toJson()).toList(),
      'todayFardStatuses': todayFardStatuses
          .map((status) => status.toJson())
          .toList(),
      'missedPrayersText': missedPrayersText,
      'snapshotDateIso': snapshotDateIso,
      'lastUpdatedIso': lastUpdatedIso,
    };
  }

  factory PrayerWidgetSnapshot.fromJson(Map<String, dynamic> json) {
    return PrayerWidgetSnapshot(
      localeCode: json['localeCode'] as String? ?? 'en',
      themeMode: json['themeMode'] as String? ?? 'iamLight',
      bgColor: json['bgColor'] as String? ?? '#F7F6F1',
      primaryTextColor: json['primaryTextColor'] as String? ?? '#1F2937',
      secondaryTextColor: json['secondaryTextColor'] as String? ?? '#4B5563',
      accentColor: json['accentColor'] as String? ?? '#E4B007',
      borderColor: json['borderColor'] as String? ?? '#E6E3DA',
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
      fardLabel: json['fardLabel'] as String? ?? 'FARD',
      extraLabel: json['extraLabel'] as String? ?? 'EXTRA',
      missedLabel: json['missedLabel'] as String? ?? 'MISSED',
      noneLabel: json['noneLabel'] as String? ?? 'None',
      jamaahShortLabel: json['jamaahShortLabel'] as String? ?? 'J',
      awalShortLabel: json['awalShortLabel'] as String? ?? 'A',
      lateShortLabel: json['lateShortLabel'] as String? ?? 'L',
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
    );
  }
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

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'prayerKey': prayerKey,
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
  });

  final String prayerKey;
  final String prayerLabel;
  final String startText;
  final String endText;
  final int startMillis;
  final int endMillis;
  final bool isJumuah;
  final List<PrayerWidgetPartSnapshot> parts;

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
