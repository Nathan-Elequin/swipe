---
id: REQ-20261224-rest-portals-enter-splash
status: open
priority: high
branch: cursor/rest-portals-enter-splash-25ed
created: 2026-12-24T23:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → open map → enter Verdant / Crystal (biome enter splash); clear a dungeon into Rest Area with portal awake
---

# Rest Area Portals & Biome Enter Splash (Visual Picker)

Locked Visual Picker redesign: Option A framed biome banner + Option B twist expanded (Sprout left staring down the 6 seeded starting-wheel monsters). Rest Area portals get Option A biome-tinted storybook rim framing. Selection / soup / rest interactions unchanged.

## What to verify

- Biome enter splash shows the **actual 6 seeded starting-wheel monsters** spaced across the landscape (not silhouettes), facing left toward Sprout, with idle animations playing.
- Sprout sits on the **left** of the vista (around x≈180), side-idle facing the monsters.
- Right-facing art (e.g. Ice Queen) is **flipped** so every monster faces left.
- Biome title uses **Crimson Pro Bold**; dungeon subtitle / cue stay **Nunito**. Never show "Tier".
- Alive Rest Area portal shows a biome-wax **storybook rim** inside the aperture under the wood GateFrame; dead portal stays dead plate + mist with no rim. GateHit / soup / climb still work.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | splash | Map → enter Verdant Hollow (first page of splash) | Sprout left; 6 seeded monsters across the vista facing him; Crimson biome title; Nunito cue | 01-enter-splash-verdant.png |
| 02 | splash | Map → enter Crystal Cavern (or Push deeper into Crystal) | Same composition; Ice Queen (if seeded) faces left via flip; idle loops running | 02-enter-splash-crystal.png |
| 03 | rest | Rest Area with portal awake (next biome set) | Storybook wax rim visible inside GATE_APERTURE under GateFrame; fill still looping | 03-rest-portal-storybook.png |
| 04 | rest | Dead / sealed portal | Dead plate + mist only; no storybook rim; no alive fill | 04-rest-portal-dead.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier". Wheel size / 1.56s spin unchanged.

## Outbox path

`playtest/repot/outbox/REQ-20261224-rest-portals-enter-splash/`
