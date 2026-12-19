---
id: REQ-20261219-blight-flight
status: open
priority: normal
branch: playtest/latest
created: 2026-12-19T04:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → Crystal Cavern delve → fight with Blight Flight in hand (dev grant / Roster if needed)
---

# Blight Flight item (art + VFX + SFX)

New Pool 2 Rare Cheese item: Poison facing + Flee, Keep & shrink 5→1, real Discard at 0. Pixel art, 6-frame FX, and use SFX wired.

## What to verify

- Hotbar / inspect show live Poison number (5→4→…→1) like Pain Mail’s face number.
- Use during a fight: facing enemy gains Poison mark; Flee spins; item Keeps and shrinks by 1.
- Solo monster: Flee lands back on them and Poison ticks immediately.
- Sprite is the winged poison backpack (not a placeholder).
- Use plays the blight_flight FX burst and `item.use.blight_flight` SFX.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Facing a living enemy with Blight Flight in hand (value 5) | Card art readable; face shows 5 + Flee/Keep language; Cheese/defeat plate color | 01-blight-flight-hotbar.png |
| 02 | combat | After one Use (or mid-FX if catchable) | Poison badge on the marked seat (or post-tick HP drop if solo); hotbar now shows 4 if Kept | 02-blight-flight-after-use.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261219-blight-flight/`
