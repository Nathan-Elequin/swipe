---
id: REQ-20261201-force-aspect-letterbox
status: open
priority: high
pr: 586
tip_sha: ade4ee2a
branch: cursor/force-aspect-letterbox-a83c
created: 2026-12-01T20:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Continue into fight; also resize Godot window off design aspect
---

# Force design aspect letterbox

`project.godot` stretch aspect is now `keep` (was `expand`). Game always renders 1680×1040; extra window space is dark letterbox/pillarbox. Biome splash hides fight chrome and has an opaque full-viewport backing.

## What to verify

- At square / tall / ultrawide window sizes, content stays 1680×1040 aspect with dark brown bars — no stretched HUD.
- Fight: goal chip stays top-right under BuildStamp; does not overlap dungeon deck.
- Biome-enter splash: no hotbar / wheel peeking below splash art or narration bar.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | design 1680×1040 window, Verdant fight | goal chip top-right; F2 hint bottom-left; deck clear of chip | 01-fight-design.png |
| 02 | fight | resize editor/window to ~900×900 | dark bars; same layout as 01 (no deck/chip overlap) | 02-fight-square.png |
| 03 | fight | resize to ultrawide ~2560×1080 | pillarbox bars; layout unchanged | 03-fight-ultrawide.png |
| 04 | splash | map → start Crystal (or any tip biome splash) | splash covers full design; no wheel/hotbar under art | 04-biome-splash.png |

## Pass criteria

- Letterbox/pillarbox color matches game clear (~#1A1714).
- No fight chrome visible under splash.
- Goal chip never overlaps dungeon deck at off-aspect sizes.

## Outbox path

`playtest/repot/outbox/REQ-20261201-force-aspect-letterbox/`
