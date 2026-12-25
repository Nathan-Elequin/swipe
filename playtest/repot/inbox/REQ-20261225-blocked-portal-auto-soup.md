---
id: REQ-20261225-blocked-portal-auto-soup
status: open
priority: high
branch: cursor/blocked-portal-auto-soup-249b
base: playtest/latest
created: 2026-12-25T03:30:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → clear a dungeon into a rest room whose next portal is blocked (Will cold arch, or Lantern-blocked Shadow Abyss door)
---

# Blocked-Portal Auto-Soup + Dungeon Delve Score

Nathan's locked Dec 24 design. When the next portal is blocked (Grandpa's Will progression **or** Lantern-blocked Shadow Abyss door), leftover haul automatically vortices into the soup for Dungeon Delve Score, still counts as brought home, and pre-top-up Remaining Health + Moves join the score. Climbing home stays open. Dark-oak Heirloom Postcard plaque shows the real Dungeon Delve Score. Cloud agent cannot F5 — local Cursor shoots these on this PR branch.

## Screenshots required

| id | setup | expect | filename |
|---|---|---|---|
| 01 | Rest room, Will-blocked cold portal, hand with 2–3 items, HP/Moves below half before top-up | After top-up/Nib quiet: magical vortex swirl pulls items into the pot (not the normal toss arc); Dungeon Delve Score pylon ticks up by leftover pips + pre-top-up HP + Moves | 01-will-blocked-vortex.png |
| 02 | Same room after auto-soup | Ladder/climb home still usable (not "too late"); haul floor empty except Lantern if held | 02-climb-still-open.png |
| 03 | Climb home → Postcard opens | Gold score plaque shows Dungeon Delve Score equal to soup bank + final pour; brought-home items still listed | 03-postcard-delve-score.png |
| 04 | Rest room at Cinder Forge with Shadow Abyss unlocked but no Lantern in hand | Same auto-soup vortex flow as Will-blocked | 04-lantern-blocked-vortex.png |

## Pass criteria

- Vortex animation is visibly distinct from a manual soup toss.
- Auto-souped items still appear as brought home on the Postcard / collection.
- Climb home is never locked after blocked-portal auto-soup.
- Postcard plaque number matches `delve_score_of_outing()` (Dark-oak Heirloom layout from #943 preserved).
