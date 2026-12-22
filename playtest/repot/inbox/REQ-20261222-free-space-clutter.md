---
id: REQ-20261222-free-space-clutter
status: open
priority: high
pr: pending
tip_sha: ebe7804e4
branch: cursor/ui-clutter-cause4-free-space-b875
created: 2026-12-22T03:10:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → (1) keyboard lesson banner on a full wheel; (2) Throwing Knife choice during a fight; (3) tutorial B20.3 / B29.2 read plate
---

# Cause 4 — lesson banners, choice pop-ups, read tips clear cards / hand / wheel

Shared FreeSpace placement so `keys.lesson.*` banners, item choice cream panels, and read/hover tips sit in free space and never cover a card being read, the hand row, or the active wheel disk.

## What to verify

- Lesson banner ("Read the monsters before you Move. Press Tab") sits above / beside the wheel — does not cover the top of Eel or any wheel face.
- Throwing Knife choice panel sits in a side gutter or other free seat — does not cover the lower wheel.
- Tutorial B20.3 Spiked Flail / B29.2 Fangs read tip sits fully above the hand row (not on hotbar cards).
- Highlights and pointing fingers unchanged (still PointerPlacement / Nib pointer). Nib talk box unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight ready / keys lesson | Trigger `keys.lesson.read` with a populated wheel (Eel on top) | Parchment banner clear of Eel top and wheel disk; gold rim still drawn | 01-lesson-banner-clear.png |
| 02 | fight choice | Open Throwing Knife throw/nick choice | Cream panel clear of lower wheel and hand row | 02-knife-choice-clear.png |
| 03 | tutorial B20.3 | Freeze on B20.3 Spiked Flail read | Inspect tip fully above hand; no overlap with hotbar cards | 03-tut-B20-read-clear.png |
| 04 | tutorial B29.2 | Freeze on B29.2 Fangs read | Inspect tip fully above hand; no overlap with hotbar cards | 04-tut-B29-read-clear.png |

## Pass criteria

- Shots at 1680×1040 (or note if viewport differs).
- PASS = banner / choice / tip rectangles do not intersect hand row or the named card / lower wheel.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261222-free-space-clutter/`
