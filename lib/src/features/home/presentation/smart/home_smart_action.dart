import 'package:flutter/material.dart';

import '../../../smart/data/smart_event_types.dart';

enum HomeSmartActionDestination { prayer, kaza, amal, dhikr, stats }

class HomeSmartAction {
  const HomeSmartAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.reason,
    required this.ctaLabel,
    required this.destination,
    this.recommendationType,
    this.reasonCode,
    this.targetType,
    this.targetId,
    this.targetTitleSnapshot,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String reason;
  final String ctaLabel;
  final HomeSmartActionDestination destination;
  
  final SmartRecommendationType? recommendationType;
  final SmartReasonCode? reasonCode;
  final SmartItemType? targetType;
  final String? targetId;
  final String? targetTitleSnapshot;
}
