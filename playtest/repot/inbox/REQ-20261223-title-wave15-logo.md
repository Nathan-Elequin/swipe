---
id: REQ-20261223-title-wave15-logo
status: open
priority: high
branch: art/wave1-5-title-screen
created: 2026-12-23T08:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → title / Brand New (or Continue to hub then quit to title)
---

# Wave 1.5 title backdrop + wheel logo

Wire night Kettle Hill title backdrop and Spinheritance wheel-in-p logo on the living title screen. Scrim reduced so the night scene stays readable.

## What to verify

- Title backdrop is `bg_title_kettle_hill.png` (night hill scene), not the old MJ Dec 8 plate.
- Dark scrim is light (~8%) — scene is not muddied.
- Title word is the wheel-in-p logo texture (720×152), centered near the top, sitting above the biome board (board still at y=196).
- Biome board and menu buttons are unmoved.
- No player-facing copy changes.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title | Open title / playtest hub Brand New path to living title | Kettle Hill night backdrop visible; light scrim; wheel logo centered above biome board; board + menu layout unchanged | 01-title-kettle-logo.png |

## Pass criteria

- Shot at 1680×1040.
- Backdrop, logo, and board positions readable without guessing.
- `RESULT.md` marks 01 pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261223-title-wave15-logo/`
