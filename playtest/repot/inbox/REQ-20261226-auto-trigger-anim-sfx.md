---
id: REQ-20261226-auto-trigger-anim-sfx
status: open
priority: normal
branch: cursor/auto-trigger-anim-sfx-ca5a
created: 2026-12-26T01:05:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → any fight with the listed cards in hand
---

# Auto-trigger item/monster feedback + silent SFX fixes

Cloud ship of PR Fix #2: auto-trigger hotbar pulse / slash / ticker / SFX for silent item triggers, plus Audit #7 silent SFX cues. Pure code/SFX — no art.

## What to verify

- Holding **Croc Duster**, Move past a living enemy: hotbar pulse + poison SFX (and slash when not Reduce Motion).
- Holding **Hex**: each Spin ticks face with pulse/ticker; fire still pops + mark.
- Holding **Spinning Top** / **Knucklers**: Spin / Discard growth pulses the card with SFX.
- Holding **Spiked Flail**: taking HP loss pulses the card.
- Holding **Spiked Shield**: after any item use, flip pulse is audible/visible.
- Holding **Victory Flask**: defeating a normal monster pulses the flask with SFX.
- Holding **Rubber Vest**, Flee into a living seat: bounce trigger feedback before the self-hit.
- Title: Start Over confirm / title select / ticker open play SFX (no silent misses).
- Grandpa's Will chime / badge pop use `board.light_chime_*` / `board.badge_pop` events.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Brand New, hand has Croc Duster, Move off a living enemy | Croc Duster hotbar pulse visible; poison applied on left-behind seat | 01-croc-duster-pulse.png |
| 02 | combat | hand has Hex, Spin a few times | Hex face countdown pulses / ticker stamp | 02-hex-tick.png |
| 03 | title | open title → Start Over confirm if available | confirm dialog open is not silent (note in RESULT if audio-only) | 03-title-confirm.png |

## Pass criteria

- Rows 01–02 show a visible hotbar pulse (or slash) on the named card.
- No headless selftest hang regressions (`AUTO_TRIGGER_ANIM_SFX_OK`, `TIP_SMOKE_OK`, `ABILITY_FAMILIES_OK`).
- RESULT.md marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261226-auto-trigger-anim-sfx/`
