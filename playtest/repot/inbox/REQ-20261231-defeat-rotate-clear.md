---
id: REQ-20261231-defeat-rotate-clear
status: open
priority: high
branch: playtest/latest
created: 2026-12-31T23:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → start a dungeon fight; defeat the facing monster
---

# Defeat rotate — dead seat clears before hole rides to 12

Regression from Heavy wood Pass 3 (#1084): after a Defeat, the dead monster portrait still rode the wheel while the vacant seat rotated to 12 o'clock for the next dungeon-deck place. Tip fix syncs `wheel_view.slices[index]` on vacate (and before hole-fill rotate). Double-defeat refill (#1087), heavy-wood collapse, and stone-slam intro stay intact.

Cloud frame strips (staged desync vs fixed):
`design/audit-shots/cursor/defeat_rotate_before.png`
`design/audit-shots/cursor/defeat_rotate_after.png`

## What to verify

- Defeat the facing monster in a real campaign fight (not instant/QA).
- Death / SLAIN plays, then the seat paints empty (no corpse / badges) before the hole rotates up to 12 for the next place.
- The next monster from the dungeon deck still seats normally after loot pick-2.
- A double defeat (face + neighbor) still refills both seats before auto-Spin.
- End-of-dungeon heavy-wood collapse still cracks empty wedges (no portraits on falling pieces).
- Wheel never resizes mid-fight; spin stays the 1.56s cubic in-out.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | mid-fight, facing monster just defeated, hole starting to rotate to 12 | vacated seat empty — no dead portrait/badges on that wedge | 01-empty-during-rotate.png |
| 02 | combat | same fight, a few frames later mid-rotate | empty hole still empty while neighbors ride; next monster not yet seated | 02-empty-mid-rotate.png |
| 03 | combat | after deck place into that hole | new living monster seated; wheel size unchanged | 03-next-seated.png |

## Pass criteria

- All rows 1680×1040.
- 01/02 show no dead monster on the rotating vacated seat.
- 03 shows a living replacement; wheel rect unchanged from pre-defeat.
