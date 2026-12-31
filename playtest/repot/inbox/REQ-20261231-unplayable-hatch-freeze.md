---
id: REQ-20261231-unplayable-hatch-freeze
status: open
priority: high
branch: cursor/unplayable-hatch-clip-7e03
created: 2026-12-31T17:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → fight Ice Queen + Oligarch with Attack items in hand; Spin so Blizzard freezes Attacks and Wealth Tax locks lower-rarity seats
---

# Unplayable hatch on Frozen (and every lock)

Cloud ship: Frozen hotbar seats kept their ice aura but skipped the shared diagonal gray hatch that Wealth Tax / condition locks already use. `ItemCard._wants_unplayable_hatch()` now covers spent, condition locks, and real Freeze; `main` wires `_item_look.unplayable` into `set_condition_unplayable` even when stoned.

Follow-up: hatch strokes are clipped to the chrome plate (`_pin_hatch_to_plate` + `_draw_hatch_line_clipped` + canvas-item clip) so Frozen matches Wealth Tax extent — no spill past the card rect (ice aura stays outside the hatch).

Staged before/after (not a real playthrough): `design/visual/unplayable-hatch-2026-12-31/before_after.png`.

## What to verify

- Frozen Attack items (Ice Queen Blizzard) keep the ice aura and also show the same gray hatch / wash as Wealth Tax locks.
- Hatch on Frozen stays inside the card chrome (same extent as Sling / Quiet Bell) — no parallelogram in the row gap or past the left rim.
- Wealth Tax locked seats look unchanged.
- A normal playable seat has no hatch.
- Wheel size/position unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Ice Queen face + Oligarch on wheel; Attack + lower-rarity items in hand; after Spin | Chain/Longbow (or frozen Attacks): ice + hatch; Wealth Tax seats: same hatch; playable seat clear | 01-frozen-and-wealthtax-hatch.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261231-unplayable-hatch-freeze/`
