---
id: REQ-20261231-victory-seal-exit
status: open
priority: high
branch: playtest/latest
created: 2026-12-31T22:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → campaign Verdant Hollow → clear the dungeon (last monster dies)
---

# Victory seal wheel exit

End-of-dungeon Heavy wood collapse is replaced by Concept D: disc flips to that biome's victory seal, 10 upright stone-relief etchings of the seeded cast light up clockwise, then the seal grinds away while Sprout does proud → crouch → jump home.

## What to verify

- Wheel rect stays put before the exit starts (no shrink / move); spin duration still 1.56s.
- After the final death anim, the disc flips (scale.x) to the Verdant seal plate; Sprout stays ~137px and upright on top.
- Exactly the dungeon's seeded monsters appear as upright etchings on the flat stone band (12 o'clock first, then clockwise).
- Icons light one-by-one (~0.06s), brief gold glint, hold, then seal slams/grinds down with crunchy stone SFX (no bouncy pops).
- No player-facing text on the seal (no Tier / Swipe / boss-rush).
- Works for a single last kill and for 2–3+ killed in one resolution.
- After the seal grinds away: no empty wheel left (no dark disc, gold rim, + seats, hub circle, or hub HP hearts) — background only, like the old heavy-wood end state.
- All 10 etchings lit on the flat band (none missing under Sprout/rim).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | delve wheel | Verdant clear, mid seal hold (all 10 icons lit) | seal plate + upright etchings on stone band; Sprout hub-sized on emblem | 01-seal-hold.png |
| 02 | delve wheel | same clear, seal grinding away / Sprout proud | seal sliding down; Sprout proud pose still ~137px | 02-seal-grind-proud.png |
| 03 | delve wheel | just before exit starts (post last death) | wheel rect unchanged vs combat; no premature shrink | 03-pre-exit-lock.png |
| 04 | delve wheel | after seal fully gone, Sprout mid jump / particles | no empty disc/rim/+ seats/hub hearts — background only | 04-post-seal-blank.png |

## Pass criteria

- Shots at 1680×1040.
- Seal reads as the biome plate (not wood collapse wedges).
- Sprout never visibly shrinks during the flip (crouch squash on the overlay is OK).
- Post-seal frames show no leftover empty wheel.

## Outbox path

`playtest/repot/outbox/REQ-20261231-victory-seal-exit/`
