---
id: REQ-20261222-cause7-key-badge-modal
status: open
priority: high
branch: cursor/cause7-key-badge-modal-a7f5
created: 2026-12-22T03:50:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New (or reset so Nathan welcome / playtest_intro opens) → press a stray letter key so KeyPlay badges show
---

# Cause 7 — key badges stay on the welcome modal

KeyPlay no longer numbers controls behind an open modal or inside the title SubViewport preview. On Nathan's welcome box, only Skip and Next get `1` / `2`; no floating `1` / `2` / `5` in the black space beside the box.

## What to verify

- With the Nathan welcome modal open, press a letter that does nothing: badges appear as `1` Skip and `2` Next only.
- No number badges float in empty black space to the right (or elsewhere) of the talk box.
- Hub buttons behind the dimmer are not numbered while the modal is up.
- After Skip / Continue through the intro, cabin / hub / combat buttons still get normal key badges when no modal is open.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | playtest hub | Nathan welcome modal open; trigger KeyPlay labels | Only Skip=`1` and Next=`2` on the talk box; zero badges in empty black space | 01-welcome-keys-clean.png |
| 02 | cabin or combat | No modal; trigger KeyPlay labels | Real interactive buttons still numbered cleanly | 02-open-play-keys.png |

## Pass criteria

- Shots at 1680×1040 (or note if viewport differs).
- PASS = modal shot has exactly the two talk buttons numbered and no off-box badges.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261222-cause7-key-badge-modal/`
