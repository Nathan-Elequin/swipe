---
id: REQ-20261228-slice4-popin-toast
status: open
priority: high
pr: 1045
tip_sha: 8566a18bf
branch: cursor/shorter-guided-tutorial-700c
created: 2026-12-28T12:00:00-06:00
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest → Ctrl+Shift+F9 tutorial reel → stop 9 Pop-in; also Settings → Dev → Pop-in tutorial
---

# Slice 4 pop-in toast (stop 9)

Pop-in alternative must show a non-blocking one-line Nib toast, not the full dialogue panel with Next.

## What to verify

- Ctrl+Shift+F9 stop 9 (`Pop-in alternative (dev)`) lands on B01 with `popin=true`.
- Screen shows a compact one-line toast (spoken ambush line) — no Nib face bust, no Next button, no Space hint.
- Board stays clickable (dims do not block).
- Settings → Dev → Pop-in tutorial also opens on B01 as toast (same chrome), not the guided panel.
- Stops 1–8 still show the full guided Nib panel as before.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat tutorial | Ctrl+Shift+F9 → stop 9 Pop-in | Compact toast only; no Next; no large Nib face plate | 01-popin-toast-b01.png |
| 02 | combat tutorial | Ctrl+Shift+F9 → stop 1 Ambush (guided) | Full Nib dialogue panel with Next still present | 02-guided-panel-b01.png |
| 03 | combat tutorial | Settings Dev → Pop-in tutorial (fresh ambush) | Toast chrome from first beat; board clickable | 03-settings-popin-toast.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261228-slice4-popin-toast/`
