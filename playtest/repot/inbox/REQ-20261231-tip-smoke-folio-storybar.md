---
id: REQ-20261231-tip-smoke-folio-storybar
status: open
priority: normal
branch: playtest/latest
created: 2026-12-31T23:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: cabin main via F5 playtest hub → Continue; open Grandpa's Will folio; open a story still with a multi-line caption
---

# Tip smoke visual: opaque Will folio rim + story caption bar trim

Cloud tip-smoke fix PR also lands two cabin visuals that need local F5 shots (no godot-mcp here).

## What to verify

- Will folio frame rim is opaque dark oak (not a translucent white sheet over the art).
- Story caption bar sits fully below the 320×180 story picture / frame rim (no overlap of the second line of multi-line opening lines).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | will hall | open Grandpa's Will folio from cabin | FolioFrame rim reads opaque wood; page art not washed out by a translucent white sheet | 01-will-folio-opaque.png |
| 02 | story | open a story still with a 2-line caption (e.g. "I hear you're a biter.") | Caption bar fully below the picture/frame; second line readable, not clipped into the frame | 02-story-caption-below.png |

## Pass criteria

- Shots at 1680×1040 from this branch tip after sync.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261231-tip-smoke-folio-storybar/`
