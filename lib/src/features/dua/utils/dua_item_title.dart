import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_enums.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/localization/generated/app_localizations.dart';
import '../../tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import '../../tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import '../../tracker/presentation/reading/utils/reading_l10n_helper.dart';
import 'dua_l10n_helper.dart';

// A dua added from the dua book is a tracker item that keeps the title of
// the language it was added in. When that is not the app's language now,
// the dua's name in the app's language is shown instead (2026-11-15/16):
// routine cards, the Amal page, the Amal and routine widgets. Stored
// titles are never changed (two phones may use two languages).

/// One dua of the dua book by id (null when it is gone).
final duaEntryByIdProvider = FutureProvider.family<DuaEntry?, String>((
  ref,
  duaId,
) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(
    db.duaEntries,
  )..where((e) => e.id.equals(duaId))).getSingleOrNull();
});

/// The dua-book id of an item added from the dua book, else null.
String? duaIdOfItem(TrackerItem item) {
  final raw = item.metadataJson;
  if (raw == null || raw.isEmpty) return null;
  try {
    final meta = jsonDecode(raw);
    if (meta is Map && meta['source'] == 'dua') {
      final id = meta['duaId'];
      if (id is String && id.isNotEmpty) return id;
    }
  } catch (_) {}
  return null;
}

final _bengaliLetter = RegExp(r'[ঀ-৿]');
final _latinLetter = RegExp(r'[A-Za-z]');

/// The stored title is in the other app language: English letters only
/// while the app is in Bangla, or Bangla letters while it is in English.
/// A title in the app's own language (or in Arabic) is the user's and stays.
bool titleInOtherLanguage(String title, {required bool bangla}) {
  final hasBengali = _bengaliLetter.hasMatch(title);
  return bangla ? !hasBengali && _latinLetter.hasMatch(title) : hasBengali;
}

/// The name of an item the app made (a preset, onboarding, a template's
/// amal) in the app's language now, whatever language it was made in; a
/// name the user typed stays as it is (2026-11-21: in English the routine,
/// reading and widgets showed "সুবহানাল্লাহ", "১০ মিনিট কুরআন").
String appItemTitle(AppLocalizations l10n, TrackerItem item) {
  final section = item.section;
  if (section == TrackerSection.dhikr.value) {
    return DhikrL10nHelper.localizeItemTitleWithL10n(l10n, item.title);
  }
  if (section == TrackerSection.reading.value) {
    return ReadingL10nHelper.localizeItemTitleWithL10n(l10n, item.title);
  }
  if (section == TrackerSection.dailyAmal.value ||
      section == TrackerSection.habit.value) {
    return DailyAmalL10nHelper.localizeItemTitleWithL10n(l10n, item.title);
  }
  if (section == TrackerSection.gunah.value) {
    // The muhasabah item the app makes is stored as "Daily Reflection".
    final title = item.title.trim().toLowerCase();
    if (title == 'daily reflection' || title == 'দৈনন্দিন মুহাসাবাহ') {
      return l10n.muhasabahDailyReflectionTab;
    }
  }
  return item.title;
}

/// The name to show for [item] on screen (the dua's name in the app's
/// language when needed, else [appItemTitle]).
String duaAwareItemTitle(
  BuildContext context,
  WidgetRef ref,
  TrackerItem item,
) {
  final duaId = duaIdOfItem(item);
  if (duaId == null) return appItemTitle(AppLocalizations.of(context), item);
  final bangla = DuaL10nHelper.isBangla(context);
  if (!titleInOtherLanguage(item.title, bangla: bangla)) {
    return bangla ? DuaL10nHelper.standardSpelling(item.title) : item.title;
  }
  final entry = ref.watch(duaEntryByIdProvider(duaId)).value;
  if (entry == null) return item.title;
  final title = DuaL10nHelper.entryTitleFor(entry, bangla: bangla).trim();
  return title.isEmpty ? item.title : title;
}

/// The note to show under [item]: a dua from the dua book keeps the
/// meaning of the language it was added in as its description; when that is
/// in the other app language, the dua's meaning in the app's language.
String? duaAwareItemDescription(
  BuildContext context,
  WidgetRef ref,
  TrackerItem item,
) {
  final description = item.description;
  final duaId = duaIdOfItem(item);
  if (duaId == null || description == null || description.trim().isEmpty) {
    return description;
  }
  final bangla = DuaL10nHelper.isBangla(context);
  if (!titleInOtherLanguage(description, bangla: bangla)) return description;
  final entry = ref.watch(duaEntryByIdProvider(duaId)).value;
  if (entry == null) return description;
  final meaning = DuaL10nHelper.entryMeaningFor(entry, bangla: bangla).trim();
  return meaning.isEmpty ? description : meaning;
}

/// The same for code without a context (home screen widgets): item id to
/// the title to show, only for the items whose title changes.
Future<Map<String, String>> duaAwareItemTitles(
  AppDatabase db,
  Iterable<TrackerItem> items, {
  required bool bangla,
}) async {
  final wanted = <String, String>{}; // item id -> dua id
  final titles = <String, String>{};
  final l10n = lookupAppLocalizations(Locale(bangla ? 'bn' : 'en'));
  for (final item in items) {
    final duaId = duaIdOfItem(item);
    if (duaId == null) {
      final title = appItemTitle(l10n, item);
      if (title != item.title) titles[item.id] = title;
      continue;
    }
    if (titleInOtherLanguage(item.title, bangla: bangla)) {
      wanted[item.id] = duaId;
    } else if (bangla) {
      final spelled = DuaL10nHelper.standardSpelling(item.title);
      if (spelled != item.title) titles[item.id] = spelled;
    }
  }
  if (wanted.isEmpty) return titles;
  final rows = await (db.select(
    db.duaEntries,
  )..where((e) => e.id.isIn(wanted.values.toSet()))).get();
  final byId = {for (final row in rows) row.id: row};
  wanted.forEach((itemId, duaId) {
    final entry = byId[duaId];
    if (entry == null) return;
    final title = DuaL10nHelper.entryTitleFor(entry, bangla: bangla).trim();
    if (title.isNotEmpty) titles[itemId] = title;
  });
  return titles;
}
