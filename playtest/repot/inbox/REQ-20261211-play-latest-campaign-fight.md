---
id: REQ-20261211-play-latest-campaign-fight
status: open
priority: high
branch: playtest/latest
created: 2026-12-11T08:20:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → home/Settings with bottom Play Latest (editor DevFlag)
---

# Play Latest launches current 6-seat campaign fight

Follow-up to #617: `_dev_enter` put Nathan in legacy 10-slice. Play Latest now starts a campaign-shaped fight (6 wheel + 4 dungeon deck + 3 Moves / movement arrows) seeded from `recent-edits`, skipping the map.

## What to verify

- **Play Latest** never opens the campaign map and never shows a 10-slice wheel.
- Ready fight: **6 monsters** on the wheel, **4** in the dungeon deck, **3 Moves** with movement arrows.
- B.R.I.C.K. and Speed Demon are among the 6 on the wheel.
- Hand has up to **6** newest items.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight ready | Click Play Latest from Settings/home | 6-seat wheel, dungeon deck count 4, Moves=3 with arrows, no map | 01-play-latest-campaign-ready.png |
| 02 | fight ready | Same setup; inspect/note brick + speed_demon | brick and speed_demon visible on the wheel | 02-play-latest-brick-speed.png |

## Pass criteria

- Both shots at 1680×1040.
- Shot 01 is Ready combat HUD (not map, not 10-slice).
- Moves pip / arrows visible; dungeon deck shows 4.

## Outbox path

`playtest/repot/outbox/REQ-20261211-play-latest-campaign-fight/`
