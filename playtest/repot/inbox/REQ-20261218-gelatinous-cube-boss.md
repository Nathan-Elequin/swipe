---
id: REQ-20261218-gelatinous-cube-boss
status: open
priority: normal
branch: cursor/gelatinous-cube-boss-rework-7597
created: 2026-12-18T00:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → any dungeon with Gelatinous Cube (Pool 4 Boss)
---

# Gelatinous Cube Boss rework — hotbar dual stats + devour replace

Cloud ship: Cube Enter→Curse Token Item with live Attack/HP pips; devour arc replace; triumphant rest discard. Pixel FX/SFX pack (`cube_devour` / `cube_triumph`) may land on this PR after — shoot with engine tween fallbacks if pack not yet wired.

## What to verify

- Cube Enter grants a Curse "Gelatinous Cube" item in the hotbar (reuses monster sprite) and vacates/refills the seat.
- Curse card shows two live Attack & HP pips that pop on +1/+1 after other Item uses.
- Playing the Curse vs a facing enemy with strictly less HP: Cube leaps from hotbar, defeats, replaces the seat in place (turn continues). Unplayable when HP ≥ Cube HP.
- Rest zone entry: leftover Cube Curse discards with golden triumph flash (no copy, not Bag auto-play).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon | Cube Enter just resolved; Curse in hotbar | Hotbar shows Gelatinous Cube Curse with dual Attack/HP pips (5/5 or grown) | 01-cube-curse-hotbar.png |
| 02 | dungeon | Facing enemy HP < Cube HP; mid/after Curse play | Seat shows Gelatinous Cube boss (replaced in place); no empty hole from that play | 02-cube-devour-replace.png |
| 03 | rest | Floor cleared with Cube Curse still in hand, after rest entry | Cube Curse gone from hotbar; no second copy spawned | 03-cube-triumph-rest.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Dual pips readable on the Curse card in 01.
- Replace seat is the Cube monster in 02 (not an empty hole).
- 03 shows no Cube Curse left after rest.

## Outbox path

`playtest/repot/outbox/REQ-20261218-gelatinous-cube-boss/`
