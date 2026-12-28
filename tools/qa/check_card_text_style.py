#!/usr/bin/env python3
"""Headless Spinheritance card-text style linter (Slice 2).

Checks player-facing catalog + keyword fields against design/card-text-style.md.

Fails on:
  - the word "tier" in player-facing card text
  - "enemy" / "Enemy" / "ENEMY" (canonical noun is Monster)
  - "Deal N Attack" (use "Attack N")
  - "deal damage" / "Deal Damage" ambiguity
  - lowercase standalone "neighbor" (must be Neighbor)
  - item first-person "I split" / "I break" leftovers

Exclusions (do not fail):
  - warhorn, oddjob (entire card)
  - living_armor reminder + explainer (author-locked)

Usage (repo root):
  python3 tools/qa/check_card_text_style.py
"""

from __future__ import annotations

import json
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
CATALOG = os.path.join(ROOT, "data", "catalog.json")
KEYWORDS = os.path.join(ROOT, "data", "keyword-defs.json")

SKIP_CARDS = {"warhorn", "oddjob"}
LIVING_ARMOR_SKIP_FIELDS = {"reminder", "explainer"}
TEXT_FIELDS = ("ability", "explainer", "reminder", "call_name", "log_hint")

RX_TIER = re.compile(r"\btier\b", re.I)
RX_ENEMY = re.compile(r"\benemies\b|\benemy\b", re.I)
RX_DEAL_ATTACK = re.compile(r"\bdeal\s+\d+\s+attack\b", re.I)
RX_DEAL_DAMAGE = re.compile(r"\bdeal(?:ing)?\s+damage\b", re.I)
RX_NEIGHBOR_LOWER = re.compile(r"(?<![A-Za-z])neighbor(?![A-Za-z])")
RX_ITEM_I_SPLIT = re.compile(r"\bI split in half\b|\bI break\b")


def _hits_for(text: str, *, is_item: bool) -> list[str]:
    out: list[str] = []
    if not text:
        return out
    if RX_TIER.search(text):
        out.append("tier")
    if RX_ENEMY.search(text):
        out.append("enemy")
    if RX_DEAL_ATTACK.search(text):
        out.append("Deal N Attack")
    if RX_DEAL_DAMAGE.search(text):
        out.append("deal damage")
    if RX_NEIGHBOR_LOWER.search(text):
        out.append("lowercase neighbor")
    if is_item and RX_ITEM_I_SPLIT.search(text):
        out.append("item first-person I split/break")
    return out


def _scan_cards(cards: list, *, is_item: bool) -> list[str]:
    fails: list[str] = []
    for c in cards:
        cid = str(c.get("id", ""))
        if cid in SKIP_CARDS:
            continue
        for field in TEXT_FIELDS:
            if cid == "living_armor" and field in LIVING_ARMOR_SKIP_FIELDS:
                continue
            text = c.get(field)
            if not isinstance(text, str) or text == "":
                continue
            for kind in _hits_for(text, is_item=is_item):
                fails.append(f"{cid}.{field}: {kind} — {text[:100]}")
    return fails


def _scan_keywords(data) -> list[str]:
    fails: list[str] = []

    def walk(o, path: str = "") -> None:
        if isinstance(o, dict):
            for k, v in o.items():
                p = f"{path}.{k}" if path else str(k)
                if isinstance(v, str) and k in ("title", "body", "text", "label", "def", "definition"):
                    for kind in _hits_for(v, is_item=False):
                        fails.append(f"keyword{p}: {kind} — {v[:100]}")
                else:
                    walk(v, p)
        elif isinstance(o, list):
            for i, v in enumerate(o):
                walk(v, f"{path}[{i}]")

    walk(data)
    return fails


def main() -> int:
    with open(CATALOG, encoding="utf-8") as f:
        cat = json.load(f)
    fails: list[str] = []
    fails += _scan_cards(cat.get("items", []), is_item=True)
    fails += _scan_cards(cat.get("monsters", []), is_item=False)
    if os.path.isfile(KEYWORDS):
        with open(KEYWORDS, encoding="utf-8") as f:
            fails += _scan_keywords(json.load(f))
    if fails:
        print(f"CARD_TEXT_STYLE_FAIL {len(fails)}")
        for row in fails:
            print(" ", row)
        return 1
    print("CARD_TEXT_STYLE_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
