---
id: REQ-20261230-matchup-fx
status: open
priority: normal
pr: 1066
tip_sha: 91f8764d
branch: cursor/matchup-mode-shell-35c3
created: 2026-12-30T21:51:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: Matchup Mode (Ctrl+F9 or hub entry) — menu → Items quick → results; then Items Full group 1 → board
---

# Matchup FX + Pixel art on shell

FX module merged from #1068 into shell #1066. Confirm Pixel art rules and click/await behavior in F5.

## What to verify

- `card_frame.png` 9-slice margin 30, dark interior, light text, Nearest filtering
- `win_burst.png` plays once as 6×192 frames at 12 fps on finish celebrate
- Clicks on FX card views register a pick (not swallowed by STOP)
- Awaited `pop_in` / `resolve` always return (no hang); headless/selftests stay snappy
- Menu / matchup / results / board read as the wooden-table Pixel pack

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | matchup menu | open Matchup Mode | Items / Monsters / Close on Pixel panel; Nearest | 01-menu.png |
| 02 | matchup pair | start Items quick | Two card_frame cards, vs_emblem, table_bg; light text | 02-matchup.png |
| 03 | results | finish quick 10 | Your picks list with tab style; light text | 03-results.png |
| 04 | board | finish Full group 1 | S–F row_*.png labels as squares; compact cards | 04-board.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261230-matchup-fx/`

## Cloud note

Staged xvfb/opengl renders already at `design/handoff/matchup-fx-shots/` and `/opt/cursor/artifacts/matchup-0*.png` for PR review. Local F5 still needed to confirm live feel / win_burst timing.
