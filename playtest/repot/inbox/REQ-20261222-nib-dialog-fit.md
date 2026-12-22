---
id: REQ-20261222-nib-dialog-fit
status: open
priority: high
pr: 853
tip_sha: 3c2ad1805
branch: cursor/nib-dialog-box-fit-d23c
created: 2026-12-22T03:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Brand New → (1) first New! hotbar lesson outside tutorial; (2) tutorial beat B42 Shield teach with Harpy on the wheel
---

# Nib dialogue box fit, portrait framing, draw order

Cause 3 from the game-wide UI clutter audit. Shared Nib talk path (`cabin_dialog` + tutorial talk plate) keeps portrait and full text inside an opaque box above wheel/monster labels.

## What to verify

- Run-coaching `nib.lesson.new_mark` (bot_06 style): Nib bust fully inside the side box; full "See that 'New!' mark?…" line readable (not truncated to "See that").
- Tutorial B42 Shield teach: Nib plate is opaque; Harpy / Impatient wheel labels do not draw on top of his text.
- Cabin Nib talk still shows the wood 9-slice with bust well + body text (no regression).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | dungeon ready | Trigger `nib.lesson.new_mark` with a New! hotbar star (side-dock box) | Bust inside well; full lesson text inside plate; plate above wheel | 01-run-lesson-new-mark.png |
| 02 | tutorial B42 | Freeze on B42.1 with Shield highlighted and Harpy on wheel | Opaque Nib plate; no Harpy/Impatient text over Nib's line | 02-tut-B42-shield.png |
| 03 | cabin | Any Trophy Hall / main Nib talk line | Bust framed in well; wood plate opaque; body text fits | 03-cabin-nib-talk.png |

## Pass criteria

- Shots at 1680×1040 (or note if viewport differs).
- PASS = (a) portrait not cut by box edge, (b) full lesson / B42 line visible inside plate, (c) no wheel name/call labels over Nib text.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261222-nib-dialog-fit/`
