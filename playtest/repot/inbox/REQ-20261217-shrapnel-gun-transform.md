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

# Shrapnel Gun convert transform (final art wired)

Cloud ship: Rare Pool 5 item with Pixel final icon + fire/transform VFX + SFX.
Fire beat on the gun card (6 frames @ 60 ms); then staggered transform VFX on each Block card (120 ms between starts, identity swap at f3, shortened flip).

## What to verify

- Shrapnel Gun hotbar art is the Gatling hopper gun (not the placeholder).
- Using it with a Shield in hand plays fire VFX on the gun, then transform VFX on the Shield; card becomes Crossbow or Longbow with number 4.
- Multiple Block cards: transforms start 120 ms apart (overlap), then a Draw arrives.
- With no Block targets, the gun still Draws 1 and leaves.
- No player-facing "ATK" on the new card text.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | hand has Shield + Shrapnel Gun; use Gun | fire VFX then Shield becomes bow with 4; Gun gone or mid-toss | 01-convert-one.png |
| 02 | fight | three Block items + Gun; use Gun | staggered transforms; three bows; Draw in hand | 02-convert-three.png |

## Pass criteria

- Shots at 1680×1040.
- Converted cards read as Crossbow or Longbow with the Block number.
- RESULT.md marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261217-shrapnel-gun-transform/`
