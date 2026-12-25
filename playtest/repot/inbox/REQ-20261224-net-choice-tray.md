---
id: REQ-20261224-net-choice-tray
status: open
priority: high
branch: cursor/net-choice-tray-2f42
tip_sha: 651f5063b9b5eb97635ef90ae5c04ae37cc9a6b9
pr: 937
created: 2026-12-25T01:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → fight with Net in hand → click Net (or press its hotbar key) to open the item-choice tray
---

# Item Choice Pop-ups — Net — Anchored Tabletop Choice Tray (Option A)

Nathan's locked Batch 5 Visual Picker redesign. Replaces the orphan beige floating Net choice box with a compact dark-oak + brass choice tray anchored above the active hotbar slot, brass caret pointing down at that slot, Crimson Pro Bold item title, Wave 2-style COMMON / UNCOMMON / RARE inner rarity plaque, Nunito prompt, and bold boxed 1 / 2 / 3 keycap rows with warm gold hover. Same chrome for Knife / Magnet item-choice pop-ups. Copy and item mechanics unchanged. Wheel must not move or resize.

## What to verify

- Clicking Net (or opening its choice) shows a dark-oak brass-rimmed tray above the Net hotbar seat — not the old cream parchment floating box.
- Header shows Net icon + **Net** in Crimson Pro + COMMON (or matching rarity) plaque + Nunito prompt (`how much Attack to strip?` or live copy).
- Three crisp rows with bold boxed `1` / `2` / `3` keycaps and `-1 Attack` / `-2 Attack` / `-3 Attack` (or live labels); hover gets a warm gold border.
- Pressing `1` / `2` / `3` casts immediately (single keypress); click also works; Esc / click-outside cancels.
- Brass caret points down at the Net slot when the tray is seated above it.
- Combat wheel does not move or resize; tray never covers the wheel disk or hub/Resolve/Take.
- Knife / Magnet choice pop-ups share the same oak/brass tray language.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress; open Net choice | Oak/brass tray above Net; Crimson title; COMMON plaque; 1/2/3 rows; brass caret | 01-net-choice-tray.png |
| 02 | fight | Net choice open; hover row 2 | Warm gold hover border on `-2 Attack` row | 02-net-row-hover.png |
| 03 | fight | Net choice open; note wheel + Take | Wheel unmoved; tray clear of wheel hub/Take | 03-net-clears-wheel.png |
| 04 | fight | Open Throwing Knife choice (if in hand) | Same oak/brass tray chrome; 1/2 knife targets | 04-knife-choice-tray.png |

## Pass criteria

- All rows shot at 1680×1040.
- No "Tier", "Swipe", or "boss-rush" in any shot.
- Title is serif (Crimson); prompt / row labels / keycaps are sans (Nunito).
- Tray is clearly anchored to the hotbar seat (caret), not a free-floating orphan box.

## Outbox path

`playtest/repot/outbox/REQ-20261224-net-choice-tray/`
