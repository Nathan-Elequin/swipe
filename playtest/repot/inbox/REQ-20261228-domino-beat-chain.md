---
id: REQ-20261228-domino-beat-chain
status: open
priority: high
branch: cursor/domino-beat-chain-362a
tip_sha: fc8d71a5b5af27dce6189556fac6e6f845aeedbd
pr: 1051
created: 2026-12-28T10:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → enter a fight; or Ctrl+F9 Will reel → Domino-beat stops
---

# Domino-beat On-Spin chain choreography

When an On-Spin chain fires (Hydra → Fairweather → Poison Frog), each step shows a brief source anticipation pulse, then a crisp source-to-target arc, with gently rising pitch. First dungeon occurrence is fully readable; repeats stay snappy but sequential. Reduce Motion skips pulses/arcs.

## What to verify

- First-time 3-step chain: distinct pulse → arc → effect per step; pitch climbs.
- Repeat 3-step chain: still sequential, snappier pauses/travel.
- Reduce Motion: no anticipation pulses / travel arcs; rules still resolve in order.
- Effects clear when the chain ends or Undo runs (no leftover beams).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Ctrl+F9 → Domino-beat first-time stop (or wheel Golem/Hydra/Ogre/Fairweather/Poison Frog/Bandit, Spin onto Poison Frog) | Mid-chain: source seat pulsed / arc visible between seats | 01-first-chain-arc.png |
| 02 | fight | Same stop after Space to the repeat Domino stop | Snappier chain still reads as three beats | 02-repeat-chain.png |
| 03 | fight | Domino Reduce Motion stop | No travel arcs / anticipation glow; caption notes Reduce Motion | 03-reduce-motion.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261228-domino-beat-chain/`
