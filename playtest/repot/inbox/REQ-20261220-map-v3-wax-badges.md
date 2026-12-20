---
id: REQ-20261220-map-v3-wax-badges
status: open
priority: high
branch: cursor/map-v3-wax-badges-a9bb
created: 2026-12-20T09:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: cabin → Grandpa's Map (F5 playtest hub → Continue / Middle Progress → map)
---

# Map v3 wax badges

Cloud wired Nathan's approved Grandpa's Map redesign: `map_in_hands_v3.png` plate plus seven wax-badge sprites (curved handwritten biome names). Dashed route ink stops outside badge rings. START HERE hit removed. Walker hover capsule and retired dare/daily slips unchanged. Staged headless renders may exist under `/opt/cursor/artifacts/map_v3_*_staged.png` — those are not a real playthrough.

## What to verify

- Plate has no compass, START HERE banner, painted badges/rings/trails/names, or margin scribbles.
- Each wax badge is centered on its seal; stamp sits in the badge centre.
- Shadow Abyss uses the fogged badge when locked; fog clouds still sit on top.
- Endless uses `badge_endless.png` for sealed and unlocked (sealed stamp on top when locked).
- Dashed trails follow the route and stop just outside each badge ring; no trail to Endless.
- No code biome-name labels beside seals (badges carry the names).
- No invisible START HERE click area.
- Walker hover capsule still shows on living monsters.
- No Grandpa's dare / Today's mountain slips.
- Endless best-score label does not overlap the Endless badge.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | map | all pools unlocked, Endless open | v3 plate, six badges, dashed trails, seals centred, no START HERE | 01-map-v3-open.png |
| 02 | map | Shadow Abyss still locked (fogged), Endless sealed | fogged Shadow badge + fog clouds; Endless sealed stamp on badge | 02-map-v3-fogged.png |
| 03 | map | unlocked Verdant with a walker; hover the walker | dark hover capsule; badge/seal still readable | 03-map-v3-walker-hover.png |

## Pass criteria

- All rows shot at 1680×1040 via godot-mcp (real player path).
- Matches mock_v3_open / mock_v3_fogged intent (plate + badges + trails).
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261220-map-v3-wax-badges/`

## Cloud note

Staged headless shots are not a substitute for this inbox. Local Cherry fulfills with godot-mcp.
