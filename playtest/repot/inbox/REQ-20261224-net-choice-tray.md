---
id: REQ-20261224-net-choice-tray
status: open
priority: high
branch: cursor/compact-choice-tray-e2af
tip_sha: f05f4e1da
pr: pending
created: 2026-12-25T01:00:00Z
updated: 2026-12-25T01:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → fight with Net in hand → click Net (or press its hotbar key) to open the item-choice tray
---

# Item Choice Pop-ups — Net — Compact Anchored Tabletop Choice Tray (Option A)

Nathan's Batch 5 Visual Picker Option A, **compacted**: dark-oak + brass tray anchored above the active hotbar slot with a brass caret, slim header (small item icon + Crimson Pro Bold name only), and crisp single-line `1` / `2` / `3` keycap rows with Nunito labels. **No** COMMON/UNCOMMON/RARE rarity plaque, **no** prompt subtitle, **no** pip dots, **no** instructional sublines. Same chrome for Knife / Magnet. Copy and item mechanics unchanged. Wheel must not move or resize.

## What to verify

- Clicking Net (or opening its choice) shows a **compact** dark-oak brass-rimmed tray above the Net hotbar seat — much smaller footprint than the first Option A pass.
- Header shows only Net icon + **Net** in Crimson Pro (no rarity plaque, no "how much Attack…" prompt).
- Three slim rows with boxed `1` / `2` / `3` keycaps and `-1 Attack` / `-2 Attack` / `-3 Attack` (or live labels); hover gets a warm gold border. No pip dots.
- Pressing `1` / `2` / `3` casts immediately (single keypress); click also works; Esc / click-outside cancels.
- Brass caret points down at the Net slot when the tray is seated above it.
- Combat wheel does not move or resize; tray never covers the wheel disk or hub/Resolve/Take.
- Knife / Magnet choice pop-ups share the same compact oak/brass tray language.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Middle Progress; open Net choice | Compact oak/brass tray above Net; Crimson title only; 1/2/3 rows; brass caret; no rarity/prompt | 01-net-choice-tray.png |
| 02 | fight | Net choice open; hover row 2 | Warm gold hover border on `-2 Attack` row | 02-net-row-hover.png |
| 03 | fight | Net choice open; note wheel + Take | Wheel unmoved; tray clear of wheel hub/Take; small footprint | 03-net-clears-wheel.png |
| 04 | fight | Open Throwing Knife choice (if in hand) | Same compact oak/brass tray chrome; 1/2 knife targets | 04-knife-choice-tray.png |

## Pass criteria

- All rows shot at 1680×1040.
- No "Tier", "Swipe", or "boss-rush" in any shot.
- Title is serif (Crimson); row labels / keycaps are sans (Nunito).
- Tray is clearly anchored to the hotbar seat (caret), not a free-floating orphan box.
- No rarity plaque and no prompt subtitle visible.

## Outbox path

`playtest/repot/outbox/REQ-20261224-net-choice-tray/`
