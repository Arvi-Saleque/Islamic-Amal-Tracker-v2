class AmalWidgetSnapshot {
  const AmalWidgetSnapshot({
    required this.snapshotDateIso,
    required this.localeCode,
    required this.title,
    required this.remainingLabel,
    required this.pendingItems,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.bgColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.borderColor,
    this.doneCount = 0,
    this.totalCount = 0,
    this.progressLabel = '',
  });

  final String snapshotDateIso;
  final String localeCode;
  final String title;
  final String remainingLabel;
  final List<AmalWidgetItem> pendingItems;
  final String emptyTitle;
  final String emptySubtitle;
  final String bgColor;
  final String primaryTextColor;
  final String secondaryTextColor;
  final String accentColor;
  final String borderColor;

  /// Items done today / items due today (the header shows "3/7" and a bar).
  final int doneCount;
  final int totalCount;

  /// [doneCount]/[totalCount] in the app's digits, e.g. "৩/৭".
  final String progressLabel;

  Map<String, dynamic> toJson() {
    return {
      'snapshotDateIso': snapshotDateIso,
      'localeCode': localeCode,
      'title': title,
      'remainingLabel': remainingLabel,
      'pendingItems': pendingItems.map((item) => item.toJson()).toList(),
      'emptyTitle': emptyTitle,
      'emptySubtitle': emptySubtitle,
      'bgColor': bgColor,
      'primaryTextColor': primaryTextColor,
      'secondaryTextColor': secondaryTextColor,
      'accentColor': accentColor,
      'borderColor': borderColor,
      'doneCount': doneCount,
      'totalCount': totalCount,
      'progressLabel': progressLabel,
    };
  }

  factory AmalWidgetSnapshot.fromJson(Map<String, dynamic> json) {
    return AmalWidgetSnapshot(
      snapshotDateIso: json['snapshotDateIso'] as String? ?? '',
      localeCode: json['localeCode'] as String? ?? 'en',
      title: json['title'] as String? ?? 'AMAL',
      remainingLabel: json['remainingLabel'] as String? ?? '',
      pendingItems: (json['pendingItems'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(AmalWidgetItem.fromJson)
          .toList(),
      emptyTitle: json['emptyTitle'] as String? ?? 'All completed',
      emptySubtitle: json['emptySubtitle'] as String? ?? 'Open app',
      bgColor: json['bgColor'] as String? ?? '#F7F6F1',
      primaryTextColor: json['primaryTextColor'] as String? ?? '#1F2937',
      secondaryTextColor: json['secondaryTextColor'] as String? ?? '#4B5563',
      accentColor: json['accentColor'] as String? ?? '#E4B007',
      borderColor: json['borderColor'] as String? ?? '#E6E3DA',
      doneCount: json['doneCount'] as int? ?? 0,
      totalCount: json['totalCount'] as int? ?? 0,
      progressLabel: json['progressLabel'] as String? ?? '',
    );
  }
}

class AmalWidgetItem {
  const AmalWidgetItem({
    required this.trackerItemId,
    required this.title,
    required this.categoryName,
  });

  final String trackerItemId;
  final String title;
  final String? categoryName;

  Map<String, dynamic> toJson() {
    return {
      'trackerItemId': trackerItemId,
      'title': title,
      'categoryName': categoryName,
    };
  }

  factory AmalWidgetItem.fromJson(Map<String, dynamic> json) {
    return AmalWidgetItem(
      trackerItemId: json['trackerItemId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      categoryName: json['categoryName'] as String?,
    );
  }
}
