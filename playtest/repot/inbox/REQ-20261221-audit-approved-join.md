---
id: REQ-20261221-audit-approved-join
status: open
priority: high
tip_sha: 4f9394c8
branch: playtest/latest
created: 2026-12-21T00:30:00-06:00
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New or Continue → cabin main (fireplace)
---

# Approved Spinheritance audit join (102 PRs)

Cloud join of the remaining approved audit PRs into `playtest/latest` (after #819's ten). Tip starts; local F5 + screenshots needed for the surfaces below.

## What to verify

- Game boots to the playtest hub and cabin without a script error.
- Settings still opens and shows the joined switches (play data, death ask, mute, text size, talk speed, screen shake, key settings, manual Spin, item words).
- Brag-o-Meter hides empty rows and can show Lantern / personal bests when filled.
- Defeat screen still has recap + optional fight log.
- Title still has Replay tutorial and Credits.
- Shared parchment pop-ups still open for rules / feedback.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | hub | F5 playtest hub | hub buttons readable; no script error overlay | 01-hub.png |
| 02 | cabin | Continue into cabin fireplace | cabin loads; Nib / fireplace present | 02-cabin.png |
| 03 | settings | Esc → Settings (or title Settings) | mute / comfort / keys rows present without overlap crash | 03-settings.png |
| 04 | brag | open Brag-o-Meter with a mid-progress save | empty rows hidden; delves always shown | 04-brag.png |
| 05 | title | title screen | Credits + Replay tutorial links visible when a save exists | 05-title.png |

## Pass criteria

- All five shots at 1680×1040 (or note if different).
- No SCRIPT ERROR / Parse Error on boot into hub or cabin.
- Each `expect` readable in the PNG.

## Outbox path

`playtest/repot/outbox/REQ-20261221-audit-approved-join/`
