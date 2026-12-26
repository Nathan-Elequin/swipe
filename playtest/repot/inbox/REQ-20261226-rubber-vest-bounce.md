---
id: REQ-20261226-rubber-vest-bounce
status: open
priority: normal
branch: cursor/rubber-vest-bounce-sfx-62ea
created: 2026-12-26T03:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Rubber Vest in hand
---

# Rubber Vest bounce SFX + animation

Cloud ship: after Flee Spin lands and right before the faced enemy attacks itself, play a rubbery bounce SFX plus hub squash-and-spring + enemy rebound + Rubber Vest "Bounce" slash. No rule / number / art PNG changes.

## What to verify

- Holding **Rubber Vest**, use it on a living enemy: Flee Spin runs, then immediately hear a clear rubbery boing and see hub Sprout compress/spring plus the faced foe rebound before the self-hit.
- Self-hit / Defeat / Undo still behave as before (no softlock).
- Reduce Motion: flash/SFX still fire; motion softens.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Brand New or Middle Progress, Rubber Vest in hand, face a living Enemy | Rubber Vest readable in hand before use | 01-hand.png |
| 02 | combat | after Flee Spin lands, during bounce beat / self-hit | Bounce slash or hub squash readable; enemy HP dropped or Defeated | 02-bounce.png |

## Pass criteria

- Row 02 shows the bounce beat (slash portrait and/or hub squash) before or with the self-hit.
- No headless selftest hang regressions (`TIP_SMOKE_OK`, `ABILITY_FAMILIES_OK`, `RUBBER_VEST_OK` / `AUTO_TRIGGER_ANIM_SFX_OK` when run).
- RESULT.md marks each id pass/fail with one line of evidence.
