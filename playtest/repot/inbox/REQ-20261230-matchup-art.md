---
id: REQ-20261230-matchup-art
status: open
priority: normal
branch: cursor/matchup-art-assets-8f5c
created: 2026-12-30T21:40:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Matchup results if that screen is already on this branch; otherwise inspect the PNGs and contact sheet
---

# Matchup mode optional art

Optional Crypt Classic PNGs under `res://assets/matchup/` for the matchup results screen. RESULTS loads `tab.png` and `card_frame.png` if present. The other files are ready for later load-if-present wiring. No combat, catalog, or player-copy changes.

## What to verify

- `tab.png` is 192×64, dark interior, gold rim, blank (no baked words). Light tab labels stay readable. 9-slice L/R 20 · T/B 16 does not squash the rim.
- `card_frame.png` is 96×128 with a transparent inner hole and a gold inner rim.
- `table_bg.png` is 1680×1040 wooden tabletop, no brass studs on the left/right edges.
- `vs_emblem.png` reads as VS. `point_token.png` reads as +1. `win_burst.png` is a gold pixel burst.
- Rank plates `row_S.png` through `row_F.png` are 48×32 and the letter is readable.
- Contact sheet: `design/visual/matchup-art/contact_sheet.png`.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | files | Open `design/visual/matchup-art/contact_sheet.png` | All 12 assets visible; VS and +1 readable; rank letters S A B C D F | 01-contact-sheet.png |
| 02 | matchup results | If Matchup results is on this checkout: F5 → Matchup → finish a run | Tab buttons use the dark wood tab; light labels readable; card frame hole shows the card | 02-results-tabs.png |
| 03 | matchup results | Same screen, Your picks | Card frames do not cover the card face; no magenta missing-texture | 03-results-cards.png |

If Matchup results is not on this branch yet, mark 02 and 03 as blocked with that reason and still shoot 01.

## Pass criteria

- Shot 01 at native contact-sheet size (or note if scaled).
- Shots 02–03 at 1680×1040 when the results screen exists.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261230-matchup-art/`
