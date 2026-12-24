---
id: REQ-20261224-picker-prize-face-selftest
status: open
priority: normal
branch: cursor/picker-prize-face-selftest-bf6b
tip_sha: 4f42f5dcb
created: 2026-12-24T21:40:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New (goal / commitment picker)
---

# Picker Pick tag clearance + independent face sizes

After PR #903, the Pick tag sat 3 px past the card bottom on the Abyss card (`725` vs `722`). This ships a 6 px upward nudge (gap under the face band `12` → `6`) and updates the face selftest so Verdant / Crystal stay at 17 px while Abyss may size down independently.

## What to verify

- On all three goal cards, Pick clears the bottom edge with a few pixels of margin (no clip).
- Designer lines on Verdant / Crystal stay large and readable (17 px); Abyss/Lich may be slightly smaller and still fits beside the mystery prize without overlapping Pick.
- No text overlap between the face line and the Pick tag.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title picker | Brand New → goal picker (choose) | All three Pick tags fully inside the card; Verdant/Crystal face lines look full-size; Abyss line fits beside prize | 01-picker-pick-clearance.png |

## Pass criteria

- Shot at 1680×1040.
- Pick tags are fully visible inside each card frame (not cut by the bottom edge).
- Face lines do not collide with Pick.

## Outbox path

`playtest/repot/outbox/REQ-20261224-picker-prize-face-selftest/`
