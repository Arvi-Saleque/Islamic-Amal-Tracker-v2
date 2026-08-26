import 'package:flutter/foundation.dart';

@immutable
class DhikirWidgetSnapshot {
  const DhikirWidgetSnapshot({
    required this.snapshotDateIso,
    required this.localeCode,
    required this.title,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.items,
    required this.bgColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.borderColor,
  });

  final String snapshotDateIso;
  final String localeCode;
  final String title;
  final String emptyTitle;
  final String emptySubtitle;
  final List<DhikirWidgetItem> items;
  final String bgColor;
  final String primaryTextColor;
  final String secondaryTextColor;
  final String accentColor;
  final String borderColor;

  Map<String, dynamic> toJson() => {
    'snapshotDateIso': snapshotDateIso,
    'localeCode': localeCode,
    'title': title,
    'emptyTitle': emptyTitle,
    'emptySubtitle': emptySubtitle,
    'items': items.map((e) => e.toJson()).toList(),
    'bgColor': bgColor,
    'primaryTextColor': primaryTextColor,
    'secondaryTextColor': secondaryTextColor,
    'accentColor': accentColor,
    'borderColor': borderColor,
  };

  factory DhikirWidgetSnapshot.fromJson(Map<String, dynamic> json) {
    return DhikirWidgetSnapshot(
      snapshotDateIso: json['snapshotDateIso'] as String? ?? '',
      localeCode: json['localeCode'] as String? ?? 'en',
      title: json['title'] as String? ?? 'DHIKIR',
      emptyTitle: json['emptyTitle'] as String? ?? 'No Dhikir added',
      emptySubtitle: json['emptySubtitle'] as String? ?? 'Add from the app',
      items: (json['items'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(DhikirWidgetItem.fromJson)
          .toList(),
      bgColor: json['bgColor'] as String? ?? '#F7F6F1',
      primaryTextColor: json['primaryTextColor'] as String? ?? '#1F2937',
      secondaryTextColor: json['secondaryTextColor'] as String? ?? '#4B5563',
      accentColor: json['accentColor'] as String? ?? '#E4B007',
      borderColor: json['borderColor'] as String? ?? '#E6E3DA',
    );
  }
}

@immutable
class DhikirWidgetItem {
  const DhikirWidgetItem({
    required this.trackerItemId,
    required this.title,
    required this.categoryName,
    required this.completedCount,
    required this.targetCount,
  });

  final String trackerItemId;
  final String title;
  final String? categoryName;
  final int completedCount;
  final int? targetCount;

  Map<String, dynamic> toJson() => {
    'trackerItemId': trackerItemId,
    'title': title,
    'categoryName': categoryName,
    'completedCount': completedCount,
    'targetCount': targetCount,
  };

  factory DhikirWidgetItem.fromJson(Map<String, dynamic> json) {
    return DhikirWidgetItem(
      trackerItemId: json['trackerItemId'] as String? ?? '',
      title: json['title'] as String? ?? '',
      categoryName: json['categoryName'] as String?,
      completedCount: json['completedCount'] as int? ?? 0,
      targetCount: json['targetCount'] as int?,
    );
  }
}
