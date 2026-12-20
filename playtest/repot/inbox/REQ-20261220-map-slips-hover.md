---
id: REQ-20261220-map-slips-hover
status: open
priority: normal
branch: cursor/map-slips-monster-hover-e249
created: 2026-12-20T06:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: cabin → Grandpa's Map (F5 playtest hub → Continue / Middle Progress → map)
---

# Map slips off; walker hover capsule back

Code-only map pass. Dare / daily note slips no longer appear on Grandpa's Map. Hovering a small walking monster beside a seal shows a dark capsule with name, HP, Attack, and ability (built lazily on first hover). Map background art is unchanged.

## What to verify

- No "Grandpa's dare" or "Today's mountain" paper slips on the left of the parchment.
- Opening the map still arms a dare and today's mountain in save logic (journal / outing record still work).
- Hovering a walker beside an unlocked seal shows a dark inspect capsule (name + HP + Attack + ability).
- The capsule does not cover the seal you need to click, and stays on screen.
- Seals and START HERE still launch as before.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | map | open Grandpa's Map with at least Verdant unlocked and a next-run deal | parchment with walkers; no dare/daily slips on the left | 01-map-no-slips.png |
| 02 | map | same, hover the walker left of Verdant Hollow | dark capsule with name / HP / Attack / ability; seal still clickable | 02-map-walker-hover.png |

## Pass criteria

- All rows shot at 1680×1040.
- Slips absent and hover capsule readable without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261220-map-slips-hover/`

## Cloud note

Staged headless shots may also land under `/opt/cursor/artifacts/` from `held_map_slip_hover_shots.gd`. Those are not a real playthrough — local Cherry still fulfills this inbox with godot-mcp.
