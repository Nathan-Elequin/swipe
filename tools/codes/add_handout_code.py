"""Add a handed-out lockbox code (G14).

Nathan gives one player a five-digit code. Typed into Grandfather's lockbox in the
cabin, it puts one item card in that player's cabinet early. The repo is public, so
only the code's SHA-256 is written to data/handout-codes.json, never the code itself.
Keep your own list of which code went to whom.

    py tools/codes/add_handout_code.py 12345 blight_flight
    py tools/codes/add_handout_code.py 12345 blight_flight --note "Dec 2026 winner"
    py tools/codes/add_handout_code.py --list

The card id is the item's "id" in data/catalog.json. A card that is not in the game
yet is allowed (the code waits: the lockbox says the card is not built yet).
The note is public too: do not put a real name or an email in it.
Then commit data/handout-codes.json and ship a build.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / "data" / "handout-codes.json"
CATALOG = ROOT / "data" / "catalog.json"
CHEATS = ROOT / "scripts" / "cabin" / "cheat_codes.gd"
DIGITS = 5


def fingerprint(code: str) -> str:
    return hashlib.sha256(code.encode("utf-8")).hexdigest()


def load() -> dict:
    if not DATA.exists():
        return {"codes": []}
    data = json.loads(DATA.read_text(encoding="utf-8"))
    if not isinstance(data.get("codes"), list):
        data["codes"] = []
    return data


def save(data: dict) -> None:
    text = json.dumps(data, indent="\t", ensure_ascii=False) + "\n"
    DATA.write_text(text, encoding="utf-8", newline="\n")


def tester_fingerprints() -> set[str]:
    if not CHEATS.exists():
        return set()
    return set(re.findall(r'"sha":\s*"([0-9a-f]{64})"', CHEATS.read_text(encoding="utf-8")))


def item_ids() -> dict[str, str]:
    cat = json.loads(CATALOG.read_text(encoding="utf-8"))
    return {str(i.get("id")): str(i.get("status", "live")) for i in cat.get("items", [])}


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("code", nargs="?", help="the five digits you hand out")
    ap.add_argument("card", nargs="?", help="item id from data/catalog.json")
    ap.add_argument("--note", default="", help="public note, no real names")
    ap.add_argument("--list", action="store_true", help="show the rows (fingerprints only)")
    args = ap.parse_args(argv)

    data = load()
    if args.list:
        for row in data["codes"]:
            print(row.get("sha", "")[:12], row.get("reward", ""), row.get("card", ""), row.get("note", ""))
        if not data["codes"]:
            print("(no handed-out codes yet)")
        return 0
    if not args.code or not args.card:
        ap.print_usage()
        return 2
    code = args.code.strip()
    if len(code) != DIGITS or not code.isdigit():
        print(f"The code must be exactly {DIGITS} digits.")
        return 2
    sha = fingerprint(code)
    if sha in tester_fingerprints():
        print("That code is already a tester code. Pick other digits.")
        return 1
    if any(r.get("sha") == sha for r in data["codes"]):
        print("That code is already handed out. Pick other digits.")
        return 1
    ids = item_ids()
    card = args.card.strip()
    if card not in ids:
        print(f"Note: '{card}' is not an item in the catalog yet. The code will wait for it.")
    elif ids[card] in ("hold", "retired"):
        print(f"Note: '{card}' is {ids[card]}. The code will wait until it is live.")
    row = {"card": card, "note": args.note.strip(), "reward": "unlock_card", "sha": sha}
    data["codes"].append(row)
    save(data)
    print(f"Added. {code} now puts '{card}' in the cabinet. Keep the digits somewhere private.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
