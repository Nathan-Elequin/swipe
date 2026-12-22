---
id: REQ-20261222-free-space-b29-clamp
status: open
priority: high
pr: pending
tip_sha: b82e86fed3f171f5379631ee1cb90821c5e58434
branch: cursor/free-space-viewport-clamp-8d55
created: 2026-12-22T03:25:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New → advance to tut_B29_read (Fangs pinned plate) and tut_B20_read / tut_B23_read
---

# FreeSpace — tall Fangs tip never clips off the top (post-#855)

Regression fix on Cause 4 FreeSpace: when Nib's talk box is upper-right and the Fangs read plate is tall (`tut_B29_read`), the tip must stay fully inside the 1680×1040 margin box and clear of Nib + the hand row. Prefer a left / above-hand seat when there is not enough room above Nib.

## What to verify

- `tut_B29_read`: entire Fangs tooltip visible (not clipped at the top). Tip clears Nib's dialogue box and the hand row.
- `tut_B20_read` / `tut_B23_read`: tip still fully visible; ~8–12 px air above the hand so the border clears card 1's key badge.
- Lesson banner (`bot_07` / `bot_09`) and choice pop-up (`bot_13` / `bot_12`) still clear of wheel / hand (no regression from #855).
- Highlights and pointing fingers unchanged. Nib talk box scripts untouched.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial B29.2 | Freeze on B29.2 Fangs read with Nib upper-right | Full Fangs tip on-screen; clears Nib + hand | 01-tut-B29-fangs-on-screen.png |
| 02 | tutorial B20.3 | Freeze on B20.3 Spiked Flail read | Tip above hand with badge clearance | 02-tut-B20-badge-clear.png |
| 03 | fight ready / keys lesson | Trigger `keys.lesson.read` with populated wheel | Banner still clear of Eel / wheel (no #855 regression) | 03-lesson-banner-still-clear.png |

## Pass criteria

- Shots at 1680×1040 (or note if viewport differs).
- PASS = tip `position.y >= 32` and `end.y <= 1040 - 32`; no intersection with Nib talk rect or hand row.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261222-free-space-b29-clamp/`
