---
id: REQ-20261223-wave15-sprout-overhaul
status: open
priority: high
tip_sha: 017d97912
branch: art/wave1-5-sprout-overhaul
created: 2026-12-23T08:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → combat wheel; cabin Front Room fireplace
---

# Wave 1.5 Sprout Overhaul — wire verify

Staged Front-Facing Sprout (12 states, uniform 64×64) and Cabin Rocking-Chair Sprout (`hero_rock_f0..f3`, 128×128) on `art/wave1-5-sprout-overhaul`. Cabin walk scale updated for 64² `sprout_run`. Hidden-wearables overlays stay off.

## What to verify

- Wheel hub Sprout draws every combat state into the fixed 96×96 hub rect with no clipping and no aspect stretch.
- All 12 states load (idle, blink, attack, block, hit, heal, use, grab, lowhp, run, victory, defeat).
- Cabin Front Room rocking-chair loop (`hero_rock_f*`) at 4 fps, native 128×128, no stretch.
- Exterior walk-in uses `sprout_run` at the same on-screen size as idle (2× from 64 → 128), not oversized from the old 48² scale.
- No legacy gear overlays re-enabled on Sprout (Dented Helm / Lucky Cat / Brass Goggles stay hidden on current sheets).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat wheel | Middle Progress → fight; hub idle/blink | Sprout fills hub hole cleanly at 96×96; crisp Nearest pixels | 01-wheel-idle.png |
| 02 | combat wheel | Attack / Block / Hit / Heal beats | attack/block/hit/heal frames play without crop or squash | 02-wheel-combat.png |
| 03 | combat wheel | Use / Grab / Victory / Defeat / Run / Low HP | remaining states present; no missing-tex circle | 03-wheel-states.png |
| 04 | cabin main | Front Room fireplace, seated rock loop | hero_rock 4-frame rock, 128×128, no stretch | 04-cabin-rock.png |
| 05 | cabin exterior | Leave / return walk-in mid | sprout_run walk-in matches idle footprint (not oversized) | 05-cabin-walk.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261223-wave15-sprout-overhaul/`
