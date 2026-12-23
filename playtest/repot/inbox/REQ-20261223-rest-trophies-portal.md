---
id: REQ-20261223-rest-trophies-portal
status: open
priority: high
branch: art/wave1-5-rest-area-trophies-portal
created: 2026-12-23T08:20:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → clear a Verdant delve into the rest room (portal awake with next-biome bosses)
---

# Rest Area Wave 1.5 — boss trophy mounts + rectangular portal fill

Wires staged boss trophy mounts above the deeper-delve portal and the opaque crystal portal fill loop inside `GATE_APERTURE`.

## What to verify

- Alive portal aperture (`Rect2(1244, 443, 256, 448)`) is filled edge-to-edge by `rest_portal_fill_crystal_f0..f5` looping ~7 fps, Nearest, no gaps; arch frame, Sprout walk-in, hover/click still work.
- Upcoming biome bosses show as wooden shield mounts on the stone wall above the portal (`boss_trophy_mount_<id>.png` when present; otherwise blank plate + wheel idle at 2× Nearest).
- Hover/focus a mount shows boss name + ability parchment tip.
- Dead portal still shows dead plate + mist (no crystal fill). Layout/selftests unchanged otherwise.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rest | Middle Progress → rest with portal awake + ≥1 next boss | Crystal fill covers full rectangular aperture; arch posts clip cleanly; mounts visible above portal | 01-alive-portal-fill-mounts.png |
| 02 | rest | Hover a boss mount | Parchment tip shows that boss name + ability; mount stays crisp Nearest | 02-mount-hover-tip.png |
| 03 | rest | Dead portal (no map piece / portal shut) | Dead plate + mist only; no crystal fill; no boss mounts | 03-dead-portal.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261223-rest-trophies-portal/`
