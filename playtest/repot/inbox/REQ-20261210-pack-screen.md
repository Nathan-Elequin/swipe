---
id: REQ-20261210-pack-screen
status: open
priority: high
branch: cursor/pack-screen-polish-3d9e
created: 2026-12-10T21:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New (fresh save) → play until a clear leaves you with more than 3 items → rope exit room → open the Carry-3 pack bag (room bag hotspot or portal reminder → Open bag). Input only via godot-mcp injected events — never OS-level control, no dev hooks, no jump-to-screen, no console cheats.
---

# Pack for the next delve — redesign verify

Cloud redesign of `scripts/cabin/carry3_ui.gd`: real hotbar `item_card.gd` path (showcase + ability text + rarity rim), header above the backpack plate rim, new-star from cabinet claim, bag slots show scaled ItemCards, opaque scrim covers Feedback chrome, no stray cards outside the plate.

**Follow-up polish:** also drain `REQ-20261210-pack-polish` on the same branch (hover containment, leave/keep chrome, READY/Delve inset, 2-col scroll pool). Prefer that request's shot table when verifying the Dec 10 declutter.

## What to verify

- Pool cards are real ItemCards (title, icon, number/glyphs, ability text, copper/silver/gold rim) — not blank frames with only an icon + leave chip.
- Title / subtitle / "keeping · n of 3" sit cleanly above the painted backpack frame (no overlap of the wood/gold rim).
- New gold star appears top-right only on items not yet claimed in the trophy cabinets (same rule as hotbar).
- Bag slots on the right read as the destination and show chosen cards; click removes.
- Chosen pool cards look chosen (dim + mark), not only a tag change.
- Feedback button and "Right-click a Monster/Item…" tip do not bleed through the overlay.
- No stray duplicate card floating outside the backpack plate.
- Delve + "n / 3 READY" still work and do not fight the frame.
- Closing the overlay hides the plate (Dec 9 keep).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rope exit / pack | fresh save → clear with >3 items → open pack with 0 picked | title above plate; pool shows ability text; at least one new star if any unclaimed; empty bag slots; no Feedback bleed; no stray card | 01-pack-0-picked.png |
| 02 | rope exit / pack | same run; click one pool card into the bag | bag slot 1 shows that ItemCard; pool card looks chosen; keeping shows 1 of 3 | 02-pack-1-picked.png |
| 03 | rope exit / pack | pick until 3 / 3 READY | three bag cards filled; Delve enabled; layout still inside plate | 03-pack-3-picked.png |
| 04 | rope exit / pack | hover one pool card (mouse enter) | same hover/inspect detail as hotbar (fly tip / plate) over the pack UI | 04-pack-card-hover.png |
| 05 | rope exit / pack | pool includes a new unclaimed unique and a claimed unique | gold new-star only on the unclaimed card | 05-pack-new-star.png |

## Pass criteria

- All rows shot at 1680×1040 via real-player godot-mcp input only.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261210-pack-screen/`
