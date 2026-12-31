---
id: REQ-20261231-stone-slam-intro
status: open
priority: high
pr:
tip_sha: e3c0e0314
branch: playtest/latest
created: 2026-12-31T21:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Continue → enter a campaign dungeon (first delve)
---

# Stone-slam dungeon intro

Replaces the old seat pop-in nest with a fast stone-slam: outline (rim+hub+Sprout) falls in, background shakes, then seats slam clockwise from 12 o'clock. End-of-dungeon collapse is unchanged.

## What to verify

- Sprout is visible in the hub from the first frame of the fall.
- Outline (rim + hub only, no segments) lands on the exact gameplay rect; rect does not resize/move after land.
- Background shakes ~4–6px for ~0.25s after land (wheel itself does not shake).
- Segments slam one-by-one clockwise from 12 o'clock, ~0.25s apart, flying in radially with monster/HP/badges already on the piece.
- On impact: sprite-only inertia lean (3 o'clock leans left / travels left; 9 o'clock leans right), then snap; tiny 2px bg jolt per slam.
- No bouncy seat-pop ticks; crunchy boulder+crack slam SFX.
- Ready follows immediately after the last slam. Spin still 1.56s. Sprout draw size still 137px.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon | mid-fall of outline | rim+hub+Sprout visible; no seat wedges yet | 01-outline-fall.png |
| 02 | dungeon | just after outline land | exact gameplay rect; bg mid-shake OK | 02-outline-land.png |
| 03 | dungeon | first seat in flight (12 o'clock) | only top seat flying in; others empty | 03-first-slam.png |
| 04 | dungeon | 3 o'clock seat on impact / inertia | monster sprite offset/lean toward center (left) | 04-3oclock-inertia.png |
| 05 | dungeon | after last slam / ready | all seats seated; Sprout in hub; Take available | 05-ready.png |

## Pass criteria

- All rows shot at 1680×1040.
- Clockwise order and no early seat reveal readable from 01–05.
- Cloud also left `design/audit-shots/cursor/stone_slam_intro_staged.gif` (≤3MB, wheel crop).

## Outbox path

`playtest/repot/outbox/REQ-20261231-stone-slam-intro/`
