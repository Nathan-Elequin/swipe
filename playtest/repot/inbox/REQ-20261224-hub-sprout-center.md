---
id: REQ-20261224-hub-sprout-center
status: open
priority: high
branch: cursor/hub-sprout-center-beed
tip_sha: 2f1a9b71a
pr: 920
base: playtest/latest
entry: F5 playtest hub → Middle Progress → start a fight (ready / fighting with hub Sprout visible)
created: 2026-12-24
agent: cloud
viewport: 1680x1040
---

# Hub Sprout centered + ~10% larger

Cloud fix for Nathan Dec 24: combat-wheel hub Sprout sat low/off-center after Wave 2 (125px box on a 96px layout anchor). Now ~137px (10% over Wave 2) and truly centered on the hub. Wheel radius / hub fraction / spin feel untouched.

## What to verify

- Sprout’s feet are not hanging on the bottom rim of the hub well.
- Sprout reads as centered in the dark hub circle (same feel as pre-Wave-2).
- HP heart arc stays above his head; no heart pip covering his face.
- Sprout is clearly a bit larger than the previous Wave 2 size, still square (no squash).
- Wheel size, hub ring, and Spin timing feel unchanged.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat wheel | Middle Progress → enter fight, ready phase, hub Sprout idle | Sprout centered in hub; ~10% larger; clear under hearts; feet not on hub bottom | 01-hub-sprout-ready.png |
| 02 | combat wheel | Same fight, 6 HP hearts showing on the arc | Heart pips sit cleanly above Sprout; no overlap on his head | 02-hub-sprout-hearts.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Do not mark this request `done` from cloud.

## Outbox path

`playtest/repot/outbox/REQ-20261224-hub-sprout-center/`

## Selftest

`godot --headless --path . --script res://scripts/dev/hub_sprout_center_selftest.gd` → `HUB_SPROUT_CENTER_OK`.
