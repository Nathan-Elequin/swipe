---
id: REQ-20261225-buckler-hotbar-face
status: open
priority: normal
tip_sha: efe4f04dd
branch: playtest/latest
created: 2026-12-25T03:25:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → combat with Buckler (`double_buckler`) in the hotbar
---

# Buckler hotbar face — take_hit then shield

Locked Dec 24 Option C without a right-facing arrow: Buckler's hotbar glyphs are `take_hit` then `shield` (number or —). No `read_atk_either`, no arrow between them.

## What to verify

- Buckler hotbar plate shows the take-hit pip, then the shield pip with the Block number (or — when unset).
- No "Attack of either neighbor" / either-arrow glyph on Buckler.
- No arrow between the two pips.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Buckler in hotbar, idle (no last attacker / —) | face reads take-hit then shield —, no either-arrow | 01-buckler-idle.png |
| 02 | combat | Buckler after an enemy Attack sets its Block number | face reads take-hit then shield N, still no either-arrow | 02-buckler-valued.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-buckler-hotbar-face/`
