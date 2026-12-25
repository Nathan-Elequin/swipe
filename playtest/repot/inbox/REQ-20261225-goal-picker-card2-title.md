---
id: REQ-20261225-goal-picker-card2-title
status: open
priority: normal
pr: 944
tip_sha: 6ba48032b
branch: cursor/goal-picker-card2-title-2e84
created: 2026-12-25T03:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New → goal picker
---

# Goal Picker Card 2 title matches Crystal Cavern goal

Card 2 title is now **Reach Crystal Cavern** (was "Defeat the shadow of Crystal Cavern"). Goal line unchanged.

## What to verify

- Middle card title reads **Reach Crystal Cavern**.
- Goal line still reads **Reach Crystal Cavern and finish a run there.** (plus time).
- Card 1 title still **Finish your first run**; Card 3 still **Defeat the shadow of the Abyss**.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | title picker | Brand New → goal picker (choose) | Card 2 title is Reach Crystal Cavern; goal line still Reach…finish a run there | 01-card2-title.png |

## Pass criteria

- Shot at 1680×1040.
- Card 2 title text is fully readable and matches Reach Crystal Cavern (no Defeat phrasing).

## Outbox path

`playtest/repot/outbox/REQ-20261225-goal-picker-card2-title/`
