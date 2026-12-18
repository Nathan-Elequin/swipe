---
id: REQ-20261218-aaa-fx-removed
status: open
priority: high
branch: cursor/remove-aaa-fx-d906
created: 2026-12-18T18:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → any Verdant Hollow fight (dungeon combat screen)
---

# Remove AAA 2D dungeon FX pack (undo PR #651 + #653)

Cloud ship: completely removed the Reddit-inspired AAA dungeon FX layer — fog, dust, shafts, candle pools, rim light, bloom proxies, vignette, crypt grade, wheel backing shadow, shaders, textures, hooks, selftests, and undo docs. Dungeon fight should match the exact pre-PR-#651 look.

## What to verify

- No fog / dust motes / light shafts / candle pools / vignette wash / color grade / wheel black-box shadow / rim glow on seats or combat portrait.
- Scene tree has no `AaaFxLayer` (or any AaaFx*) under the dungeon fight root.
- Wheel position/size and spin timing unchanged; UI still pixel-crisp.
- `rg -i aaa_fx` on scripts/scenes/shaders/assets/project.godot returns nothing.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon fight | Mid Progress, Verdant fight with 4–8 seats filled, camera settled | Pre-AAA look: no fog sheets, dust, shafts, candle pools, vignette darkening, or hard wheel shadow box; seats/hub without rim bake | 01-fight-no-aaa-fx.png |
| 02 | dungeon fight | Same fight; inspect remote scene tree / debugger if available | No `AaaFxLayer` node; combat portrait uses normal tier outline only | 02-no-aaa-layer.png |

## Pass criteria

- Shot 01 matches the pre-#651 dungeon (no AAA overlays).
- Shot 02 confirms no AaaFx layer (or notes debugger unavailable and tree walk from local Cursor).
- No SCRIPT ERROR / Parse Error on F5 into the fight.

## Outbox path

`playtest/repot/outbox/REQ-20261218-aaa-fx-removed/`
