---
id: REQ-20261201-lever-tutorial-softlock
status: open
priority: high
tip_sha: 76c7a368
branch: cursor/lever-tutorial-softlock-4341
created: 2026-12-01T22:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Continue (or Brand New + cheat 111) → cabin hall trophy board → pull READY lever
---

# Lever return no longer soft-locks on tutorial/goal screens

After a biome lever cutscene, the player must land in the trophy hall with cabin input, not on the shared unlock plate or the commitment goal picker.

## What to verify

- Pulling a READY Verdant/Crystal/Ashen lever plays the cutscene, then returns to the trophy hall.
- Onward on the unlock plate works (click or Space/Esc once armed).
- After Onward, Nib reveal lines continue in the hall (not under the dark unlock plate).
- No empty wheel, no "How far do you want to go?" goal picker, no stuck tutorial unlock plate.
- Cheat 411 / 412 / 413 end the same way (hall + input).
- Save states: after 000 then 111; after 111; tutorial_done false vs true — all land in hall.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | hall | Middle/Continue save with Verdant cabinet 5/5; pull Verdant lever; finish splash + map + Onward | Trophy hall visible; lever spent; cabin clickable; no unlock plate; no goal picker | 01-hall-after-lever.png |
| 02 | hall | Same path; mid-reveal Nib should not block Onward — shoot with Onward armed | Onward readable/clickable; no full-screen soft-lock | 02-onward-armed.png |
| 03 | hall | Cheat 411 from cabin | Lands hall after cutscene; input live | 03-cheat-411-hall.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261201-lever-tutorial-softlock/`
