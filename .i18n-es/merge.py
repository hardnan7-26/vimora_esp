#!/usr/bin/env python3
"""Merge the Spanish translation fragments into the teacher translation table.

Each fragment maps the source line number to the Spanish text for that row. The
source table is only written after every row in 9..=1091 has a translation and
all placeholders match the existing translations.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TABLE = ROOT / "apps/vimora-teacher/src/i18n_table.rs"
FRAGMENTS = sorted(Path(__file__).resolve().parent.glob("teacher-*.json"))
FIRST = 9
LAST = 1091

ROW = re.compile(r'^\s*\("((?:\\.|[^"\\])*)",\s*"((?:\\.|[^"\\])*)",\s*"((?:\\.|[^"\\])*)"\),\s*$')
HOLE = re.compile(r"\{([a-zA-Z0-9_]+)\}")


def rust_string(raw: str) -> str:
    """Decode the escapes used in these Rust string literals."""
    return json.loads('"' + raw.replace('\\"', '\\"') + '"')


def main() -> int:
    lines = TABLE.read_text(encoding="utf-8").splitlines(keepends=True)
    expected = {
        n
        for n in range(FIRST, LAST + 1)
        if n <= len(lines) and ROW.match(lines[n - 1])
    }
    translations: dict[int, str] = {}
    for path in FRAGMENTS:
        data = json.loads(path.read_text(encoding="utf-8"))
        if not isinstance(data, dict):
            print(f"{path.name}: expected an object", file=sys.stderr)
            return 1
        for key, value in data.items():
            n = int(key)
            if n in translations:
                print(f"duplicate line {n} in {path.name}", file=sys.stderr)
                return 1
            if not isinstance(value, str) or not value.strip():
                print(f"empty translation for line {n} in {path.name}", file=sys.stderr)
                return 1
            translations[n] = value.strip()

    missing = sorted(expected - translations.keys())
    extra = sorted(translations.keys() - expected)
    if missing or extra:
        print(f"missing={len(missing)} extra={len(extra)}", file=sys.stderr)
        print(f"missing lines: {missing[:30]}", file=sys.stderr)
        print(f"extra lines: {extra[:30]}", file=sys.stderr)
        return 1

    changed = []
    for n, es in translations.items():
        line = lines[n - 1]
        match = ROW.match(line)
        if not match:
            print(f"line {n} is not a translation row: {line!r}", file=sys.stderr)
            return 1
        cols = [rust_string(match.group(i)) for i in (1, 2, 3)]
        holes = {tuple(sorted(HOLE.findall(col))) for col in cols}
        es_holes = tuple(sorted(HOLE.findall(es)))
        if any(h != es_holes for h in holes):
            print(
                f"placeholder mismatch on line {n}: {holes} vs {es_holes}\n  {cols[0]}",
                file=sys.stderr,
            )
            return 1
        # Rust literal escaping: JSON strings are valid Rust strings for this text.
        literal = json.dumps(es, ensure_ascii=False)
        close = line.rfind("),")
        if close < 0:
            print(f"line {n}: no row ending: {line!r}", file=sys.stderr)
            return 1
        lines[n - 1] = (
            line[:close] + ", " + literal + ")," + line[close + 2 :]
        )
        changed.append(n)

    backup = TABLE.with_name("i18n_table.rs.pre-es")
    if not backup.exists():
        backup.write_text(TABLE.read_text(encoding="utf-8"), encoding="utf-8")
    TABLE.write_text("".join(lines), encoding="utf-8")
    print(f"merged {len(changed)} translations from {len(FRAGMENTS)} fragments")
    print(f"rows in expected range: {len(expected)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
