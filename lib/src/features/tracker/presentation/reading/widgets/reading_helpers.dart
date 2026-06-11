import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';
import '../../../../../core/utils/app_time_formatter.dart';

String shortReadingDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String longReadingDate(BuildContext context, DateTime date) {
  final l10n = AppLocalizations.of(context);
  final formatted = intl.DateFormat.yMMMMEEEEd(l10n.localeName).format(date);
  return AppTimeFormatter.localizeDigits(formatted, l10n.localeName);
}

String numberText(double value) {
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toStringAsFixed(1);
}

ReadingUnit readingUnitFromValue(String? value) {
  for (final unit in ReadingUnit.values) {
    if (unit.value == value) {
      return unit;
    }
  }
  return ReadingUnit.pages;
}

ReadingType readingTypeFromValue(String? value) {
  for (final type in ReadingType.values) {
    if (type.value == value) {
      return type;
    }
  }
  return ReadingType.custom;
}

ReadingType inferReadingTypeForItem({
  required TrackerItem item,
  TrackerCategory? category,
  ReadingLog? log,
}) {
  if (log?.readingType != null) {
    return readingTypeFromValue(log!.readingType);
  }

  Map<String, dynamic> metadata = {};
  if (item.metadataJson != null && item.metadataJson!.isNotEmpty) {
    try {
      metadata = jsonDecode(item.metadataJson!) as Map<String, dynamic>;
    } catch (_) {}
  }

  if (metadata['readingType'] != null) {
    return readingTypeFromValue(metadata['readingType'] as String?);
  }

  final name = (category?.name ?? '').toLowerCase();
  final title = item.title.toLowerCase();

  if (name.contains('quran') ||
      name.contains('কুরআন') ||
      title.contains('quran') ||
      title.contains('কুরআন')) {
    return ReadingType.quran;
  }
  if (name.contains('hadith') ||
      name.contains('হাদিস') ||
      title.contains('hadith') ||
      title.contains('হাদিস') ||
      title.contains('bukhari') ||
      title.contains('muslim')) {
    return ReadingType.hadith;
  }
  if (name.contains('tafsir') ||
      name.contains('তাফসির') ||
      title.contains('tafsir') ||
      title.contains('তাফসির')) {
    return ReadingType.tafsir;
  }
  if (name.contains('seerah') ||
      name.contains('সিরাহ') ||
      title.contains('seerah') ||
      title.contains('সিরাহ')) {
    return ReadingType.seerah;
  }
  if (name.contains('islamic book') ||
      name.contains('book') ||
      name.contains('বই') ||
      title.contains('islamic book') ||
      title.contains('book') ||
      title.contains('বই')) {
    return ReadingType.islamicBook;
  }

  return ReadingType.custom;
}

TrackerCategory? findReadingCategory(
  List<TrackerCategory> categories,
  String id,
) {
  for (final category in categories) {
    if (category.id == id) {
      return category;
    }
  }
  return null;
}

double readingTargetFor(TrackerItem item, ReadingLog? log) {
  return log?.targetValue ?? item.targetValue ?? 0;
}

double readingProgressFor(TrackerItem item, ReadingLog? log) {
  final completed = log?.completedValue ?? 0;
  final target = log?.targetValue ?? item.targetValue ?? 0;
  if (target > 0) {
    return (completed / target).clamp(0.0, 1.0);
  }
  if (completed > 0) {
    return 1.0;
  }
  return 0.0;
}

extension ReadingUnitLabel on ReadingUnit {
  String label(AppLocalizations l10n) {
    return switch (this) {
      ReadingUnit.pages => l10n.pages,
      ReadingUnit.minutes => l10n.minutes,
      ReadingUnit.ayah => l10n.ayah,
      ReadingUnit.surah => l10n.surah,
      ReadingUnit.juz => l10n.juz,
      ReadingUnit.chapters => l10n.chapters,
      ReadingUnit.hadithCount => l10n.hadithCount,
      ReadingUnit.custom => l10n.custom,
    };
  }
}

extension ReadingTypeLabel on ReadingType {
  String label(AppLocalizations l10n) {
    return switch (this) {
      ReadingType.quran => l10n.quran,
      ReadingType.hadith => l10n.hadith,
      ReadingType.tafsir => l10n.tafsir,
      ReadingType.seerah => l10n.seerah,
      ReadingType.islamicBook => l10n.islamicBook,
      ReadingType.custom => l10n.custom,
    };
  }
}
