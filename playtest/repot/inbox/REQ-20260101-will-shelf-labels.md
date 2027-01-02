---
id: REQ-20260101-will-shelf-labels
status: open
priority: normal
branch: cursor/will-shelf-labels-f0fd
created: 2026-01-01T21:00:00Z
updated: 2026-01-01T22:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: cabin Hall trophy shelf via leave credit → homecoming ceremony (Middle Progress save)
---

# Will shelf = first-time unused home only

Final design: Will points from (1) defeating monsters and (2) first-time unused shelf home only.
Using an item earns nothing. Used finds get no shelf animation and no points.
Already-on-shelf: no animation, no points. Soup unchanged.

Cloud xvfb frames are shot on the real Hall homecoming path (satchel → fly / silent claim → Will burst), not a dungeon-wheel float stub.

## What to verify

- Unused never-shelved item lands with parchment "+N First time home!" (ink on paper, Will-bar contrast) and the Will burst (N = home rank worth). Will bar shows the points landing.
- Used item (even new to the shelf) does not fly for Will and shows no Will shelf label (silent board claim OK).
- Already-on-shelf item does not fly again and shows no Will shelf label.
- Rest floor no longer promises half-pay for used finds.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | hall | unused first-time Rare lands | parchment "+16 First time home!" + Will bar | will-shelf-01-first-time.png |
| 02 | hall | used item in haul | no First time home float | will-shelf-02-used-silent.png |
| 03 | hall | already-on-shelf return | no float / no stamp | will-shelf-03-already-silent.png |

## Pass criteria

- All rows shot at 1680×1040 on Hall trophy shelf (not empty dungeon wheel).
- Cloud xvfb frames under `/opt/cursor/artifacts/will-shelf-0*.png`.

## Outbox path

`playtest/repot/outbox/REQ-20260101-will-shelf-labels/`
