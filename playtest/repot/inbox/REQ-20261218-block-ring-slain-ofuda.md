---
id: REQ-20261218-block-ring-slain-ofuda
status: open
priority: normal
branch: playtest/latest
created: 2026-12-18T21:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight
---

# Block ring clear + Cube Slain + Ofuda face fit

Cloud ship for three live-playtest visual bugs. Optional Cherry screenshot QA (godot-mcp).

## What to verify

- After gaining Block, then spending it to 0 / Spin / Undo: no frozen ice-blue Block forge ring left over the Take-arc Block shield.
- Gelatinous Cube devour-replace: SLAIN stamp is gone once the live Cube sits in the seat (Cube readable, fightable).
- Ofuda hotbar card: glyph recipe fits inside the plate (two rows; no clipping past left/right edges).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Gain Block (e.g. Shield), Take hits to 0 Block, then Spin | Block pip shows 0; no stuck blue sparkle ring over the shield | 01-block-ring-clear.png |
| 02 | fight | Play Gelatinous Cube Curse to devour a weaker facing enemy | Seat shows live Cube; no SLAIN banner/stamp over it | 02-cube-slain-clear.png |
| 03 | fight | Ofuda in hotbar during a fight with living Neighbors | Ofuda face glyphs fully inside the card, two readable rows | 03-ofuda-face-fit.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261218-block-ring-slain-ofuda/`
