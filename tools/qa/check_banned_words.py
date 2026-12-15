#!/usr/bin/env python3
"""Banned-word check for anything a player can read.

Retired words (Nathan, 2026-12-11):
  - "owner" for monsters (old "steal your items back" story)  -> say "monster"
  - "Tier" / "Weak" / "Tough" / "Deadly" as rank words        -> Minion / Elite / Boss,
                                                                Common / Uncommon / Rare
  - "Adventure Mode" / "Challenge Mode" / "Challenge only"    -> there is one mode, the campaign
  - "Swipe" as the game's name, and the old tagline           -> Spinheritance

What is scanned:
  - data/player-copy.json   rows[].text
  - data/catalog.json       items[] and monsters[] player-text fields
  - data/lore.json          every prose string (not the writer-only glossary/instructions)
  - data/keyword-defs.json  title/body of entries shown to players
  - project.godot           config/name and config/description
  - scripts/**/*.gd         string literals that read like prose (not scripts/dev, not comments,
                            not print/assert/telemetry lines)

Hits that already existed when this check was added live in
tools/qa/banned_words_baseline.json. They do not fail the check, so the list can only
shrink: a NEW hit fails, and a fixed one is reported so the baseline can be trimmed.

Usage (repo root):
  python3 tools/qa/check_banned_words.py            # exit 1 on any new hit
  python3 tools/qa/check_banned_words.py --update   # rewrite the baseline from what is there now
  python3 tools/qa/check_banned_words.py --list     # print every hit, baseline ones included
"""
from __future__ import annotations

import hashlib
import io
import json
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BASELINE = os.path.join(ROOT, "tools", "qa", "banned_words_baseline.json")

# (label, compiled regex, what to write instead)
RULES = [
    ("owner", re.compile(r"\bowners?(?:'s)?\b", re.I), 'say "monster" (or "enemy" for the one facing you)'),
    ("old tagline", re.compile(r"who owned it|steal the shiny", re.I), "use the Grandpa Bartleby story, not the old thief story"),
    # "Tier List" is the playtest feedback feature, not a rank word.
    ("Tier", re.compile(r"\bTiers?\b(?! [Ll]ists?\b)"), "use the rank word: Minion / Elite / Boss, or Common / Uncommon / Rare"),
    ("Weak/Tough/Deadly", re.compile(r"\b(?:Weak|Tough|Deadly)\b"), "monster ranks are Minion / Elite / Boss"),
    ("mode name", re.compile(r"\b(?:adventure|challenge) mode\b|\bchallenge only\b", re.I), "there is one mode: the campaign"),
    ("Swipe", re.compile(r"\bSwipe\b"), 'the game is called "Spinheritance"'),
]
# In data files, player text may also use the lowercase rank word.
DATA_ONLY_RULES = [
    ("Tier", re.compile(r"\btiers?\b(?! lists?\b)"), "use the rank word: Minion / Elite / Boss, or Common / Uncommon / Rare"),
]

CARD_TEXT_FIELDS = ("name", "ability", "explainer", "call_name", "reminder", "log_hint", "speech", "special")
LORE_SKIP_KEYS = {"id", "instructions", "status", "updated", "glossary", "name_ref", "unlock", "words"}

GD_SKIP_DIRS = ("scripts/dev/",)
GD_SKIP_LINE = re.compile(r"\b(?:print|prints|print_debug|printerr|push_warning|push_error|assert|_telem|_log_dev|_dbg)\s*\(")
GD_STRING = re.compile(r'"((?:[^"\\\n]|\\.)*)"')


def _read(rel: str) -> str:
    with io.open(os.path.join(ROOT, rel), encoding="utf-8") as fh:
        return fh.read()


PLACEHOLDER = re.compile(r"\{[A-Za-z0-9_]+\}")


def _scan(text: str, data: bool):
    text = PLACEHOLDER.sub(" ", text)  # "{tier}" is a fill-in slot, not a word the player reads
    rules = RULES + DATA_ONLY_RULES if data else RULES
    seen = set()
    for label, rx, fix in rules:
        if label in seen:
            continue
        m = rx.search(text)
        if m:
            seen.add(label)
            yield label, m.group(0), fix


def _hit(rel: str, where: str, text: str, label: str, word: str, fix: str) -> dict:
    norm = " ".join(text.split())
    fp = hashlib.sha1(("%s|%s|%s" % (rel, label, norm)).encode("utf-8")).hexdigest()[:12]
    return {"fp": fp, "file": rel, "where": where, "term": label, "word": word, "fix": fix,
            "text": norm if len(norm) <= 110 else norm[:107] + "..."}


def collect() -> list:
    hits = []

    def add(rel, where, text, data=True):
        if not isinstance(text, str) or not text.strip():
            return
        for label, word, fix in _scan(text, data):
            hits.append(_hit(rel, where, text, label, word, fix))

    rel = "data/player-copy.json"
    for row in json.loads(_read(rel)).get("rows", []):
        add(rel, "key " + str(row.get("key", "?")), row.get("text"))

    rel = "data/catalog.json"
    cat = json.loads(_read(rel))
    for group in ("items", "monsters"):
        for card in cat.get(group, []):
            for field in CARD_TEXT_FIELDS:
                add(rel, "%s %s.%s" % (group[:-1], card.get("id", "?"), field), card.get(field))

    rel = "data/lore.json"

    def walk(node, path):
        if isinstance(node, dict):
            for k, v in node.items():
                if k in LORE_SKIP_KEYS:
                    continue
                walk(v, path + [str(k)])
        elif isinstance(node, list):
            for i, v in enumerate(node):
                walk(v, path + [str(i)])
        else:
            add(rel, ".".join(path), node)

    walk(json.loads(_read(rel)), [])

    rel = "data/keyword-defs.json"
    for key, entry in json.loads(_read(rel)).items():
        if isinstance(entry, dict) and entry.get("player_show", True):
            add(rel, key + ".title", entry.get("title"))
            add(rel, key + ".body", entry.get("body"))

    rel = "project.godot"
    for line in _read(rel).splitlines():
        m = re.match(r'config/(name|description)="(.*)"\s*$', line)
        if m:
            add(rel, "config/" + m.group(1), m.group(2))

    for base, _dirs, files in os.walk(os.path.join(ROOT, "scripts")):
        for name in files:
            if not name.endswith(".gd"):
                continue
            rel = os.path.relpath(os.path.join(base, name), ROOT).replace("\\", "/")
            if rel.startswith(GD_SKIP_DIRS):
                continue
            for n, line in enumerate(_read(rel).splitlines(), 1):
                stripped = line.lstrip()
                if stripped.startswith("#") or GD_SKIP_LINE.search(line):
                    continue
                code = line.split(" # ")[0] if " # " in line and line.count('"') % 2 == 0 else line
                for lit in GD_STRING.findall(code):
                    # Prose only: identifiers, dictionary keys and resource paths have no space.
                    # "X-..." are request headers, never shown.
                    if " " not in lit.strip() or lit.startswith(("res://", "user://", "X-")):
                        continue
                    for label, word, fix in _scan(lit, False):
                        h = _hit(rel, "line %d" % n, lit, label, word, fix)
                        hits.append(h)
    return hits


def main(argv) -> int:
    try:
        sys.stdout.reconfigure(encoding="utf-8")
    except Exception:
        pass
    hits = collect()
    by_fp = {}
    for h in hits:
        by_fp.setdefault(h["fp"], h)

    if "--update" in argv:
        rows = sorted(({"fp": h["fp"], "file": h["file"], "term": h["term"], "text": h["text"]}
                       for h in by_fp.values()), key=lambda r: (r["file"], r["term"], r["fp"]))
        with io.open(BASELINE, "w", encoding="utf-8", newline="\n") as fh:
            json.dump({"note": "Existing banned-word hits. This list may only shrink. "
                               "Regenerate with: python3 tools/qa/check_banned_words.py --update",
                       "hits": rows}, fh, indent=1, ensure_ascii=False)
            fh.write("\n")
        print("BANNED_WORDS baseline written: %d existing hits" % len(rows))
        return 0

    known = set()
    if os.path.exists(BASELINE):
        known = {r["fp"] for r in json.loads(_read(os.path.relpath(BASELINE, ROOT))).get("hits", [])}

    if "--list" in argv:
        for h in sorted(by_fp.values(), key=lambda r: (r["file"], r["where"])):
            print("%s  %s  [%s]  %s" % ("old" if h["fp"] in known else "NEW", h["file"], h["term"], h["text"]))

    new = [h for h in by_fp.values() if h["fp"] not in known]
    fixed = len(known - set(by_fp))
    left = len(known & set(by_fp))
    for h in sorted(new, key=lambda r: (r["file"], r["where"])):
        print('BANNED_WORD %s (%s): "%s" in: %s' % (h["file"], h["where"], h["word"], h["text"]))
        print("  fix: " + h["fix"])
    if fixed:
        print("BANNED_WORDS note: %d old hits are gone. Shrink the baseline: "
              "python3 tools/qa/check_banned_words.py --update" % fixed)
    if new:
        print("BANNED_WORDS_FAIL %d new, %d old still to clean up" % (len(new), left))
        return 1
    print("BANNED_WORDS_OK 0 new, %d old still to clean up" % left)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
