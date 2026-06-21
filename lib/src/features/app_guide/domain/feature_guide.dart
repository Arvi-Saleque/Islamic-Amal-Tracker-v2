import 'package:flutter/material.dart';

import '../../../core/onboarding/domain/showcase_tour_id.dart';

class FeatureCategory {
  const FeatureCategory({
    required this.id,
    required this.icon,
    required this.title,
    required this.description,
    required this.colorAccent,
  });

  final String id;
  final IconData icon;
  final String title;
  final String description;
  final Color colorAccent;
}

class FeatureCategoryDetail {
  const FeatureCategoryDetail({
    required this.categoryId,
    required this.description,
    required this.capabilities,
    required this.navigationFlow,
    required this.steps,
    required this.faqs,
    this.relatedTourId,
  });

  final String categoryId;
  final String description;
  final List<String> capabilities;
  final List<String> navigationFlow;
  final List<FeatureStep> steps;
  final List<FeatureFaq> faqs;
  final ShowcaseTourId? relatedTourId;
}

class FeatureStep {
  const FeatureStep({
    required this.title,
    this.icon,
  });

  final String title;
  final IconData? icon;
}

class FeatureFaq {
  const FeatureFaq({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;
}

enum TutorialLevel {
  beginner,
  intermediate,
  advanced,
}

class TutorialVideo {
  const TutorialVideo({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.durationStr,
    required this.level,
    this.videoUrl,
    this.showcaseTourId,
    this.isNew = false,
  });

  final String id;
  final String categoryId;
  final String title;
  final String durationStr;
  final TutorialLevel level;
  final String? videoUrl;
  final ShowcaseTourId? showcaseTourId;
  final bool isNew;
}
