---
id: REQ-20261224-scary-mask-unplayable
status: open
priority: high
branch: cursor/scary-mask-unplayable-d32c
created: 2026-12-24T21:40:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → fight with Scary Mask in hand; face a non-lethal hit (e.g. high Block / low ATK), then a lethal hit
---

# Scary Mask unplayable hatch when Take is not lethal

Cloud ship: Scary Mask was bright/playable in the hotbar whenever incoming damage was not lethal. `_item_view` already set `can_use` false, but `_item_look` omitted `scary_mask` from the conditional unplayable list, so the hatch never appeared and clicks stamped USED / "cannot (not lethal)" into the combat log.

## What to verify

- Facing a non-lethal monster hit with Scary Mask in hand: the card shows the same diagonal unplayable hatch as other conditional unplayables (dim/locked).
- Clicking that hatched card does not add a USED Scary Mask combat-log stamp.
- Facing a lethal hit (Take would kill you): Scary Mask is bright/playable again (no hatch) and still works (Flee + −1 HP + Keep).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Scary Mask in hand; Block high enough that face ATK is not lethal | Scary Mask hatched/unplayable; −1 heart glyph absent | 01-scary-mask-nonlethal.png |
| 02 | fight | Same fight; drop Block / raise ATK so Take is lethal | Scary Mask bright/playable; Flee + −1 + Keep glyphs | 02-scary-mask-lethal.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-scary-mask-unplayable/`
