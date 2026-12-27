---
id: REQ-20261227-thaw-speed
status: open
priority: normal
branch: claude/thaw-speed
created: 2026-12-27T22:05:00Z
created_by: pixel
viewport: 1680x1040
entry: F5 playtest hub, fresh save, real player path into a dungeon
---

# Faster start-of-turn item thawing

At the start of a turn, multiple frozen items thaw together using the existing thaw animation. One existing thaw sound plays for the batch.

## How to play it

- godot-mcp real player input only. No dev hooks, no cheat codes, no direct state edits, and never OS-level mouse or keyboard.
- Fresh save, window at 1680x1040.
- Log build SHA, loaded texture paths, and music state.

## What to verify

- Get items frozen through normal play, then Spin to the next turn. Frozen items thaw together.
- Previously frozen items are usable afterward. Basilisk-frozen items remain frozen while the Basilisk remains.
- Frozen card design, thaw visuals, and sound assets are unchanged. Thaw sound is not unpleasantly loud.
- Wheel does not move or resize. Spin remains the full 1.56s cubic in-out spin with at least one visible full lap.
- No player-facing copy changes.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Multiple items frozen through normal play | Existing frozen card design | 01-frozen-before-spin.png |
| 02 | fight | Next Spin, during thawing | Items thawing together | 02-thawing-together.png |
| 03 | fight | After thawing | Items usable, wheel unchanged | 03-after-thaw.png |

## Pass criteria

- Shots at 1680x1040.
- RESULT.md marks each id pass/fail.
- Real playthrough only.

## Outbox path

playtest/repot/outbox/REQ-20261227-thaw-speed/
