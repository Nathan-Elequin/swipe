---
id: REQ-20261201-biome-hud-title-color
status: open
priority: normal
pr: pending
tip_sha: pending
branch: cursor/biome-hud-title-color-a83c
created: 2026-12-01T20:55:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 → Brand New / map → start each tip biome (splash chrome top-left)
---

# Biome HUD title color

Biome-enter splash chrome title (top-left name plate) uses that biome’s map stamp wax color.

## What to verify

- Crystal Cavern title is icy blue (#7fa9c4), same as the map stamp wax.
- Verdant / Ashen / Cinder / Shadow titles match their map wax greens/browns/orange/purple.
- Dungeon / Delves lines stay cream; title stays readable on the dark plate.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | splash | start Crystal Cavern | title icy blue; Dungeon/Delves cream | 01-crystal-title.png |
| 02 | splash | start Verdant Hollow | title green wax | 02-verdant-title.png |

## Pass criteria

- Title color matches map stamp wax for that biome.
- No layout shift of the chrome stack.

## Outbox path

`playtest/repot/outbox/REQ-20261201-biome-hud-title-color/`
