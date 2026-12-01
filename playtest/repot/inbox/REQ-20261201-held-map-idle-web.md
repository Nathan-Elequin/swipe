---
id: REQ-20261201-held-map-idle-web
status: open
priority: high
branch: cursor/held-map-idle-web-2e3d
created: 2026-12-01T21:55:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → cabin → open Grandpa's Map. Prefer Web Playtest / itch for lag; F5 desktop confirms walkers still animate.
---

# Grandpa's Map idle-open web budget

Cloud could not run a browser. After #587 (open spike), itch still spun fans while the map sat open. Web-only cuts: static fog (no drift tweens), static living figures (no facing strip / patrol / bob), cabin fire/lantern/pulses frozen under the scrim. Desktop visuals unchanged.

## What to verify

- Web / itch: open Grandpa's Map and leave it open ~10s — no "page is slowing down", fans stay quiet relative to b4a1247b.
- Desktop F5: fog still drifts on locked biomes; walkers still patrol and bob; cabin fire still animates under the map.
- Closing the map thaws cabin ambience on web (fire/lantern resume).
- Map layout, stamps, START HERE, launch unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | held map | cabin → open Grandpa's Map (web or F5) | parchment + fog/stamps + figures visible | 01-map-open-idle.png |
| 02 | cabin main | close map after open (web path) | fireplace / lantern animating again | 02-cabin-thaw.png |

## Pass criteria

- Web idle-open does not trip Zen/Edge slow-page warning from sitting on the map alone.
- Desktop still shows living fog + walkers.
- Shots at 1680×1040 (or note viewport).
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261201-held-map-idle-web/`
