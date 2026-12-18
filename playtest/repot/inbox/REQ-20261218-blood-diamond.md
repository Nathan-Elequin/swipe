---
id: REQ-20261218-blood-diamond
status: open
priority: normal
tip_sha: 26eec211
branch: cursor/blood-diamond-9c94
created: 2026-12-18T21:55:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → fight with Blood Diamond on the wheel
---

# Blood Diamond Immune badge + slash cut-in

Pool 5 Minion Blood Diamond (`blood_diamond`) with Uncut Gems → Immune flip, wheel Immune badge, portrait slash, trigger FX/SFX.

## What to verify

- Wheel seat shows Blood Diamond unique art (idle loop).
- After real player HP loss (not a fully blocked 0-HP hit), slash cut-in + immune FX play and call name becomes **Immune**.
- `immune_badge.png` appears top-right on the wheel seat once Immune.
- Attack items deal 0; Defeat items (Boot) fizzle; Poison / Bag / Polymorph / Catapult still work.
- Quiet Bell / Wand of Nope silences both the trigger and active Immune.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Stage Blood Diamond facing, Uncut Gems still active | Unique diamond sprite on wheel; call **Uncut Gems**; no immune badge | 01-uncut-gems.png |
| 02 | combat | Lose 1 HP (Bleed or unblocked Take) while Blood Diamond is on the wheel | Call **Immune**; immune badge visible on seat; slash/FX fired | 02-immune-badge.png |

## Pass criteria

- Both shots at 1680×1040 (or note viewport).
- Badge readable on seat; ability title readable as Immune after flip.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261218-blood-diamond/`
