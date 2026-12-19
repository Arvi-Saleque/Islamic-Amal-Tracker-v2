import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart';
import 'package:islamic_amal_tracker_v2/src/features/tracker/presentation/reading/utils/reading_l10n_helper.dart';

/// The server gives public points only for the app's own items, which it
/// knows by title from `points_title_keys` (0087, printed from the helpers
/// by scripts/gen_points_title_keys.py). This fails when a helper gains a
/// title the server does not have, or the two give different keys.
void main() {
  final migration = File(
    'supabase/migrations/0087_points_leaderboard.sql',
  ).readAsStringSync();
  final block = migration.substring(
    migration.indexOf('-- BEGIN generated title keys'),
    migration.indexOf('-- END generated title keys'),
  );
  final row = RegExp(
    r"\('(daily_amal|dhikr|reading)', '(item|category)', '((?:[^']|'')*)', '([a-z0-9_]+)'\)",
  );
  final rows = [
    for (final m in row.allMatches(block))
      (
        section: m.group(1)!,
        kind: m.group(2)!,
        title: m.group(3)!.replaceAll("''", "'"),
        key: m.group(4)!,
      ),
  ];

  String keyOf(String section, String kind, String title) =>
      switch ((section, kind)) {
        ('daily_amal', 'item') => DailyAmalL10nHelper.canonicalItemTitleKey(
          title,
        ),
        ('daily_amal', _) => DailyAmalL10nHelper.canonicalCategoryKey(title),
        ('dhikr', 'item') => DhikrL10nHelper.canonicalItemTitleKey(title),
        ('dhikr', _) => DhikrL10nHelper.canonicalCategoryKey(title),
        ('reading', 'item') => ReadingL10nHelper.canonicalItemTitleKey(title),
        _ => ReadingL10nHelper.canonicalCategoryKey(title),
      };

  test('the migration has the generated titles', () {
    expect(rows.length, greaterThan(150));
  });

  test('every server title gives the app key', () {
    for (final r in rows) {
      expect(
        keyOf(r.section, r.kind, r.title),
        r.key,
        reason: '${r.section}/${r.kind}: ${r.title}',
      );
    }
  });

  test('every title the app knows is on the server', () {
    const helpers = {
      'daily_amal':
          'lib/src/features/tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart',
      'dhikr':
          'lib/src/features/tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart',
      'reading':
          'lib/src/features/tracker/presentation/reading/utils/reading_l10n_helper.dart',
    };
    const functions = {
      'item': 'canonicalItemTitleKey',
      'category': 'canonicalCategoryKey',
    };
    final known = {for (final r in rows) '${r.section}|${r.kind}|${r.title}'};
    final caseLine = RegExp(r"^\s*case\s+'((?:[^'\\]|\\.)*)'\s*:");
    for (final helper in helpers.entries) {
      final source = File(helper.value).readAsStringSync();
      for (final function in functions.entries) {
        final start = source.indexOf('static String ${function.value}(');
        final end = source.indexOf('default:', start);
        for (final line in source.substring(start, end).split('\n')) {
          final m = caseLine.firstMatch(line);
          if (m == null) continue;
          final title = m.group(1)!.replaceAll(r"\'", "'").trim().toLowerCase();
          expect(
            known,
            contains('${helper.key}|${function.key}|$title'),
            reason:
                'Run scripts/gen_points_title_keys.py and add the new '
                'titles in a migration',
          );
        }
      }
    }
  });
}
