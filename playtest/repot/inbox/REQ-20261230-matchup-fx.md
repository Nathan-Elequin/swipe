---
id: REQ-20261230-matchup-fx
status: open
priority: normal
pr: 1066
tip_sha: f9f346767aba686bc5d9615bd353fe4529fb4c52
branch: cursor/matchup-mode-shell-35c3
created: 2026-12-30T21:51:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: Matchup Mode (Ctrl+Shift+M or hub Matchup) — menu → Items quick → results; then Items Full Common → board
---

# Matchup layout polish + FX

Second layout pass on #1066: board fits S–F + buttons, neutral art fallback, equal cards, opaque table, brighter results text. Safety follow-up: cards+VS centered vertically as a group.

## What to verify

- Board: all six rows (S–F) and Copy/Done/Back visible at once for Common (~39); short chips with icon beside name; a piled row scrolls horizontally
- Art: same `item_tex` / `monster_still` lookup as the game; missing art → quiet wood tile (not blue/?)
- Matchup: equal-height cards; cards + VS emblem centered vertically as one group; prompt on a readable plate
- Backdrop: opaque full-screen table on menu / play / results / board (no game strip at the top)
- Results: secondary lines (round, beat, rarity) larger and brighter

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | matchup menu | open Matchup | opaque table full bleed; friendlier blurb | 01-menu.png |
| 02 | matchup pair | Items → Quick 10 | cards+VS vertically centered as a group; prompt plate; rarity | 02-matchup.png |
| 03 | results | finish quick 10 | 5×2 grid; bright beat/rarity lines | 03-results.png |
| 04 | board | Full → Common | S–F + buttons on one screen; short side-by-side chips | 04-board.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261230-matchup-fx/`

## Cloud note

Staged main-scene shots are in `/opt/cursor/artifacts/matchup-0*.png` (not committed). Local F5 still needed for live art imports / feel.
