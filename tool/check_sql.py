#!/usr/bin/env python3
"""Syntax-check every migration against PostgreSQL's own grammar.

There is no Postgres on this machine and no Docker, so the migrations cannot be
run before they are shipped. `pglast` wraps libpg_query — the real server parser —
so at least every statement and every plpgsql function body is checked for
syntax, not just eyeballed.

    python3 -m venv .venv && .venv/bin/pip install pglast
    .venv/bin/python tool/check_sql.py

It does **not** check semantics: a misspelled column or a missing table still
only shows up when the migration is applied. START.md covers applying them.
"""
import pathlib
import sys

try:
    import pglast
except ImportError:
    print(
        'pglast is not installed. Create a virtualenv and install it:\n'
        '    python3 -m venv .venv\n'
        '    .venv/bin/pip install pglast\n'
        '    .venv/bin/python tool/check_sql.py',
        file=sys.stderr,
    )
    raise SystemExit(2)

ROOT = pathlib.Path(__file__).resolve().parent.parent


def main() -> int:
    files = sorted((ROOT / 'supabase/migrations').glob('*.sql'))
    seed = ROOT / 'supabase/seed.sql'
    if seed.exists():
        files.append(seed)
    files.extend(sorted((ROOT / 'supabase/tests').glob('*.sql')))

    if not files:
        print('no SQL found', file=sys.stderr)
        return 1

    failed = 0
    for path in files:
        sql = path.read_text()
        try:
            statements = pglast.parse_sql(sql)
            pglast.parse_plpgsql(sql)
        except Exception as error:  # noqa: BLE001 - any parse failure is a failure
            failed += 1
            print(f'FAIL  {path.relative_to(ROOT)}')
            print(f'      {error}')
            continue
        print(f'ok    {path.relative_to(ROOT)}  ({len(statements)} statements)')

    if failed:
        print(f'\n{failed} file(s) failed to parse', file=sys.stderr)
        return 1
    print(f'\nall {len(files)} file(s) parse')
    return 0


if __name__ == '__main__':
    sys.exit(main())
