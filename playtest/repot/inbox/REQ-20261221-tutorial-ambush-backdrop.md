---
id: REQ-20261221-tutorial-ambush-backdrop
status: open
priority: high
tip_sha: 0cced5c0
branch: pixel/batch5-tutorial-backdrop
base: playtest/latest
created: 2026-12-21T10:10:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / tutorial path (How to Play or road Yes) so in_tutorial is true on the first ready board. Then finish or Skip tutorial → cabin → campaign map → start Verdant Hollow (b1) delve.
---

# Tutorial ambush backdrop behind the wheel

While the tutorial rails run (`in_tutorial`), the dungeon hall behind the wheel shows `assets/ui/biome_full/bg_wheel_tutorial.png` (night hill, cabin with lit window, yellow eyes in the bushes). When the tutorial ends, is skipped, or the player is on title/cabin/campaign delve, the backdrop is the normal biome plate (or plain floor) again. Wheel position/size unchanged. No player-facing copy change.

Cloud staged plate-only renders (not a playthrough) are attached on the PR for reference. Local Cursor should shoot the real F5 surfaces below.

## What to verify

- Tutorial first ready board: ambush night-hill plate behind the wheel (cabin + yellow eyes), not bare stone / last biome.
- Wheel faces and Sprout stay on top; wheel not moved or resized.
- After Skip or finish → cabin: tutorial plate is gone (cabin/title, not ambush hall).
- First campaign delve after tutorial (b1): Verdant full-art plate (or that biome’s plate), never the tutorial ambush plate.
- No player-facing "Tier" in these shots.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial hall | Start tutorial; first ready board with wheel + Nib | Night-hill ambush plate behind wheel; cabin/eyes readable at edges; wheel on top | 01-tutorial-ambush-bg.png |
| 02 | campaign dungeon | After tutorial Skip or finish; start Verdant Hollow (b1); idle fight hub | Normal b1 verdant plate behind wheel; not the night-hill ambush art | 02-campaign-b1-after-tutorial.png |

## Pass criteria

- Both PNGs under `playtest/repot/outbox/REQ-20261221-tutorial-ambush-backdrop/shots/` at 1680×1040 (godot-mcp preferred).
- 01 shows tutorial plate; 02 shows campaign biome plate (not tutorial).
- Wheel readable and unchanged in layout on both.

## Outbox path

`playtest/repot/outbox/REQ-20261221-tutorial-ambush-backdrop/`
