---
id: REQ-20261231-workbench-gazette
status: open
priority: normal
branch: cursor/workbench-gazette-e9a6
created: 2026-12-31T01:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: cabin workshop via F5 playtest hub → Continue → walk to workshop (or Middle Progress with rooms unlocked)
---

# Workbench Gazette

Folded newspaper on the workshop workbench opens a parchment Gazette of all What's New issues (newest first), with unread ribbon and Prev/Next.

## What to verify

- Newspaper sits on the left of the workbench between Designed with Friends door and Brag-o-Meter; does not overlap Matchup table, Dummy, or Brag-o-Meter.
- Hover highlights like other workshop hotspots.
- Unread red ribbon when `gazette_last_read` is behind the newest issue id.
- Click opens Gazette parchment: masthead, issue/date, Nib intro, bullets; optional you-asked / Bartleby sections when present.
- Prev pages to an older issue; Esc/Close returns to workshop with input restored; ribbon gone after reading newest.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | workshop | unread (`gazette_last_read` empty) | newspaper + red ribbon; clear of Matchup table | 01-workshop-unread.png |
| 02 | workshop | hover newspaper | hover highlight/scale; ribbon still on | 02-hover.png |
| 03 | workshop | open Gazette | newest issue panel; masthead + intro + bullets fit | 03-panel-newest.png |
| 04 | workshop | press Prev | older issue; no clipping | 04-prev.png |
| 05 | workshop | Close / Esc | workshop again; ribbon gone | 05-workshop-read.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261231-workbench-gazette/`
