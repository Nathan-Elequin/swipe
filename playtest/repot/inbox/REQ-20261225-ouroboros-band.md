---
id: REQ-20261225-ouroboros-band
status: open
priority: high
branch: cursor/ouroboros-band-e886
created: 2026-12-26T00:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → fight with Ouroboros Band in hand
---

# Ouroboros Band visual verify

Cloud ship of Pool 5 Rare Chaos passive **Ouroboros Band** (`ouroboros_band`). Local Cherry must shoot hotbar Infinite mark, 9-item dark glow, and On-Spin slash portrait.

## What to verify

- Ouroboros Band art on the hotbar (Pixel PNG, Chaos frame tint like Echo Bell).
- On Spin: Band plays a clear item slash / pulse, then a playable item gains an Infinite mark (keyword tooltip "On Use, Gain a Copy").
- At 9 items in hand, Band pulses dark as a full-hand warning.
- At 10 items, leftmost Band auto-discards and its Infinite marks clear.
- Unplayable hatch on Band (cannot click-use).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Hand with Band + 2 playables; Spin onto a living enemy | Band slash/pulse fired; one other card shows Infinite mark | 01-spin-infinite.png |
| 02 | combat | Hand at exactly 9 including Band | Band dark-glow / pulse warning readable on hotbar | 02-nine-warn.png |
| 03 | combat | Push hand to 10 (loot or Infinite Keep copy) | Leftmost Band gone; Infinite marks from that Band cleared | 03-ten-pop.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-ouroboros-band/`
