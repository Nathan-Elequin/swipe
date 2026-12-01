---
id: REQ-20261201-held-map-web-budget
status: open
priority: high
branch: cursor/held-map-web-budget-2e3d
created: 2026-12-01T20:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → cabin → click Grandpa's Map (wall hotspot / Space). Prefer Web Playtest export or itch build for the crash path; F5 desktop is a secondary visual check.
---

# Grandpa's Map web open budget

Cloud could not run Godot or a browser. Living walkers on the held map are lane-capped, facing frames cached, and paused when the plate is hidden. Map art/layout unchanged. Nathan's Edge crash was reported only on the web export.

## What to verify

- Opening Grandpa's Map from the cabin does not freeze or crash the tab (Web Playtest / itch).
- Living Deadlies still walk their lanes on unlocked biomes (same count as designed lanes: Verdant 1, Crystal/Ashen/Cinder 2, Abyss 3).
- Closing the map stops the walkers (no sustained hitch with the plate closed).
- Verdant / START HERE / stamp launch still work; no lever/unlock chrome change.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | held map | cabin → open Grandpa's Map (fresh or mid progress with ≥1 unlocked biome) | plate + living walker(s) visible; no freeze | 01-map-open.png |
| 02 | held map | same, wait ~2s | walkers still patrol lanes | 02-map-walk.png |

## Pass criteria

- Web: open map twice without tab crash.
- Shots at 1680×1040 (or note viewport).
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261201-held-map-web-budget/`
