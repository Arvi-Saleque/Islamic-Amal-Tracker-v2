import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;

import '../../../../../core/database/app_database.dart';
import '../../../../../core/database/database_enums.dart';
import '../../../../../core/localization/generated/app_localizations.dart';

String shortReadingDate(DateTime date) {
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

String longReadingDate(BuildContext context, DateTime date) {
  return intl.DateFormat.yMMMMEEEEd(
    AppLocalizations.of(context).localeName,
  ).format(date);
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
  return ReadingType.quran;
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
