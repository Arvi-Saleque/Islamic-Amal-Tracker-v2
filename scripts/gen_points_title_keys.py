#!/usr/bin/env python3
"""Prints the title -> key rows of the leaderboard's server side.

The points leaderboard (supabase/migrations/0087_points_leaderboard.sql)
gives public points only for the app's own amal, dhikr and Quran items, so
the server has to know their titles in every language. The app knows them
from the `canonicalItemTitleKey` / `canonicalCategoryKey` switches of the
three `*_l10n_helper.dart` files; this script reads those switches and
prints SQL `values` rows for `public.points_title_keys`.

Run it after a title is added to a helper, paste its output into a new
migration (insert ... on conflict do nothing), and run
`flutter test test/features/leaderboard/points_title_keys_test.dart`, which
fails while the migration and the helpers disagree.

    python3 scripts/gen_points_title_keys.py
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HELPERS = {
    'daily_amal': 'lib/src/features/tracker/presentation/daily_amal/utils/daily_amal_l10n_helper.dart',
    'dhikr': 'lib/src/features/tracker/presentation/dhikr/utils/dhikr_l10n_helper.dart',
    'reading': 'lib/src/features/tracker/presentation/reading/utils/reading_l10n_helper.dart',
}
FUNCTIONS = {
    'item': 'canonicalItemTitleKey',
    'category': 'canonicalCategoryKey',
}

_CASE = re.compile(r"^\s*case\s+'((?:[^'\\]|\\.)*)'\s*:")
_RETURN = re.compile(r"^\s*return\s+'([a-z0-9_]+)'\s*;")


def switch_rows(source: str, function: str):
    """(title, key) pairs of one helper function's switch."""
    start = source.index(f'static String {function}(')
    end = source.index('default:', start)
    pending = []
    for line in source[start:end].splitlines():
        case = _CASE.match(line)
        if case:
            pending.append(case.group(1).replace("\\'", "'"))
            continue
        ret = _RETURN.match(line)
        if ret:
            for title in pending:
                yield title, ret.group(1)
            pending = []
    if pending:
        raise SystemExit(f'{function}: cases without a return: {pending}')


def rows():
    out = []
    for section, path in HELPERS.items():
        source = (ROOT / path).read_text(encoding='utf-8')
        for kind, function in FUNCTIONS.items():
            seen = set()
            for title, key in switch_rows(source, function):
                title = title.strip().lower()
                if title in seen:
                    continue
                seen.add(title)
                out.append((section, kind, title, key))
    return out


def sql_literal(value: str) -> str:
    return "'" + value.replace("'", "''") + "'"


def main() -> int:
    lines = [
        f'  ({sql_literal(s)}, {sql_literal(k)}, {sql_literal(t)}, {sql_literal(key)})'
        for s, k, t, key in rows()
    ]
    sys.stdout.write(',\n'.join(lines) + '\n')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
