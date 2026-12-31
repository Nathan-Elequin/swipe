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

- Larger newspaper (~1.5–2×) on the workbench top between Designed with Friends door and Brag; clear of door hit/frame and of Brag dials.
- Always-on Gazette plaque is smaller and sits BELOW the newspaper on the bench front edge — never over Brag, door, door plaque, or glow.
- Corner **What's new** tag (above Feedback) remains visible in the workshop exactly as on base — Gazette must not hide/replace it.
- Hover highlights the newspaper only — does not put the door into hover.
- Unread red ribbon on a corner of the paper itself (never over plaque text).
- Prev on oldest and Next on newest look clearly disabled (same faded style).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | workshop | unread | larger paper; plaque below paper; What's new tag above Feedback; ribbon on paper | 01-workshop-unread.png |
| 02 | workshop | hover newspaper | newspaper hover only; door not in hover; ribbon still on paper | 02-hover.png |
| 03 | workshop | open Gazette | newest issue; Next clearly disabled, Prev enabled | 03-panel-newest.png |
| 04 | workshop | press Prev | older issue; Prev and Next both enabled | 04-prev.png |
| 05 | workshop | Close / Esc | ribbon gone; What's new tag still visible; plaque still below paper | 05-workshop-read.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261231-workbench-gazette/`
