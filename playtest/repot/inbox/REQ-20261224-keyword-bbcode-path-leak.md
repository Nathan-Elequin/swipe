---
id: REQ-20261224-keyword-bbcode-path-leak
status: open
priority: high
branch: cursor/keyword-bbcode-path-leak-5545
created: 2026-12-24T18:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → fight → pick-2 reward with Spiked Shield (or any Attack/Block ability card)
---

# Keyword BBCode path leak fix

Player-facing ability text was showing literal `res://assets/ui/keyword/kw_attack.png` / `kw_block.png` after the icon on reward cards (Spiked Shield pick-2). Root cause: Attack/Block chips have no `[url]` tip wrap, so a second `with_def_link` stripped `[img]` tags and left the path in the visible word. Formatter is now idempotent and BBCode-tag-aware.

## What to verify

- Spiked Shield ability on pick-2 / showcase card: icons + **Attack** / **Block** words only — zero `res://` or `kw_` path text.
- Hotbar inspect / hover for Attack and Block items: same clean chips.
- Combat log lines with keywords still show icons + styled words, no path leaks.
- Double-paint / refresh does not corrupt already-painted ability text.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight pick-2 | Spiked Shield on a reward/showcase card | Ability shows keyword icons + Attack/Block words; no `res://` or `kw_*.png` text | 01-spiked-shield-ability.png |
| 02 | fight inspect | Inspect any Attack item (e.g. Longsword / Throwing Knife) | Ability/value chips clean — icon + word, no path leak | 02-attack-inspect.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-keyword-bbcode-path-leak/`
