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

- Newspaper sits on the workbench top to the right of Designed with Friends door (clear of door, frame glow, and door plaque) and left/tucked at Brag; does not overlap Matchup table or Dummy.
- Gazette plaque always on (Matchup-style), clear of the Designed with Friends plaque/sign.
- Hover highlights the newspaper only — does not put the door into hover.
- Unread red ribbon on a corner of the paper itself (never over plaque text) when `gazette_last_read` is behind the newest issue id.
- Click opens Gazette parchment: masthead, issue/date, Nib intro, bullets; optional you-asked / Bartleby sections when present.
- Prev on oldest and Next on newest look clearly disabled (same faded style).
- Prev pages to an older issue; Esc/Close returns to workshop with input restored; ribbon gone after reading newest.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | workshop | unread (`gazette_last_read` empty) | newspaper on bench top clear of door/glow; ribbon on paper corner; plaque clear of door plaque | 01-workshop-unread.png |
| 02 | workshop | hover newspaper | newspaper hover only; door not in hover; ribbon still on paper | 02-hover.png |
| 03 | workshop | open Gazette | newest issue; Next clearly disabled, Prev enabled | 03-panel-newest.png |
| 04 | workshop | press Prev | older issue; Prev and Next both enabled | 04-prev.png |
| 05 | workshop | Close / Esc | workshop again; ribbon gone; still clear of door | 05-workshop-read.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261231-workbench-gazette/`
