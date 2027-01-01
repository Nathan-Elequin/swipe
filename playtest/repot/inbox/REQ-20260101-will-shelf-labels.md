---
id: REQ-20260101-will-shelf-labels
status: open
priority: normal
branch: cursor/will-shelf-labels-f0fd
created: 2026-01-01T21:00:00Z
updated: 2026-01-01T21:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: cabin Hall trophy shelf via F5 playtest hub → Middle Progress → home with a haul
---

# Will shelf placement = Will points

Design change: shelf placement animation and Will points are the same accomplishment.
Animate only items never on the shelf in this save; every animated land pays pts > 0 with burst + "+N First time home!".
Already-on-shelf: no animation, no burst, no points, no stamp.
Used item new to shelf (half already in-run): animates and pays remaining half (flip helper `_will_animate_used_new_shelf`).

## What to verify

- First-time unused item lands with "+N First time home!" and the Will burst.
- Used item new to the shelf (after dungeon half-pay) lands the same way with the remaining half as N.
- An item already on the shelf does not fly again and shows no Will shelf label.
- There is no "Already in the Will" / "Paid in the dungeon" stamp.
- Copy comes from `will.shelf.first` in `data/player-copy.json` (no Tier / ATK / Enemy).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | hall | unused first-time Rare lands | float reads "+16 First time home!" (or that item's home worth) | 01-first-time.png |
| 02 | hall | used item new to shelf after half-pay | float reads "+N First time home!" for the remainder | 02-used-remainder.png |
| 03 | hall | already-on-shelf / already-homed return | no float, no stamp | 03-already-silent.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- Cloud also left xvfb frames under `/opt/cursor/artifacts/will-shelf-0*.png` for reference.

## Outbox path

`playtest/repot/outbox/REQ-20260101-will-shelf-labels/`
