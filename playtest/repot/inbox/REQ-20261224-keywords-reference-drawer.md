---
id: REQ-20261224-keywords-reference-drawer
status: open
priority: high
branch: cursor/keywords-reference-drawer-f706
created: 2026-12-25T00:10:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → start a fight (or Continue into a fight) → press "?" beside Log
---

# Help / Keywords — Option C Compact Quick-Reference Drawer

Nathan's locked Batch 4 Visual Picker redesign. Restyles Help / Keywords as a compact right-side parchment/oak pop-out drawer with Option B keyword chips and distinct Core / Items / Monsters capsule accents. Definitions and player-facing copy are unchanged. Cloud agent cannot F5 — local Cursor shoots these on this PR branch.

## What to verify

- "?" opens a **right-side drawer** (not a centered full modal). Soft dim; combat wheel and hotbar stay visible and unmoved.
- Drawer chrome is warm parchment in oak/brass frame; header uses Crimson Pro Bold; body/labels/filters use Nunito.
- **The basics** tab still lists the short numbered rules with inline keyword chips/icons.
- **Keywords** tab shows Core / Items / Monsters groups in distinct capsule borders/accents (gold-brown / teal / purple).
- Each keyword row uses the **real in-game keyword icon + Option B tinted chip colour** (not placeholders).
- Category filters (Core / Items / Monsters / A→Z) still narrow the list; clicking the active filter returns to all cats.
- Token words (Marble, Curse, Toll, …) still glow and preview the real card on hover (preview sits left of the drawer).
- "?" toggles the drawer closed; Esc / Close / click outside also close. Pause menu **How to play** still opens it.
- No player-facing word "Tier". Wheel position/size unchanged when opening/closing.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress fight; press "?" | Right drawer open on The basics; soft dim; wheel visible left of drawer | 01-drawer-basics.png |
| 02 | fight | From 01, click Keywords | Core / Items / Monsters capsules with distinct border accents; chips with real kw_ icons | 02-drawer-keywords-cats.png |
| 03 | fight | Keywords → Core filter | Only Core capsule/rows; chip colours match in-game Attack/Block/Spin/etc. | 03-drawer-core-filter.png |
| 04 | fight | Keywords → A→Z | Pure A→Z list in one capsule; no category headers | 04-drawer-az.png |
| 05 | fight | Keywords; hover Marble (or Toll) | Token glow + card preview to the left of the drawer | 05-drawer-token-preview.png |
| 06 | fight | Close drawer; confirm wheel | Drawer gone; wheel/hotbar same place and size as before open | 06-drawer-closed-wheel.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier".

## Outbox path

`playtest/repot/outbox/REQ-20261224-keywords-reference-drawer/`
