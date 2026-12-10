---
id: REQ-20261210-pack-polish
status: open
priority: high
branch: cursor/pack-screen-polish-3d9e
created: 2026-12-10T22:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New (fresh save) → play until a clear leaves you with more than 3 items → rope exit room → open the Carry-3 pack bag (room bag hotspot or portal reminder → Open bag). Input only via godot-mcp injected events — never OS-level control, no dev hooks, no jump-to-screen, no console cheats.
---

# Pack screen polish — declutter + containment verify

Cloud polish of `scripts/cabin/carry3_ui.gd` after Nathan's Dec 10 playtest shot (`design/visual/pack_screen_nathan_dec10.png`). Hover stays in-cell (no scale spill), pool scrolls with larger 2-column cards, leave tags / empty checkboxes removed in favor of dim + keep rim/pip, bag slots larger, READY caption heavier, Delve inset from the frame.

Also updates `REQ-20261210-pack-screen` redesign checks — shoot both if that request is still open.

## What to verify

- Hovering a middle pool card does **not** cover neighbour titles or the plate rim (rim/lift stays inside the cell).
- Ability text on every visible pool card is fully readable (no clip at the card bottom or by the backpack frame).
- Bottom row of the visible pool sits inside the plate open area with margin (scroll for overflow).
- No tiny "leave" chips under cards; packed cards are dim + gold keep rim + small keep pip (top-left); NEW star (top-right) stays distinct.
- Unpicked cards have **no** empty top-right checkbox square.
- Bag slots read as consistent mini ItemCards (title legible); click removes.
- "n / 3 READY" under Delve is large, gold, outlined, and clear of the wood rim; Delve is inset from the frame edge.
- Header "Take up to 3." shows the digit (not a crowded moon icon); spacing clean.
- Feedback chrome still covered; plate still hides on close.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rope exit / pack | fresh save → clear with >3 items → open pack with 0 picked | title/hint/keeping above plate; pool 2-col readable cards; empty bag slots; no leave chips; no Feedback bleed | 01-pack-0-picked.png |
| 02 | rope exit / pack | click one pool card into the bag | bag slot shows mini card; pool card dim + keep rim/pip; keeping 1 of 3 | 02-pack-1-picked.png |
| 03 | rope exit / pack | pick until 3 / 3 READY | three bag cards; Delve enabled; READY caption thick/gold; layout inside plate | 03-pack-3-picked.png |
| 04 | rope exit / pack | hover a **middle** pool card | hover rim inside that cell only — neighbours fully readable; no scale spill over plate edge | 04-pack-hover-middle.png |
| 05 | rope exit / pack | click a bag card to unpack, then re-pack | click in/out of bag works; no stray checkbox; NEW star only on unclaimed | 05-pack-bag-toggle-star.png |

## Pass criteria

- All rows shot at 1680×1040 via real-player godot-mcp input only.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261210-pack-polish/`
