---
id: REQ-20261221-map-v4b-held
status: open
priority: high
branch: cursor/map-v4b-held-fe21
created: 2026-12-21T06:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: cabin → Grandpa's Map (F5 playtest hub → Continue / Middle Progress → map)
---

# Map v4 B held plate

Cloud wired Nathan's approved Grandpa's Map redo **v4 B**: `map_in_hands_v4b.png` plate (lettered title/subtitle + margin notes + chunky goblin fists), badges scaled to 220, stamps to 70, walkers at full 64 px, trails trimmed for the bigger rings. Staged headless renders may exist under `/opt/cursor/artifacts/map_v4b_*_staged.png` — those are not a real playthrough.

## What to verify

- Plate matches v4 B: mountain range, scribbles, margin notes, chunky fists at bottom corners (not the smooth v3 hands).
- Wax badges are larger (~220) and still centred on seal centres; stamps (~70) sit in badge centres.
- Walkers read larger (~64 px) and sit clear of the bigger badges.
- Dashed trails stop outside the bigger dashed rings; no trail to Endless.
- Endless "Deepest" score sits below the Endless badge (not overlapping).
- No START HERE, no compass, no Grandpa's dare / Today's mountain slips.
- MAP_WORDS printing stays off (no double lettering).
- Never shows the word "Tier".

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | map | all pools unlocked, Endless open with a Deepest score | v4 B plate, six large badges, dashed trails, seals centred, Deepest below Endless | 01-map-v4b-open.png |
| 02 | map | Shadow Abyss still locked (fogged), Endless sealed | fogged Shadow badge + fog; Endless sealed stamp on badge | 02-map-v4b-fogged.png |
| 03 | map | unlocked Verdant with a walker; hover the walker | dark hover capsule; larger walker; badge/seal still readable | 03-map-v4b-walker-hover.png |

## Pass criteria

- All rows shot at 1680×1040 via godot-mcp (real player path).
- Matches `mock_v4_b.png` intent (plate + badge/stamp/walker scale).
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261221-map-v4b-held/`

## Cloud note

Staged headless shots are not a substitute for this inbox. Local Cherry fulfills with godot-mcp.
