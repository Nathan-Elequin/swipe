---
id: REQ-20261217-shrapnel-gun-transform
status: open
priority: normal
branch: cursor/shrapnel-gun-item-9bee
created: 2026-12-17T03:47:32Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Shrapnel Gun + a Shield in hand
---

# Shrapnel Gun convert transform

Cloud ship: new Rare Pool 5 item. Placeholder icon + staggered hotbar flip when Block items become Crossbow/Longbow. Pixel art hook at `_shrapnel_transform_fx`.

## What to verify

- Using Shrapnel Gun with a Shield in hand flips that card into a Crossbow or Longbow (number 4).
- Multiple Block cards flip one after another (staggered), then a Draw arrives.
- With no Block targets, the gun still Draws 1 and leaves.
- No player-facing "ATK" on the new card text.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | hand has Shield + Shrapnel Gun; use Gun | Shield seat shows bow art/name with 4; Gun gone or mid-toss | 01-convert-one.png |
| 02 | fight | three Block items + Gun; use Gun | three bows after stagger; Draw in hand | 02-convert-three.png |

## Pass criteria

- Shots at 1680×1040.
- Converted cards read as Crossbow or Longbow with the Block number.
- RESULT.md marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261217-shrapnel-gun-transform/`
