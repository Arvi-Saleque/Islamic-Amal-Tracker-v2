import 'package:flutter/foundation.dart';

@immutable
class DhikirWidgetSnapshot {
  const DhikirWidgetSnapshot({
    required this.localeCode,
    required this.title,
    required this.subtitle,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.items,
    required this.bgColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.accentColor,
    required this.borderColor,
  });

  final String localeCode;
  final String title;
  final String subtitle;
  final String emptyTitle;
  final String emptySubtitle;
  final List<DhikirWidgetItem> items;
  final String bgColor;
  final String primaryTextColor;
  final String secondaryTextColor;
  final String accentColor;
  final String borderColor;

  Map<String, dynamic> toJson() => {
    'localeCode': localeCode,
    'title': title,
    'subtitle': subtitle,
    'emptyTitle': emptyTitle,
    'emptySubtitle': emptySubtitle,
    'items': items.map((e) => e.toJson()).toList(),
    'bgColor': bgColor,
    'primaryTextColor': primaryTextColor,
    'secondaryTextColor': secondaryTextColor,
    'accentColor': accentColor,
    'borderColor': borderColor,
  };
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
}
