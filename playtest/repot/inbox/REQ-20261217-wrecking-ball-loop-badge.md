---
id: REQ-20261217-wrecking-ball-loop-badge
status: open
priority: normal
branch: cursor/wrecking-ball-loop-badge-5e86
base: playtest/latest
created: 2026-12-17T22:40:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → any fight with Wrecking Ball in the hotbar (idle plate, no hover required). Optional: face Shark and compare its wheel / intent loop-burst language.
---

# Wrecking Ball hotbar loop-burst badge

Cloud ship: Wrecking Ball's idle hotbar face no longer crams swing-count text into a single Attack pip. It uses Shark's looping Attack burst (`atk_burst_loop_s24_2x`) with the live Attack number (5). Combat rules, inspect copy, and hover equation are unchanged.

## What to verify

- Idle Wrecking Ball hotbar plate shows one orange Attack starburst with a cream loop arrow (same family as Shark's loop attack badge) and the number **5** on it.
- It does **not** show tiny `5×N` / `4×` text packed inside a single plain starburst.
- It does **not** fall back to the green `grow` chevrons next to a plain burst.
- Tooltip / inspect Ability / combat swings still behave as before (this is presentation only).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Wrecking Ball visible in hotbar (idle) | Loop-burst Attack pip with `5`; no `5×N` text pip | 01-wrecking-hotbar-loop.png |
| 02 | combat | Optional: Shark facing so intent / wheel loop mark is visible | Same loop language family as Wrecking Ball's hotbar pip | 02-shark-loop-reference.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-wrecking-ball-loop-badge/`
