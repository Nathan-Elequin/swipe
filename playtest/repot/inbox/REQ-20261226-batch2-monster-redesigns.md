---
id: REQ-20261226-batch2-monster-redesigns
status: open
priority: high
tip_sha: 610a7ccb0
branch: feat/martyr-fairy-prism-barkeep-redesign
created: 2026-12-26T05:35:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress (or Continue) → fight with Martyr / Fairy / Prism / Barkeep on the wheel; spin onto each so the slash cut-in plays
---

# Batch 2 — Martyr, Fairy, Prism, Barkeep redesign + 6-frame slash

Nathan-approved full redesigns for `martyr`, `fairy`, `prism`, and `barkeep` (facing idle, wheel idle/breathe/base, extra portraits, and 6-frame slash strips). Slash frames `0`–`4` dwell 60 ms each; frame `5` holds 160 ms. Cloud agent cannot F5 — Cherry shoots these on this PR branch (or `playtest/latest` after merge).

## What to verify

- Each of the four monsters shows the new redesign on the wheel seat (idle + breathe) and as the extra/inspect portrait — not the old Kenney/early plate.
- Slash cut-in for each plays all 6 frames (`f0`→`f5`) at Nearest (no blur / no mip smearing).
- Frames `0`–`4` read as a smooth swing; frame `5` holds long enough to read the peak pose before the cut-in clears.
- Wheel position, size, and spin timing are unchanged (geometry lock — only a real window resize may move the wheel rect).
- No player-facing copy changes; never show the word "Tier".
- Other monsters' sprites are untouched.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress; seat Martyr; spin onto him; capture mid/late slash (~f3–f5) | New Martyr redesign; 6-frame slash readable; crisp Nearest | 01-martyr-slash.png |
| 02 | fight | Seat Fairy; spin onto her; capture mid/late slash (~f3–f5) | New Fairy redesign; smooth 6-frame slash; peak hold readable | 02-fairy-slash.png |
| 03 | fight | Seat Prism; spin onto it; capture mid/late slash (~f3–f5) | New Prism redesign; 6-frame slash; Nearest, no mip smear | 03-prism-slash.png |
| 04 | fight | Seat Barkeep; spin onto him; capture mid/late slash (~f3–f5) | New Barkeep redesign; 6-frame slash; peak hold readable | 04-barkeep-slash.png |
| 05 | fight | Same fight idle (before/after any of the four abilities) | Wheel rect identical vs idle fight frame; no size/spin change | 05-wheel-geometry-lock.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier".

## Outbox path

`playtest/repot/outbox/REQ-20261226-batch2-monster-redesigns/`
