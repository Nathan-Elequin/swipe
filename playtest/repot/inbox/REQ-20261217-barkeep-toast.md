---
id: REQ-20261217-barkeep-toast
status: open
priority: normal
branch: cursor/barkeep-toast-ebff
created: 2026-12-17T03:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Dev Test (or Middle Progress) → seat Barkeep between two living monsters → Spin onto Barkeep
---

# Barkeep toast prompt

Cloud ship of the Barkeep Minion (Pool 5) with Pixel draft art wired (facing/wheel/slash/toast, drink icons, splash VFX, clink/pour/bubble SFX). Verify the Merchant-style drink pick UI and that Silence skips it.

## What to verify

- Spinning onto Barkeep opens speech/cue plus two clickable drink tiles on the hotbar (Heal 3 tankard+mint plus, Poison 3 tankard+bubbles).
- Toast mug-raise plays on the facing seat; Neighbors get heal/poison splash after the pick.
- No Decline / Done escape — must pick one.
- Heal path: player capped at 6; living Neighbors can overheal.
- Poison path: player Poison waits for next Spin; Neighbors keep stacks.
- Quiet Bell / silenced Barkeep: no prompt.
- Wheel/facing show the green dragonborn innkeeper (not the old magenta placeholder).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Barkeep facing after Spin, toast open | green Barkeep + two drink icons + speech/cue | 01-toast-prompt.png |
| 02 | fight | same fight, after Heal pick | splash on Neighbors; player HP healed | 02-after-heal.png |

## Pass criteria

- Shots at 1680×1040.
- Prompt readable without guessing.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261217-barkeep-toast/`
