#!/usr/bin/env python3
"""Start a new card: one command writes every data piece it needs.

    python3 tools/new_card.py item lucky_coin --name "Lucky Coin" --rank common \\
        --text "Gain 6 Block." --like shield --n 6

    python3 tools/new_card.py monster bog_toad --name "Bog Toad" --rank minion \\
        --hp 4 --atk 2 --text ""

    python3 tools/new_card.py item camp_kettle --name "Camp Kettle" --rank common \\
        --recipe "block 2, heal 1, keep"

What it writes (and nothing else):
  - a row in data/catalog.json
  - a matching row in data/content-board.json (the in-game editors' board)
  - with --live: the card's id in data/runtime.json, so it can turn up in a run
  - a "to do" entry in data/card-expectations.json, so the says/does test reminds you

What it leaves to you, and prints as a checklist: the picture, the sound, the journal
entry, the bot rule, and (for a card that does something no card does yet) the code.

The card plays straight away with a "?" stand-in picture and the stock sound.
An item made with --like behaves like that item (same kind of effect), so
"like Shield, but 6" needs no code at all. An item made with --recipe is built from the
small vocabulary (attack N, block N, heal N, draw N, keep) and needs no code either; its
card text is written for you unless you pass --text. See scripts/item_recipe.gd. A monster with no --like is a plain monster:
HP and Attack, no ability.

Rows are added as text, each straight after its alphabetical neighbour by id, so two
people adding different cards change different lines and do not collide.
The rest of each file is not touched: the diff is only the new lines. Use --dry-run to see the rows without writing.
"""
from __future__ import annotations

import argparse
import datetime
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data"

ITEM_RANKS = {"token": 0, "common": 1, "uncommon": 2, "rare": 3}
MONSTER_RANKS = {"token": 0, "minion": 1, "elite": 2, "boss": 3}
# Words retired from anything a player reads. See AGENTS.md.
RETIRED = [r"\bowner", r"\btier\b", r"\bweak\b", r"\btough\b", r"\bdeadly\b"]


RECIPE_VERBS = ("attack", "block", "heal", "draw")
RECIPE_MAX_STEPS = 4
RECIPE_MAX_N = 12


def parse_recipe(spec: str) -> tuple[dict, list[str]]:
    """'attack 3, block 2, keep' -> the ops the game reads, plus anything wrong with it.
    The same rules as scripts/item_recipe.gd."""
    steps: list[dict] = []
    keep = False
    problems: list[str] = []
    for part in [p.strip().lower() for p in spec.split(",") if p.strip()]:
        if part == "keep":
            keep = True
            continue
        bits = part.split()
        verb = bits[0]
        if verb not in RECIPE_VERBS:
            problems.append(f"'{verb}' is not one of: {', '.join(RECIPE_VERBS)}, keep")
            continue
        n = 1
        if len(bits) > 1:
            if not bits[1].isdigit():
                problems.append(f"'{part}': the number must be a whole number")
                continue
            n = int(bits[1])
        if n < 1 or n > RECIPE_MAX_N:
            problems.append(f"'{part}': the number must be 1 to {RECIPE_MAX_N}")
        steps.append({"do": verb, "n": n})
    if not steps:
        problems.append("the recipe has no steps")
    if len(steps) > RECIPE_MAX_STEPS:
        problems.append(f"a recipe has at most {RECIPE_MAX_STEPS} steps")
    for i, st in enumerate(steps):
        if st["do"] == "draw" and i != len(steps) - 1:
            problems.append("'draw' must be the last step")
        if st["do"] == "draw" and keep:
            problems.append("'draw' cannot be on a Keep item")
    ops: dict = {"kind": "recipe", "steps": steps}
    if keep:
        ops["keep"] = True
    return ops, problems


def recipe_words(ops: dict) -> str:
    """The recipe as card text: '3 Attack. Gain 2 Block. Keep.'"""
    parts = []
    for st in ops.get("steps", []):
        n = st["n"]
        if st["do"] == "attack":
            parts.append(f"{n} Attack.")
        elif st["do"] == "block":
            parts.append(f"Gain {n} Block.")
        elif st["do"] == "heal":
            parts.append(f"Heal {n}.")
        elif st["do"] == "draw":
            parts.append("Draw an Item." if n == 1 else f"Draw {n} Items.")
    if ops.get("keep"):
        parts.append("Keep.")
    return " ".join(parts)


def read(path: Path) -> tuple[str, str]:
    raw = path.read_bytes().decode("utf-8")
    nl = "\r\n" if "\r\n" in raw else "\n"
    return raw, nl


def whole(v):
    """Whole numbers are written without ".0", the way the game's own writer does."""
    if isinstance(v, float) and v == int(v) and abs(v) < 9e15:
        return int(v)
    if isinstance(v, dict):
        return {k: whole(x) for k, x in v.items()}
    if isinstance(v, list):
        return [whole(x) for x in v]
    return v


def dump_row(row: dict, depth: int, nl: str) -> str:
    body = json.dumps(whole(row), indent="\t", sort_keys=True, ensure_ascii=False)
    pad = "\t" * depth
    return nl.join(pad + line for line in body.split("\n"))


def append_to_list(raw: str, nl: str, key: str, text: str, depth: int = 1) -> str:
    """Insert `text` as the last element of the top-level list `key`."""
    pad = "\t" * depth
    start = raw.find(f'{nl}{pad}"{key}": [')
    if start < 0:
        raise SystemExit(f'could not find the "{key}" list')
    end = raw.find(f"{nl}{pad}]", start)
    if end < 0:
        raise SystemExit(f'could not find the end of the "{key}" list')
    head, tail = raw[:end], raw[end:]
    if head.rstrip().endswith("["):
        return head + nl + text + tail
    return head + "," + nl + text + tail


def insert_by_id(raw: str, nl: str, key: str, text: str, new_id: str, depth: int = 1) -> str:
    """Insert `text` into the top-level list `key`, straight after the row whose id comes
    just before `new_id` in the alphabet, wherever that row sits (first, if none does).

    Why not simply at the end: two people who each add a card would both change the same
    last lines and collide. Placed by its alphabetical neighbour, two different new cards
    land in different places and merge cleanly. The lists are not sorted and need not be."""
    pad, pad2 = "\t" * depth, "\t" * (depth + 1)
    start = raw.find(f'{nl}{pad}"{key}": [')
    if start < 0:
        raise SystemExit(f'could not find the "{key}" list')
    end = raw.find(f"{nl}{pad}]", start)
    if end < 0:
        raise SystemExit(f'could not find the end of the "{key}" list')
    open_tok, close_tok = f"{nl}{pad2}{{", f"{nl}{pad2}}}"
    pos = start
    first_at = -1
    best_id, best_end = "", -1
    while True:
        a = raw.find(open_tok, pos, end)
        if a < 0:
            break
        b = raw.find(close_tok, a, end)
        if b < 0:
            break
        if first_at < 0:
            first_at = a
        row_end = b + len(close_tok)
        try:
            rid = str(json.loads(raw[a + len(nl): row_end]).get("id", ""))
        except ValueError:
            rid = ""
        if rid and best_id < rid < new_id:
            best_id, best_end = rid, row_end
        pos = row_end
    if best_end >= 0:
        return raw[:best_end] + "," + nl + text + raw[best_end:]
    if first_at >= 0:
        return raw[:first_at] + nl + text + "," + raw[first_at:]
    return append_to_list(raw, nl, key, text, depth)


def insert_id_line(raw: str, nl: str, key: str, new_id: str, depth: int = 1) -> str:
    """The same, for a plain list of ids (one per line)."""
    pad, pad2 = "\t" * depth, "\t" * (depth + 1)
    line = f'{pad2}"{new_id}"'
    start = raw.find(f'{nl}{pad}"{key}": [')
    end = raw.find(f"{nl}{pad}]", start) if start >= 0 else -1
    if start < 0 or end < 0:
        return append_to_list(raw, nl, key, line, depth)
    first_at = -1
    best_id, best_end = "", -1
    for m in re.finditer(re.escape(nl + pad2) + r'"([a-z0-9_]+)"', raw[start:end]):
        if first_at < 0:
            first_at = start + m.start()
        if best_id < m.group(1) < new_id:
            best_id, best_end = m.group(1), start + m.end()
    if best_end >= 0:
        return raw[:best_end] + "," + nl + line + raw[best_end:]
    if first_at >= 0:
        return raw[:first_at] + nl + line + "," + raw[first_at:]
    return append_to_list(raw, nl, key, line, depth)


def find_row(rows: list, cid: str) -> dict | None:
    for r in rows:
        if str(r.get("id")) == cid:
            return r
    return None


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("kind", choices=["item", "monster"])
    ap.add_argument("id", help="lower_snake_case, e.g. lucky_coin")
    ap.add_argument("--name", required=True, help='the name on the card, e.g. "Lucky Coin"')
    ap.add_argument("--rank", required=True, help="item: common, uncommon, rare, token. monster: minion, elite, boss, token")
    ap.add_argument("--text", help='the card text. "" for a plain monster. Written for you with --recipe')
    ap.add_argument("--recipe", help='item: steps from the small vocabulary, e.g. "attack 3, block 2, keep"')
    ap.add_argument("--like", help="an existing card whose behaviour this one copies")
    ap.add_argument("--n", type=int, help="the number in the copied behaviour (Block 4 -> --n 6)")
    ap.add_argument("--hp", type=int, help="monster HP")
    ap.add_argument("--atk", type=int, help="monster Attack")
    ap.add_argument("--area", type=int, choices=[1, 2, 3, 4, 5], help="monster: which area's pool it joins (default: same as --like, or 1)")
    ap.add_argument("--live", action="store_true", help="put it in play now (default: built but switched off)")
    ap.add_argument("--dry-run", action="store_true", help="print the rows, write nothing")
    a = ap.parse_args()

    recipe_ops: dict | None = None
    recipe_problems: list[str] = []
    if a.recipe is not None:
        recipe_ops, recipe_problems = parse_recipe(a.recipe)
        if a.text is None:
            a.text = recipe_words(recipe_ops)
    if a.text is None:
        print("cannot start the card: --text is needed (or --recipe, which writes it)")
        return 1

    plural = "items" if a.kind == "item" else "monsters"
    ranks = ITEM_RANKS if a.kind == "item" else MONSTER_RANKS
    cid = a.id.strip()
    problems: list[str] = []
    if not re.fullmatch(r"[a-z][a-z0-9_]{1,40}", cid):
        problems.append("the id must be lower_snake_case (letters, digits, underscores)")
    rank = a.rank.strip().lower()
    if rank not in ranks:
        problems.append(f"rank must be one of: {', '.join(ranks)}")
    for pat in RETIRED:
        if re.search(pat, a.text, re.I) or re.search(pat, a.name, re.I):
            problems.append(f"the name or text uses a retired word ({pat.strip(chr(92) + 'b')}). See AGENTS.md")
    if a.kind == "monster" and (a.hp is None or a.atk is None):
        problems.append("a monster needs --hp and --atk")
    if a.kind == "item" and not a.like and recipe_ops is None:
        problems.append("an item needs --like <existing item> or --recipe \"...\" so it has a behaviour")
    if recipe_ops is not None:
        if a.kind != "item":
            problems.append("--recipe is for items")
        if a.like or a.n is not None:
            problems.append("use --recipe or --like, not both")
        problems.extend("recipe: " + p for p in recipe_problems)

    cat_raw, cat_nl = read(DATA / "catalog.json")
    board_raw, board_nl = read(DATA / "content-board.json")
    run_raw, run_nl = read(DATA / "runtime.json")
    cat = json.loads(cat_raw)
    board = json.loads(board_raw)
    for group in ("items", "monsters"):
        if find_row(cat[group], cid) is not None:
            problems.append(f"a card with id {cid} already exists")
        for r in cat[group]:
            if str(r.get("name", "")).strip().lower() == a.name.strip().lower():
                problems.append(f'a card named "{a.name}" already exists ({r.get("id")})')
    like_id = a.like or ("golem" if a.kind == "monster" else "shield")
    like = find_row(cat[plural], like_id)
    like_board = find_row(board[plural], like_id)
    if like is None or like_board is None:
        problems.append(f"--like {like_id}: no such {a.kind}")
    if problems:
        for p in problems:
            print("cannot start the card: " + p)
        return 1

    today = datetime.date.today().isoformat()
    ops = json.loads(json.dumps(like.get("ops") or {})) if a.like else {}
    if recipe_ops is not None:
        ops = recipe_ops
    if a.n is not None:
        if "n" not in ops:
            print(f"cannot start the card: {like_id}'s behaviour has no number to change with --n")
            return 1
        ops["n"] = a.n
    note = f"Started with tools/new_card.py on {today}" + (f", behaves like {like_id}." if a.like else (", built from a recipe." if recipe_ops is not None else "."))
    status = "live" if a.live else "todo"

    def fill(template: dict, is_board: bool) -> dict:
        row = json.loads(json.dumps(template))
        for gone in ("locked_at", "locked_fields", "updated", "contradiction_ids"):
            row.pop(gone, None)
        if is_board:
            row["contradiction_ids"] = []
        row.update({
            "id": cid,
            "name": a.name.strip(),
            "ability": a.text.strip(),
            "explainer": "",
            "flow": "",
            "log_hint": "",
            "notes": note,
            "reminder": "",
            "call_name": "",
            "author_lock": False,
            "status": status,
            "review": "rough",
            "review_note": "",
            "tier": ranks[rank],
            "rarity": "uncommon",
            "count": 1,
            "priority": 3,
            "ops": ops,
        })
        if not is_board:
            row["defined"] = ""
            row["exceptions"] = ""
            row["poc"] = False
            row["flags"] = {"art": False, "dev": True, "hide": False}
        if a.kind == "monster":
            row["hp_base"] = a.hp
            row["atk_base"] = a.atk
            row["hp_formula"] = ""
            row["atk_formula"] = ""
            if a.area is not None:
                row["pool"] = a.area
            if not is_board:
                row["hp"] = {"base": a.hp}
                row["atk"] = {"base": a.atk}
        return row

    cat_row = fill(like, False)
    board_row = fill(like_board, True)
    new_cat = insert_by_id(cat_raw, cat_nl, plural, dump_row(cat_row, 2, cat_nl), cid)
    new_board = insert_by_id(board_raw, board_nl, plural, dump_row(board_row, 2, board_nl), cid)
    new_run = insert_id_line(run_raw, run_nl, plural, cid) if a.live else run_raw

    exp_path = DATA / "card-expectations.json"
    new_exp = None
    if exp_path.exists():
        exp_raw, exp_nl = read(exp_path)
        todo = {"card": cid, "todo": "Write what this card should do, then delete this line. See docs/adding-a-card.md."}
        new_exp = append_to_list(exp_raw, exp_nl, "cases", dump_row(todo, 2, exp_nl))

    # Every file must still parse, and hold exactly one more card than before.
    for label, text, before in (("catalog", new_cat, cat), ("board", new_board, board)):
        parsed = json.loads(text)
        if len(parsed[plural]) != len(before[plural]) + 1 or find_row(parsed[plural], cid) is None:
            print(f"internal error: the {label} did not gain exactly one row. Nothing written.")
            return 1
    json.loads(new_run)
    if new_exp is not None:
        json.loads(new_exp)

    if a.dry_run:
        print("catalog row:\n" + dump_row(cat_row, 0, "\n"))
        print("\n(dry run: nothing written)")
        return 0

    (DATA / "catalog.json").write_bytes(new_cat.encode("utf-8"))
    (DATA / "content-board.json").write_bytes(new_board.encode("utf-8"))
    if a.live:
        (DATA / "runtime.json").write_bytes(new_run.encode("utf-8"))
    if new_exp is not None:
        exp_path.write_bytes(new_exp.encode("utf-8"))

    art = (f"assets/dungeon/items/{cid}.png (32x32; found by its file name)" if a.kind == "item"
           else f"assets/dungeon/anim/facing/{cid}_facing_idle_f0.png .. _f3.png (found by file name)")
    print(f"Started {a.kind} {cid} ({a.name}), {rank}, {'in play' if a.live else 'switched off'}.")
    print("")
    print("It plays now with a '?' stand-in picture and the stock sound. Still to do:")
    print(f"  [ ] picture: {art}")
    print(f"  [ ] sound: an entry for {cid} under lookup.card_id in data/sfx-map.json")
    if a.kind == "monster" and a.text.strip():
        print("  [ ] code: this monster has card text but no behaviour yet. See 'A monster with an ability' in docs/adding-a-card.md")
    elif a.kind == "item" and recipe_ops is not None:
        print("  [x] code: none. It is built from a recipe.")
    elif a.kind == "item":
        print(f"  [ ] code: none if it really behaves like {like_id}. Otherwise see 'An item that does something new' in docs/adding-a-card.md")
    print(f"  [ ] expected result: replace the to-do entry for {cid} in data/card-expectations.json")
    print(f"  [ ] journal entry: data/lore.json (Nathan approves the wording)")
    if recipe_ops is not None:
        print("  [x] bot rule: none needed. The bot reads recipes from the catalog.")
    else:
        print(f"  [ ] bot rule: tools/playbot/rules.js")
    if not a.live:
        print(f"  [ ] switch it on: set its status to live in data/catalog.json and add {cid} to data/runtime.json")
    print("")
    print("Check it:")
    print(f"  python3 tools/qa/card_pieces.py --card {cid}")
    print("  SMOKE_ONLY='every_card|card_expectations|placeholder_art' bash tools/qa/run_tip_smoke.sh")
    return 0


if __name__ == "__main__":
    sys.exit(main())
