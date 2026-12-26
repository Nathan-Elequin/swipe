---
id: REQ-20261226-enemy-item-anims-pass3
status: open
priority: high
branch: playtest/latest
created: 2026-12-26T04:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → delve into a fight with a full hotbar (or editor grant items)
---

# Pass 3 — enemy-targeting item animations + SFX (20 items)

Procedural VFX/tweens for the remaining enemy-targeting items (melee / arrow+glass / finishers / buff-trick-arcane), each with a dedicated audible hit/effect cue. Wheel spin timing untouched.

## What to verify

- Sai: two quick stabs; heavier when Attack reads 4; crisp double-stab SFX.
- Iron Chain: whip across facing enemy; metallic latch when exact Defeat keeps the Chain.
- Bloody Wraps: red punch that looks heavier the more HP you are missing; wet punch SFX.
- Spiked Shield (Attack face): spiked bash + metallic bash SFX.
- Crowbar: pry strike (bigger than the old tiny ring) + gold spark on Defeat; pry/clang SFX.
- Fangs: hit, then big bite with red drops flying to hearts; bite + drain SFX.
- Arrow Head: heavy arrow flight + small red self-cost drip; thud SFX.
- Shrapnel Crossbow / Longbow: arrow flight with metal-scrap trail + twang/scrap SFX.
- Glass Cannon / Big / Medium / Small Shard: glass shard flight + shatter (pitch/size scales down).
- Grandpa's Lantern: warm glow sweep over picked seats, snuff each; flame-sweep / snuff SFX.
- Padlock: lock drops onto dungeon deck and snaps shut; drop + snap SFX.
- Warhorn: blast wave + floating `+3 Attack`; brass horn SFX.
- Rubber Vest: rubbery bounce ring on self-hit (after Flee Spin); bounce SFX still fires.
- Blood Pact: crimson tether you ↔ enemy; dark drain SFX.
- Ale Flagon: mug tip + splash heal on both; splash/chime SFX.
- Grimoire: dark-gold tome snap + arcane echo blast; page-snap + echo SFX.
- Wheel never moves/resizes; 1.56s cubic in-out spin unchanged.
- No new player-facing copy; no "Tier" in UI.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Use Sai on facing enemy | two stab beats + hit flash; audible double-stab | 01-sai-stabs.png |
| 02 | combat | Use Arrow Head / Glass Cannon | projectile flight into enemy; shatter or thud audible | 02-arrow-glass.png |
| 03 | combat | Use Warhorn on a picked monster | blast ring + `+3 Attack` floater | 03-warhorn.png |
| 04 | combat | Use Padlock with cards left in dungeon deck | padlock drop/snap over deck shoe | 04-padlock.png |
| 05 | combat | Use Grandpa's Lantern on 2–3 picks | warm sweep then snuff per seat | 05-lantern.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261226-enemy-item-anims-pass3/`
