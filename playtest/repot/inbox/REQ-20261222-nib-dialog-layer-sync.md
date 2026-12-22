---
id: REQ-20261222-nib-dialog-layer-sync
status: open
priority: high
pr: 854
tip_sha: 88a64c3d9
branch: cursor/nib-dialog-layer-sync-86c1
created: 2026-12-22T03:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → (1) any non-dialogue screen then trigger New! lesson; (2) tutorial B42 Shield teach with Harpy on the wheel
---

# Nib dialog CanvasLayer visibility + draw order follow-up

Fixes three failures found verifying PR #853: empty idle Nib bar (CanvasLayer visibility), truncated `nib.lesson.new_mark` in bot_06, and B42 Harpy/Impatient over Nib text.

## What to verify

- Idle / no-dialogue screens: **no** empty Nib bar across the bottom (hand and cards fully visible).
- Run-coaching `nib.lesson.new_mark` (bot_06 style): full "See that 'New!' mark?…" sentence inside the side box (not "See that'").
- Tutorial B42: Nib plate above Harpy / Impatient labels and above "Hold to explain" key captions.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title / map / ready (no Nib talk) | Any screen with CabinDialog mounted but idle | No empty dialogue strip at bottom; hand/cards unobstructed | 01-idle-no-empty-bar.png |
| 02 | dungeon ready | Trigger `nib.lesson.new_mark` with a New! hotbar star; wait for typewriter to finish | Full lesson sentence; bust inside well | 02-run-lesson-full-text.png |
| 03 | tutorial B42 | Freeze on B42.1 with Shield highlighted and Harpy on wheel | No Harpy/Impatient (or Hold to explain) painted over Nib's line | 03-tut-B42-above-labels.png |

## Pass criteria

- Shots at 1680×1040 (or note if viewport differs).
- PASS = (a) idle screens have no empty Nib bar, (b) full new_mark line visible, (c) B42 Nib text unobstructed.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261222-nib-dialog-layer-sync/`
