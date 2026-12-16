#!/usr/bin/env python3
"""One table per card: which pieces it has and which it is still missing.

A card is finished when it has a picture, movement (monsters), a sound, card text, a
journal entry, a test that names it, and a rule in the play-test bot. This script looks
each of those up and writes docs/cards/PIECES.md.

    python3 tools/qa/card_pieces.py            # rewrite docs/cards/PIECES.md
    python3 tools/qa/card_pieces.py --check    # print one summary line; exit 1 if a card
                                               # in play has no picture or no card text
    python3 tools/qa/card_pieces.py --card minotaur   # print one card's row

It reads files only. It never runs the game.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs" / "cards" / "PIECES.md"

MONSTER_RANK = {0: "Token", 1: "Minion", 2: "Elite", 3: "Boss"}
ITEM_RANK = {0: "Token", 1: "Common", 2: "Uncommon", 3: "Rare"}

# Cards in play that are allowed to fail --check for now. Shrink, never grow quietly.
KNOWN_NO_PICTURE = {"fairy_in_a_bottle"}


def load(rel: str):
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def rows(cat: dict, kind: str) -> list[dict]:
    v = cat[kind]
    return v if isinstance(v, list) else list(v.values())


def gd_string_dict(src: str, name: str) -> dict[str, str]:
    m = re.search(r"const " + name + r"[^=]*=\s*\{(.*?)\n\}", src, re.S)
    if not m:
        return {}
    return dict(re.findall(r'"([a-z0-9_]+)"\s*:\s*"([^"]*)"', m.group(1)))


def res_exists(res: str) -> bool:
    return bool(res) and (ROOT / res.replace("res://", "")).exists()


def count_frames(pattern: str) -> int:
    n = 0
    while (ROOT / (pattern % n)).exists():
        n += 1
    return n


class Lookups:
    def __init__(self) -> None:
        self.cat = load("data/catalog.json")
        rt = load("data/runtime.json")
        self.in_play = {"items": set(rt.get("items", [])), "monsters": set(rt.get("monsters", []))}
        self.lore = load("data/lore.json")
        self.sfx = load("data/sfx-map.json")
        art = (ROOT / "scripts" / "dungeon_art.gd").read_text(encoding="utf-8")
        self.item_png = gd_string_dict(art, "ITEM_PNG")
        self.monster_png = gd_string_dict(art, "MONSTER_PNG")
        self.item_stem = gd_string_dict(art, "ITEM_STEM")
        self.monster_stem = gd_string_dict(art, "MONSTER_STEM")
        main = (ROOT / "scripts" / "main.gd").read_text(encoding="utf-8")
        m = re.search(r"func _load_textures\(\).*?\n\n\nfunc ", main, re.S)
        self.icon_ids = set(re.findall(r'"([a-z0-9_]+)"\s*:\s*_tex\(', m.group(0) if m else ""))
        # Every test and expectation file, as one blob per file, to find card ids in.
        self.tests: dict[str, str] = {}
        for p in sorted((ROOT / "scripts" / "dev").glob("*selftest*.gd")):
            self.tests[p.name] = p.read_text(encoding="utf-8", errors="replace")
        exp = ROOT / "data" / "card-expectations.json"
        self.expect_ids: set[str] = set()
        if exp.exists():
            try:
                for c in json.loads(exp.read_text(encoding="utf-8")).get("cases", []):
                    if "todo" not in c:
                        self.expect_ids.add(str(c.get("card", "")))
            except (ValueError, AttributeError):
                pass
        rules = ROOT / "tools" / "playbot" / "rules.js"
        self.bot_ids: set[str] = set()
        if rules.exists():
            src = rules.read_text(encoding="utf-8")
            for block in re.findall(r"const (?:ITEMS|MONSTERS)\s*=\s*\{(.*?)\n\};", src, re.S):
                self.bot_ids |= set(re.findall(r"^\s*([a-z0-9_]+)\s*:\s*\{", block, re.M))
            # A recipe item needs no rule of its own: the bot reads its steps from the catalog.
            for it in self.cat.get("items", []):
                if isinstance(it.get("ops"), dict) and it["ops"].get("kind") == "recipe":
                    self.bot_ids.add(str(it.get("id", "")))
        prefix = str(self.sfx.get("path_prefix", "res://assets/audio/")).replace("res://", "")
        self.audio_dir = ROOT / prefix

    # ---- one card ----
    def picture(self, kind: str, cid: str) -> str:
        if kind == "monsters":
            if (ROOT / f"assets/dungeon/anim/facing/{cid}_facing_idle_f0.png").exists():
                return "yes"
            if (ROOT / f"assets/dungeon/anim/wheel/{cid}_wheel_idle_f0.png").exists():
                return "yes"
            if res_exists(self.monster_png.get(cid, "")):
                return "yes"
            if cid in self.monster_stem or cid in self.icon_ids:
                return "icon only"
            return "MISSING"
        if res_exists(self.item_png.get(cid, "")):
            return "yes"
        if cid in self.item_stem or cid in self.icon_ids:
            return "icon only"
        return "MISSING"

    def movement(self, cid: str) -> str:
        idle = count_frames(f"assets/dungeon/anim/facing/{cid}_facing_idle_f%d.png")
        if idle == 0:
            idle = count_frames(f"assets/dungeon/anim/wheel/{cid}_wheel_idle_f%d.png")
        slash = count_frames(f"assets/dungeon/anim/slash/{cid}_slash_f%d.png")
        parts = []
        parts.append(f"idle {idle}" if idle > 1 else "no idle")
        parts.append(f"attack {slash}" if slash > 0 else "no attack")
        return ", ".join(parts)

    def sound(self, kind: str, cid: str) -> str:
        look = self.sfx.get("lookup", {}).get("card_id", {}).get(cid)
        if not isinstance(look, dict) or not look:
            return "none"
        want = "ability" if kind == "monsters" else "use"
        cue = look.get(want) or next(iter(look.values()))
        if not isinstance(cue, str):
            return "none"
        spec = self.sfx.get("cues", {}).get(cue)
        if not isinstance(spec, dict):
            return "cue not defined"
        files = spec.get("files", [])
        if not files:
            return "cue has no file"
        missing = [f for f in files if not (self.audio_dir / f"{f}.ogg").exists() and not (self.audio_dir / f"{f}.wav").exists()]
        return "file missing" if missing else "yes"

    def text(self, kind: str, card: dict) -> str:
        t = str(card.get("ability", "")).strip()
        if t and t != "---":
            return "yes"
        # A monster may have no ability on purpose (Golem, Wizard). An item never does.
        return "plain" if (t == "---" or kind == "monsters") else "MISSING"

    def journal(self, kind: str, cid: str) -> str:
        e = self.lore.get(kind, {}).get(cid)
        if not isinstance(e, dict):
            return "none"
        body = str(e.get("entry", e.get("journal", ""))).strip()
        return "yes" if body else "none"

    def test(self, cid: str) -> str:
        if cid in self.expect_ids:
            return "says/does"
        pat = re.compile(r'"' + re.escape(cid) + r'"')
        hits = [n for n, src in self.tests.items() if pat.search(src) and not n.startswith("every_card")]
        return f"{len(hits)} test{'s' if len(hits) != 1 else ''}" if hits else "use-once only"

    def row(self, kind: str, card: dict) -> dict:
        cid = str(card["id"])
        tier = int(float(card.get("tier", 1) or 0))
        rank = (MONSTER_RANK if kind == "monsters" else ITEM_RANK).get(tier, "?")
        status = str(card.get("status", "live"))
        out = {
            "id": cid,
            "name": str(card.get("name", cid)).replace("{lucky}", "Lucky"),
            "rank": rank,
            "state": "in play" if cid in self.in_play[kind] and status == "live" else ("not built" if status == "todo" else "off"),
            "picture": self.picture(kind, cid),
            "sound": self.sound(kind, cid),
            "text": self.text(kind, card),
            "journal": self.journal(kind, cid),
            "test": self.test(cid),
            "bot": "yes" if cid in self.bot_ids else "no",
        }
        if kind == "monsters":
            out["movement"] = self.movement(cid)
        return out

    def all_rows(self, kind: str) -> list[dict]:
        out = [self.row(kind, c) for c in rows(self.cat, kind) if str(c.get("status", "live")) != "retired"]
        order = {"in play": 0, "off": 1, "not built": 2}
        out.sort(key=lambda r: (order[r["state"]], r["name"].lower()))
        return out


def gaps_of(r: dict) -> list[str]:
    g = []
    if r["picture"] != "yes":
        g.append("picture" if r["picture"] == "MISSING" else "own art")
    if "movement" in r and "no idle" in r["movement"]:
        g.append("idle")
    if r["sound"] != "yes":
        g.append("sound")
    if r["text"] == "MISSING":
        g.append("card text")
    if r["journal"] != "yes" and r["rank"] != "Token":
        g.append("journal")
    if r["test"] == "use-once only":
        g.append("expected result")
    if r["bot"] != "yes":
        g.append("bot")
    return g


def table(rows_: list[dict], monsters: bool) -> list[str]:
    head = ["Card", "Rank", "State", "Picture"] + (["Movement"] if monsters else []) + ["Sound", "Card text", "Journal", "Test", "Bot", "Still needs"]
    lines = ["| " + " | ".join(head) + " |", "|" + "---|" * len(head)]
    for r in rows_:
        cells = [r["name"], r["rank"], r["state"], r["picture"]] + ([r["movement"]] if monsters else []) + [r["sound"], r["text"], r["journal"], r["test"], r["bot"]]
        g = gaps_of(r)
        cells.append(", ".join(g) if g else "nothing")
        lines.append("| " + " | ".join(cells) + " |")
    return lines


def summary(all_: list[dict]) -> dict:
    play = [r for r in all_ if r["state"] == "in play"]
    return {
        "cards": len(all_),
        "in_play": len(play),
        "complete": sum(1 for r in play if not gaps_of(r)),
        "no_picture": sorted(r["id"] for r in play if r["picture"] == "MISSING"),
        "no_text": sorted(r["id"] for r in play if r["text"] == "MISSING"),
        "no_sound": sum(1 for r in play if r["sound"] != "yes"),
        "no_journal": sum(1 for r in play if r["journal"] != "yes" and r["rank"] != "Token"),
        "no_test": sum(1 for r in play if r["test"] == "use-once only"),
        "no_bot": sum(1 for r in play if r["bot"] != "yes"),
    }


def render(mon: list[dict], itm: list[dict]) -> str:
    s = summary(mon + itm)
    out = [
        "# Card pieces",
        "",
        "Which pieces each card has, and which it still needs. Written by",
        "`tools/qa/card_pieces.py`; do not edit by hand. Run it again after adding art, sound,",
        "text, a journal entry or a test.",
        "",
        f"**{s['in_play']} cards are in play. {s['complete']} of them have every piece.**",
        "",
        "| Missing piece | Cards in play without it |",
        "|---|---|",
        f"| A picture of any kind | {len(s['no_picture'])} |",
        f"| Card text | {len(s['no_text'])} |",
        f"| A sound | {s['no_sound']} |",
        f"| A journal entry | {s['no_journal']} |",
        f"| A test of what it should do (beyond being used once) | {s['no_test']} |",
        f"| A rule in the play-test bot | {s['no_bot']} |",
        "",
        "How to read the columns:",
        "",
        "- **Picture**: \"yes\" is the card's own art. \"icon only\" is a stock icon standing in.",
        "  \"MISSING\" shows the \"?\" stand-in tile in the game.",
        "- **Movement** (monsters): how many idle frames and attack frames exist.",
        "- **Sound**: the card's own sound when it is used (items) or acts (monsters).",
        "- **Card text**: \"plain\" means the card has no ability on purpose.",
        "- **Test**: every card in play is used or met once by the every-card tests. \"says/does\"",
        "  means it also has an expected result in `data/card-expectations.json`; \"N tests\"",
        "  means that many other self-tests name it; \"use-once only\" means neither.",
        "- **State**: \"in play\" can turn up in a run today. \"off\" is finished but switched off.",
        "  \"not built\" is planned.",
        "",
        "## Monsters",
        "",
    ]
    out += table(mon, True)
    out += ["", "## Items", ""]
    out += table(itm, False)
    out.append("")
    return "\n".join(out)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true", help="print a summary line; exit 1 on a card in play with no picture or text")
    ap.add_argument("--card", help="print one card's row as JSON")
    a = ap.parse_args()
    L = Lookups()
    mon, itm = L.all_rows("monsters"), L.all_rows("items")
    if a.card:
        hit = [r for r in mon + itm if r["id"] == a.card]
        if not hit:
            print(f"no card with id {a.card}")
            return 1
        r = dict(hit[0])
        r["still_needs"] = gaps_of(hit[0])
        print(json.dumps(r, indent=2))
        return 0
    s = summary(mon + itm)
    if a.check:
        hard_pic = [i for i in s["no_picture"] if i not in KNOWN_NO_PICTURE]
        bad = hard_pic + s["no_text"]
        line = f"{s['in_play']} in play, {s['complete']} complete, no picture {len(s['no_picture'])}, no text {len(s['no_text'])}, no sound {s['no_sound']}, no journal {s['no_journal']}, use-once only {s['no_test']}, no bot rule {s['no_bot']}"
        if bad:
            print("CARD_PIECES_FAIL " + line)
            for i in hard_pic:
                print(f"  in play with no picture: {i}")
            for i in s["no_text"]:
                print(f"  in play with no card text: {i}")
            return 1
        print("CARD_PIECES_OK " + line)
        return 0
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(render(mon, itm), encoding="utf-8", newline="\n")
    print(f"wrote {OUT.relative_to(ROOT)}: {s['in_play']} in play, {s['complete']} complete")
    return 0


if __name__ == "__main__":
    sys.exit(main())
