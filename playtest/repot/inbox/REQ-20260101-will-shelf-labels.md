---
id: REQ-20260101-will-shelf-labels
status: open
priority: normal
branch: cursor/will-shelf-labels-f0fd
created: 2026-01-01T21:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: cabin Hall trophy shelf via F5 playtest hub → Middle Progress → home with a haul
---

# Will shelf landing labels

Every trophy-shelf landing now explains Grandpa's Will: first-time float, already stamp, or paid-in-dungeon stamp. Payout math unchanged.

## What to verify

- First-time unused item lands with a floating "+N First time home!" and the Will burst.
- A repeat (already counted) item lands with a small "Already in the Will" parchment stamp and no points/burst.
- A used item lands with a small "Paid in the dungeon" stamp and no points/burst.
- Copy comes from `will.shelf.*` in `data/player-copy.json` (no Tier / ATK / Enemy).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | hall | unused first-time Rare lands | float reads "+16 First time home!" (or that item's home worth) | 01-first-time.png |
| 02 | hall | repeat already-homed item lands | stamp "Already in the Will", no +N burst | 02-already.png |
| 03 | hall | used item lands after dungeon half-pay | stamp "Paid in the dungeon", no +N burst | 03-dungeon.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- Cloud also left xvfb frames under `/opt/cursor/artifacts/will-shelf-0*.png` for reference.

## Outbox path

`playtest/repot/outbox/REQ-20260101-will-shelf-labels/`
