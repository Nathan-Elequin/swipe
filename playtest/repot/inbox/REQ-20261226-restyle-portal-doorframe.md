---
id: REQ-20261226-restyle-portal-doorframe
status: open
priority: high
branch: cursor/restyle-portal-doorframe-e5c8
tip_sha: 3cfdf2036
created: 2026-12-26T01:56:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Continue / Middle Progress → clear a dungeon into Rest Area with next biome Crystal Cavern (b2) and portal awake
---

# Restyle Rest Area portal doorframe to carved dark oak

Nathan's approved carved dark-oak portal doorframe (`rope_exit_gate_frame.png`, 384×512) matching Option A hanging Portal Signs. Same aperture/alpha mask and lintel top at screen y=395 (12px gap under the hanging sign).

## What to verify

- Doorframe art reads as carved dark oak (not the previous rope/wood look).
- Frame still fits the portal aperture pixel-for-pixel (no clipped glow, no shifted opening).
- Lintel top still sits at ~y=395 so the Option A hanging sign keeps its clear ~12px gap above the wood.
- Nearest filtering (no blur) on the frame texture.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rest area | portal awake, next biome Crystal Cavern | carved dark-oak doorframe + hanging crystal sign with lintel gap | 01-dark-oak-doorframe-crystal.png |

## Pass criteria

- Shot at 1680×1040.
- Dark-oak carving readable on the frame.
- Sign-to-lintel gap still visible (~12px).
- RESULT.md marks id 01 pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261226-restyle-portal-doorframe/`
