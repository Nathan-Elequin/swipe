#!/usr/bin/env python3
"""The catalog is the one record of a card's text. This fails if a second copy creeps
back into the game code.

    python3 tools/qa/check_one_record.py

Checks scripts/main.gd for:
  - card text written straight into the item inspect code (_item_rule) instead of read
    from the card;
  - a "text" entry in the monster ability table (MONSTER_SPECIAL keeps ids only);
  - the three deleted tables coming back under their old names.
Messages name the line number only.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def main() -> int:
    src = (ROOT / "scripts" / "main.gd").read_text(encoding="utf-8").replace("\r\n", "\n")
    lines = src.split("\n")
    problems: list[str] = []

    start = next((i for i, l in enumerate(lines) if l.startswith("func _item_rule(")), -1)
    if start < 0:
        problems.append("could not find _item_rule in scripts/main.gd")
    else:
        end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith("func ")), len(lines))
        for i in range(start, end):
            line = lines[i]
            if re.search(r'out\["body"\]\s*=\s*"[^"]', line):
                problems.append(f"line {i + 1}: card text written into the item inspect code. Read it from the card: str(it.get(\"ability\", \"\"))")
            if re.search(r'it\.get\("ability",\s*"[^"]', line):
                problems.append(f"line {i + 1}: a fallback copy of card text in the item inspect code. Use an empty fallback.")

    m = re.search(r"const MONSTER_SPECIAL := \{\n(.*?)\n\}", src, re.S)
    if not m:
        problems.append("could not find MONSTER_SPECIAL in scripts/main.gd")
    elif '"text"' in m.group(1):
        problems.append("MONSTER_SPECIAL has a \"text\" entry again. It keeps ability ids only; the text is the card's ability in data/catalog.json.")

    for gone in ("MONSTER_CALL", "MONSTER_REMINDER", "MONSTER_SPEECH"):
        if re.search(r"^const " + gone + r"\b", src, re.M):
            problems.append(f"{gone} is back. Card text has one home: data/catalog.json.")

    if problems:
        print(f"ONE_RECORD_FAIL {len(problems)}")
        for p in problems:
            print("  " + p)
        return 1
    print("ONE_RECORD_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
