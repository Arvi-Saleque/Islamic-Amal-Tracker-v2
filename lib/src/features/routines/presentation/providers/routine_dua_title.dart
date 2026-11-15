import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_provider.dart';
import '../../../dua/utils/dua_l10n_helper.dart';
import '../widgets/routine_helpers.dart';

/// One dua of the dua book by id (null when it is gone).
final routineDuaEntryProvider = FutureProvider.family<DuaEntry?, String>((
  ref,
  duaId,
) {
  final db = ref.watch(appDatabaseProvider);
  return (db.select(
    db.duaEntries,
  )..where((e) => e.id.equals(duaId))).getSingleOrNull();
});

final _bengaliLetter = RegExp(r'[ঀ-৿]');
final _latinLetter = RegExp(r'[A-Za-z]');

/// The stored title is in the other app language: English letters only
/// while the app is in Bangla, or Bangla letters while it is in English.
/// A title in the app's own language (or in Arabic) is the user's and stays.
bool routineTitleInOtherLanguage(String title, {required bool bangla}) {
  final hasBengali = _bengaliLetter.hasMatch(title);
  return bangla
      ? !hasBengali && _latinLetter.hasMatch(title)
      : hasBengali;
}

/// The name to show for [item]. A dua from the dua book keeps the title of
/// the language it was added in; when that is not the app's language now,
/// the dua's name in the app's language is shown instead.
String routineItemTitle(BuildContext context, WidgetRef ref, TrackerItem item) {
  final duaId = routineDuaId(item);
  if (duaId == null) return item.title;
  if (!routineTitleInOtherLanguage(
    item.title,
    bangla: DuaL10nHelper.isBangla(context),
  )) {
    return item.title;
  }
  final entry = ref.watch(routineDuaEntryProvider(duaId)).value;
  if (entry == null) return item.title;
  final title = DuaL10nHelper.entryTitle(context, entry).trim();
  return title.isEmpty ? item.title : title;
}
