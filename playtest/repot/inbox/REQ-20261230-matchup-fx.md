---
id: REQ-20261230-matchup-fx
status: open
priority: normal
pr: 1066
tip_sha: 83092e383b5d76507be429bf0fe69add8a0d8414
branch: cursor/matchup-mode-shell-35c3
created: 2026-12-30T21:51:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: Matchup Mode (Ctrl+Shift+M or hub Matchup) — menu → Items quick → results; then Items Full Common → board
---

# Matchup layout polish + FX

Layout pass on #1066: one card per side, clean chips, 10-pick results grid, menu on table, larger board chips.

## What to verify

- Matchup: one framed card per side (no second tall panel), rarity shown, VS large, table fills screen
- Compact chips: single name under icon (no doubles); readable on board and results
- Results: all 10 winners on one screen with who they beat
- Menu: wooden table backdrop; copy is “Pick which card is stronger. No ties — one has to win.”
- Board: chips sized to use the empty row width

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | matchup menu | open Matchup | table_bg visible; friendlier blurb | 01-menu.png |
| 02 | matchup pair | Items → Quick 10 | one card_frame each side; rarity; big VS | 02-matchup.png |
| 03 | results | finish quick 10 | 5×2 grid of 10; each shows beat &lt;loser&gt; | 03-results.png |
| 04 | board | Full → Common | large chips filling row width; one name each | 04-board.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261230-matchup-fx/`

## Cloud note

Staged main-scene shots are in `/opt/cursor/artifacts/matchup-0*.png` (not committed). Local F5 still needed for live art imports / feel.
