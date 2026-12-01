---
id: REQ-20261201-slice8-tithe-lantern
status: open
priority: normal
tip_sha: a73d520d
branch: cursor/tithe-lantern-item-a83c
created: 2026-12-01T09:15:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Developer / forced-grant Tithe Lantern into hand (Slice 9 grant not shipped) → fight with 4+ living monsters
---

# Slice 8 — Grandfather's Tithe Lantern (data + effect)

New grant-only item. Click, then click up to 3 monsters (Scythe-style marks). Each is Defeated; item discards. Never appears in draft/mill/shop/loot. Placeholder icon until Pixel replaces from `design/handoff/CURSOR-AGENT/refs/tithe_lantern_ref.jpg`.

## What to verify

- Item name/ability match catalog: Grandfather's Tithe Lantern / “Three lights go out when you swing it. The paper tag is a receipt.”
- Hotbar icon is a brass lantern silhouette with pale green-gold flame (placeholder OK).
- Use → mark up to 3 → those seats Defeat; item gone from hand.
- With only 2 living monsters, both Defeat after picks; item still discarded.
- Tithe Lantern never shows in mill/draft/shop/loot.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Hand holds Tithe Lantern; 4 living monsters | Hotbar shows lantern placeholder + name/ability on inspect | 01-tithe-hotbar.png |
| 02 | combat | Use lantern; pick 3 | Three seats Defeated; lantern discarded | 02-tithe-three-defeats.png |

## Pass criteria

- Rows shot at 1680×1040 (or note viewport).
- `RESULT.md` pass/fail per id.

## Outbox path

`playtest/repot/outbox/REQ-20261201-slice8-tithe-lantern/`
