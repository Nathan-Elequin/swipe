---
id: REQ-20261212-repeat-anim-accel
status: open
priority: normal
branch: cursor/repeat-anim-accel-aa46
created: 2026-12-12T01:52:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → face a multi-hit monster or use Fan Knives
---

# Repeat-sequence animation acceleration

Each successive repeat of the same swing / slash / multi-hit in one resolution sequence runs 50% faster (1.0 → 0.5 → 0.25 → floor 0.125), including slash portraits and inter-hit beats. Single-shot animations stay full speed.

## What to verify

- Hornet Swarm / Shambling Mound / Threshing Shark Take: later swings visibly faster than the first; still readable.
- Damsel neighbors: second neighbor / extra multi-hits accelerate.
- Fan Knives: knife 2 and 3 fly + resolve faster than knife 1.
- Sandbag lethal Flee streak: repeats accelerate (shared helper).
- Reduce Motion still skips / shortens FX without breaking resolve.
- Wheel spin still feels like the normal 1.56s cubic in-out (≥1 lap); wheel does not move/resize during combat.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Face Hornet Swarm, press Take, capture mid second swing | Second slash/lunge reads faster than first; hub/wheel layout unchanged | 01-hornet-accel.png |
| 02 | combat | Fan Knives pick 3 targets; mid third knife | Later knives faster; no wheel layout change | 02-fan-knives-accel.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261212-repeat-anim-accel/`
