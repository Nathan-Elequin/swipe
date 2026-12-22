---
id: REQ-20261222-cause7-tutorial-key-badges
status: open
priority: high
branch: cursor/cause7-tutorial-key-badges-985f
created: 2026-12-22T04:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 → Brand New (or tutorial) → reach B10.2 Sai (hand highlighted, Nib says click Sai / press 1) → trigger KeyPlay labels; also open Nathan welcome modal and trigger labels
---

# Cause 7 follow-up — tutorial click-shields are not KeyPlay modals

PR #858 scoped badges to the topmost full-screen STOP overlay. Tutorial click-blocker / spotlight strips also use STOP and cover most of the board, so B10.2 Sai lost hand `1`–`5` badges. Fix: only real modals (welcome / settings / choice / will / …) count — they must own interactive controls and must not be marked `key_not_modal`.

## What to verify

- On B10.2 (Sai highlighted): hand cards show `1`–`5` key badges; pressing `1` uses Sai.
- Nathan welcome modal still numbers only Skip=`1` and Next=`2` (no floating badges in black space).
- Open combat with no tutorial / no modal still numbers Spin / Take / hand normally.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial combat B10.2 | Sai beat; trigger KeyPlay labels | Hand cards numbered 1–5; Sai highlighted | 01-b10-2-sai-keys.png |
| 02 | playtest hub | Nathan welcome open; trigger labels | Only Skip=1 Next=2 on the talk box | 02-welcome-keys-clean.png |

## Pass criteria

- Shots at 1680×1040 (or note if viewport differs).
- PASS = tutorial beat keeps hand badges; welcome modal still scoped.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261222-cause7-tutorial-key-badges/`
