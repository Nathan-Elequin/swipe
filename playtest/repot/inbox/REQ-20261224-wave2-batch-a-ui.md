---
id: REQ-20261224-wave2-batch-a-ui
status: open
priority: high
branch: cursor/wave2-batch-a-ui-d521
created: 2026-12-24T08:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Continue → title → Settings; Escape pause in a run; die once; finish a short haul for postcard
---

# Wave 2 Batch A UI

Intro, title biome strip hover, goal picker copy, opening cutscene caption, tutorial draft fly + B41.2 moves line, settings equal-space + pause 5-button root, postcard redesign, death screen drama + Report bug / Leave feedback.

## What to verify

- Intro Nathan box text fills the box; Skip/Next are larger with hover.
- Title 5-biome strip is larger + translucent; biome titles sit inside columns; no small pips under logos; hover flashes/swirls and crossfades background (music keeps playing); leaving hover returns to cabin.
- Goal picker titles say "Defeat the shadow of…".
- Opening cutscene: bottom text never overlaps the frame border; Snatchwick name is bold/colored; "B. Snatchwick, Esq." sits above the signature line.
- Tutorial: drafted item flies into the hotbar; B41.2 reads three moves remaining.
- Pause: five top buttons (Resume, Give up, Quit, Settings, How to play); Settings matches title settings plus nickname / victory code / Developer Mode; Give up submenu title not clipped.
- Postcard: biome landscape + Dungeon Delve Score; Left Behind gray/slashed; bosses as trophies; Highlights capsules; no Grandpa's Will / footer clutter; Copy/Save + come-back-soon sign-off.
- Death: How it went uses "N HP" (no left/now); Report bug + Leave feedback open Feedback; Sprout ~2×; biome hop track + killer silhouette / poison text + lost-item shatter.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title | hub → title | large translucent biome strip, titles in columns, no pips | 01-title-biomes.png |
| 02 | title | hover Crystal column | flash/swirl + Crystal background crossfade | 02-title-hover.png |
| 03 | cutscene | Brand New through opening | caption below frame; Snatchwick painted; signature above line | 03-cutscene.png |
| 04 | pause | Escape mid-run | five top buttons only | 04-pause-root.png |
| 05 | defeat | die once | 2× Sprout, Report bug / Leave feedback, biome track | 05-death.png |
| 06 | postcard | finish haul / home | visual postcard with Delve Score + sign-off | 06-postcard.png |

## Pass criteria

- All rows shot at 1680×1040 (or note viewport).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-wave2-batch-a-ui/`
