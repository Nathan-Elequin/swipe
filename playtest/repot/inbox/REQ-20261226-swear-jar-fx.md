---
id: REQ-20261226-swear-jar-fx
status: open
priority: normal
branch: cursor/swear-jar-rework-01e9
created: 2026-12-26T04:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Swear Jar (grief_jar) in hand
---

# Swear Jar rename + two-beat grow FX

Cloud ship: player-facing rename Grief Jar → Swear Jar (id stays `grief_jar`), same +2 Block per HP-loss mechanics (still grows while Frozen). On each grow: beat 1 angry jar jiggle + comic grawlix `#!@$` + swear bleep; beat 2 silver coin drops into the jar + metallic clink. PNG `assets/dungeon/items/grief_jar.png` left for Pixel/Mint to replace with mad/swearing face art — do not treat the old art as final.

## What to verify

- Inspect / hotbar show the name **Swear Jar** (not Grief Jar).
- Lose HP with the jar in hand: Block number +2 once per loss event; still grows while Frozen.
- Grow animation order: swear face / grawlix first, then silver coin drop + clink.
- Reduce Motion / headless: no softlock; SFX still fire.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Swear Jar in hand before HP loss | Name reads Swear Jar; Block face readable | 01-hand.png |
| 02 | combat | during/after HP-loss grow beat | Grawlix and/or coin-drop readable on the hotbar slot; Block count up | 02-grow.png |

## Pass criteria

- Row 01 shows the renamed card.
- Row 02 shows the two-beat grow (swear then coin) or clear evidence of the grow pulse + counter bump.
- No headless selftest hang regressions (`SWEAR_JAR_OK`, `TIP_SMOKE_OK`, `ABILITY_FAMILIES_OK`).
- RESULT.md marks each id pass/fail with one line of evidence.
