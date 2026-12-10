---
id: REQ-20261210-petrify-overlay
status: open
priority: high
branch: playtest/latest
base: playtest/latest
created: 2026-12-10T21:30:00Z
created_by: local-cursor
viewport: 1680x1040
entry: F5 playtest hub → Continue or Brand New into a fight with Gargoyle. REAL-PLAYER QA only — injected mouse/key via godot-mcp. No jump-to-screen hooks.
---

# Petrify overlay stays on the stoned item

Hotbar refresh and hover-end were calling `set_no_effect(false)`, which ran `set_petrified(false)` and wiped Gargoyle / Hydra / Basilisk stone. Logic still blocked Use (log: petrify Throwing Knife, then Used petrified). Throwing Knife stayed full color while Used lantern / empty chakram still showed the unplayable hatch. Fix: do not clear real petrify from the no-effect ghost; re-apply stone look after pass5; match unplayable hatch wash; full litho on the sprite (no leftover hue).

## What to verify

- Spin Gargoyle with Throwing Knife as the highest Attack item: knife plate gets hatch + stone grain like a Used card, not live red art.
- Face glyphs (3 / slash / 1 / hand) and the 3/1 chip grey with the plate.
- After using another item (Lantern) and hovering off the knife, petrify look still holds.
- Hydra even-item petrify and Basilisk stone use the same overlay, not only Gargoyle.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Spin Gargoyle so Throwing Knife is petrified; other items may be Used | Knife has the same grey hatch overlay as Used lantern / unplayable chakram | 01-knife-petrify.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
