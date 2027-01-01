---
id: REQ-20260101-adventure-scarier-speech
status: open
priority: high
branch: playtest/latest
created: 2027-01-01T09:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: Adventure dungeon 2+ (non-campaign) via F5 → Brand New / Middle Progress → clear dungeon 1 → enter dungeon 2
---

# Restore adventure.scarier after heavy-wood seating

Cloud ship: opening dungeon speech ("The dungeon gets more dangerous...") returns after the clockwise seat slam on upgraded Adventure dungeons. Heavy-wood hold (#1083) had skipped it during `_upgrade_two_openers` and never restored it.

## What to verify

- On Adventure dungeon 2+ (not campaign), after monsters finish seating, one upgraded seat speaks the locked Nov 5 line.
- Speech appears over the seated wheel (not before seats exist).
- No full-screen purple flash on the opening hold path.
- Stone-slam intro timing, 1.56s spin, and wheel position/size unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | delve | Adventure dungeon 2 just after seating finishes | speech bubble over seated wheel with "The dungeon gets more dangerous..." | 01-scarier-speech.png |

## Pass criteria

- Shot at 1680×1040.
- Speech text readable without guessing.
- `RESULT.md` marks 01 pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20260101-adventure-scarier-speech/`
