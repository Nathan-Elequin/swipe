---
id: REQ-20261231-bounty-hunter-action-idle
status: open
priority: high
branch: playtest/latest
created: 2026-12-31T21:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / campaign delve → stage Bounty Hunter face
---

# Bounty Hunter action strips — single sprite

Handoff and exit action strips no longer draw on top of her idle combat-stage body (or wheel seat twin). Idle hides for the strip; handoff restores; exit stays hidden into slay.

## What to verify

- Facing Bounty Hunter handoff: only one copy of her while she hands the bounty (no static idle under the action strip).
- Facing her with a Completed Bounty Use: only one copy while she turns and walks away / exits.
- After handoff completes (before walk), her idle body is visible again.
- No flash of a double sprite at the start or end of either strip.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Stage Bounty Hunter face; trigger handoff mid-strip | Exactly one hunter sprite at body center; no ghost idle under the strip | 01-handoff-mid.png |
| 02 | combat | Same seat; after handoff strip ends, before walk | Idle body visible again, single copy | 02-handoff-restore.png |
| 03 | combat | Completed Bounty Use while facing her; mid exit strip | Exactly one hunter sprite; idle hidden | 03-exit-mid.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261231-bounty-hunter-action-idle/`
