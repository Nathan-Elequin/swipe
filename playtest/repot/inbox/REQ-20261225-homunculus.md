---
id: REQ-20261225-homunculus
status: needs_fix
priority: high
branch: cursor/homunculus-ac13
created: 2026-12-25T23:55:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Homunculus in hand
---

# Homunculus item + diagonal-split fuse art

Pool 4 Rare Utility: Discard 1–3 items; each discard fuses into a random Attack/Block target (×2 Attack/Block for the rest of the dungeon) with jump/fuse VFX and a diagonal-split composite icon.

## What to verify

- Homunculus art reads as the little clay figure on a utility card (Pixel PNG, not stretched).
- Pick 1–3 other hotbar cards (Take confirms); Homunculus again cancels.
- Dynamic pick cap: cannot pick more donors than remaining unique Attack/Block targets.
- After each discard, donor arcs into the chosen target; target icon becomes diagonal-split (target top-left / donor bottom-right / `#100e0c` seam); card frame/palette unchanged.
- Doubled Attack/Block numbers on the fused card (Sai, Arrow Head, etc.); non-Attack/Block side effects stay 1×.
- Frozen donors/targets still legal.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight hotbar | Homunculus + Sai + Shield in hand, mid-fight | Homunculus utility face + art readable | 01-homunculus-idle.png |
| 02 | fight hotbar | After Homunculus discards Shield into Sai | Sai shows diagonal-split fused icon; Attack number doubled; red Attack frame unchanged | 02-homunculus-fused-sai.png |
| 03 | fight hotbar | Homunculus pick mode with 2 picks selected | Selected donors show waste-style crimson chrome; Take enabled | 03-homunculus-picks.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-homunculus/`
