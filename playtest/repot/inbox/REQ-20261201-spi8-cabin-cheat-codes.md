---
id: REQ-20261201-spi8-cabin-cheat-codes
status: open
priority: normal
tip_sha: efee9fa8
branch: cursor/spi8-cabin-cheat-codes-a83c
created: 2026-12-01T18:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: cabin main (fireplace) via F5 playtest hub → Continue / Middle Progress
---

# SPI-8 cabin cheat combination box

Mountain Model on the cabin main room opens a small Grandfather's combination modal (3-digit codes). Hover label is `cabin.dev.code_box`.

## What to verify

- Hover Mountain Model shows "Grandfather's lockbox" (or current `cabin.dev.code_box` copy).
- Click opens modal with title "Grandfather's combination", numeric field, close.
- Wrong code shows "Nothing happens." and a small shake; Esc / click-away closes.
- Code 111 (after any state) toasts Verdant cleared and leaves Crystal lever ready in the hall.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | main | hover Mountain Model (table model near fireplace) | hover tag reads lockbox / combination prop | 01-hover.png |
| 02 | main | click model, modal open | parchment dialog with 3-digit field and title | 02-modal.png |
| 03 | main | enter wrong code 123 | status "Nothing happens." | 03-wrong.png |

## Pass criteria

- All rows shot at 1680×1040.
- Modal reuses existing dialog_box styling.
- No F5 claim from cloud — local Cursor fulfills.

## Outbox path

`playtest/repot/outbox/REQ-20261201-spi8-cabin-cheat-codes/`
