---
id: REQ-20261225-magneton-magnanimous
status: open
priority: normal
branch: cursor/magneton-pool3-1dc2
created: 2026-12-25T08:05:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Magneton on the wheel (Ashen Crypt / Roster force if needed)
---

# Magneton Magnanimous art + Move pull

Pool 3 Ashen Crypt Minion **Magneton** ships with Pixel's art pack (wheel idle/breathe, facing idle, slash cut-in, extra portrait) and Magnanimous: while he lives and is not Silenced, every directional Move must go towards him (union across multiple Magnetons; Silence / Defeat ends the pull).

## What to verify

- Wheel / facing idle loop reads as Magneton (not a reused sprite).
- With Magneton to the left, left Move works and right Move is disabled with Magnanimous tip.
- Facing Magneton alone: both Move arrows blocked; Spin / Attack / items still work (no softlock).
- Quiet Bell / Silence turns the pull off (both Move dirs work again).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face a neighbor; Magneton one seat left | Left Move live; right disabled / Magnanimous tip | 01-pull-left-only.png |
| 02 | fight | Face Magneton directly | Both Move arrows disabled; Take / items still usable | 02-facing-blocks-move.png |
| 03 | fight | Same fight, wheel idle on Magneton | Wheel sprite is Magneton; copper Minion border | 03-wheel-idle.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-magneton-magnanimous/`
