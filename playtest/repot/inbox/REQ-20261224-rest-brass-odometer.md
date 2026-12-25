---
id: REQ-20261224-rest-brass-odometer
status: open
priority: high
branch: cursor/rest-brass-odometer-8947
created: 2026-12-25T01:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → clear a delve into the Rest Area (defeated bosses + delve score > 0)
---

# Rest Area — Brass Odometer Pylon + Carved Boss Wall Mounts (Batch 5 Option A)

Nathan's locked Batch 5 Visual Picker redesign. Far-left wooden pylon carries an ornate dark-oak & brass flipping-drum odometer for the live Dungeon Delve Score (soup pips). Defeated bosses stack left-to-right on carved wooden-shield mounts along the stone wall with Crimson Pro Bold nameplates. Hovering a mount opens the standard dark-oak monster callout (sprite, Crimson title, Boss rank badge, heart/sword stats, Option B ability chip, ability text) clamped inside the viewport. Cloud agent cannot F5 — local Cursor shoots these on this PR branch.

## What to verify

- Far-left pylon shows a brass-rimmed odometer housing titled from player-copy (`Dungeon Delve Score`); numerals are Nunito on brass drum tiles.
- When soup score updates, digit drums flip / roll with a crisp tick-up (not a plain label pop alone).
- Defeated bosses mount left-to-right on carved wooden shields (`boss_trophy_mount_<id>.png` when present; else plate / wheel idle), Nearest-filtered.
- Each mount has a Crimson Pro Bold nameplate under the shield.
- Hover / focus a mounted boss opens the dark-oak monster callout with sprite, Crimson title, Boss (never Tier) badge, HP/sword stats, ability chip, and ability text; tip stays fully on screen (1680×1040).
- No Grandpa's Will forced on; saves untouched.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rest | Middle Progress → Rest with delve score ≥ 1 | Brass odometer readable on far-left pylon; drums show score | 01-brass-odometer.png |
| 02 | rest | Same Rest with ≥1 defeated boss | Carved mounts L→R on stone wall; Crimson nameplates | 02-carved-mounts.png |
| 03 | rest | Hover a defeated boss mount | Dark-oak callout: sprite, Crimson title, Boss badge, stats, ability chip; fully on screen | 03-mount-callout-hover.png |
| 04 | rest | Cook soup so delve score ticks up (or enter Rest after a cook) | Digit drum flip / tick-up readable | 04-odometer-tickup.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-rest-brass-odometer/`
