---
id: REQ-20260101-victory-seal-art-v2
status: open
priority: normal
branch: playtest/latest
created: 2026-01-01T19:14:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → campaign Verdant Hollow → clear the dungeon (last monster dies)
---

# Victory seal art v2 (plates + reliefs)

Drop-in repaint of the six biome seal plates and all 98 relief icons. No motion, timing, wheel rect, or FX wiring changes. Stone dust/chip FX left out pending a design call.

## What to verify

- Verdant Hollow (and other biome) seal plates show the new carved-stone paint, same 297×297 canvas / 594 draw size.
- Relief icons on the flat band read with the new chisel bevel; silhouettes still match the cast.
- Wheel rect and 1.56s spin unchanged; shared `dust_puff_*` / `splinter_*` still used on exit (no victory_seal stone FX folder wired).
- Nearest sampling still (project default_texture_filter=0; existing .import lossless / no mipmaps).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | delve wheel | Verdant clear, mid seal hold (all 10 icons lit) | new verdant plate + bevelled reliefs on stone band; Sprout hub-sized | 01-seal-hold-verdant.png |
| 02 | delve wheel | Crystal Cavern clear, mid seal hold | new crystal plate reads correctly at game size | 02-seal-hold-crystal.png |

## Pass criteria

- Shots at 1680×1040.
- Plates match the v2 export look (not the pre-repaint flatter discs).
- No code/logic regressions in the exit path.

## Outbox path

`playtest/repot/outbox/REQ-20260101-victory-seal-art-v2/`
