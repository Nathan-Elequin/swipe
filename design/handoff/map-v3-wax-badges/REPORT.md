# Map v3 wax badges — REPORT

Status: DONE (cloud staged). Local godot-mcp still needed via repot inbox.

## What changed

- Plate: `assets/ui/map/held/map_in_hands_v3.png` (fallbacks: living → inked).
- Seven wax badges under seals (`assets/ui/map/badges/badge_*.png`), Nearest / no mipmaps / lossless.
- Dashed route ink (trim 86px outside rings; cabin leg starts at y=332). No trail to Endless.
- Removed `LaunchHit_start` / `_add_start_banner` (no START HERE on v3).
- Kept walker hover capsule; dare/daily slips stay retired.
- Endless best label moved below the badge (`y >= 956`).

## Copy questions (Spin / Jam — words not rewritten)

1. `map.endless.open` is the literal word "Endless", now duplicated by `badge_endless.png`. On v3 the always-on open tip is skipped; hover still uses sealed_sub when sealed. Should Spin retire or reword `map.endless.open`?
2. `map.endless.sealed_sub` ("Opens when all five cabinets are full") is hover-only on v3 (mocks show no always-on sub line). Keep hover-only, or bring back an always-on line clear of the badge?

## Checks

- `held_map_v3_selftest.gd` → HELD_MAP_V3_OK
- `held_map_launch_selftest.gd` → HELD_MAP_LAUNCH_OK (no START HERE)
- `held_map_hover_selftest.gd` → HELD_MAP_HOVER_OK
- `held_map_web_budget_selftest.gd` → HELD_MAP_WEB_BUDGET_OK
- Staged renders: `/opt/cursor/artifacts/map_v3_open_staged.png`, `map_v3_fogged_staged.png` (not a real playthrough)
- Repot: `playtest/repot/inbox/REQ-20261220-map-v3-wax-badges.md`
