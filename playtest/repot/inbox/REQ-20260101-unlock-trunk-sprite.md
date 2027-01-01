---
id: REQ-20260101-unlock-trunk-sprite
status: open
priority: high
branch: cursor/unlock-trunk-sprite-d3ea
created: 2027-01-01T00:35:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New → finish/skip tutorial → post-tutorial unlock; also Middle Progress → rest Will notch
---

# Unlock Reveal — real pixel-art trunk sprite

Cloud agent swapped the geometric HeirloomTrunkProp placeholder for `assets/ui/unlock/trunk_open.png` (new path; does not overwrite cabin `assets/dungeon/home/props/trunk_open.png`). Staged xvfb shots are under design/outbox and playtest/repot/outbox; local Cursor should verify with godot-mcp on a fresh unlock.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | unlock | Pool 1 first page staged | left panel shows pixel-art open trunk (wood grain / latch), not flat geometric rectangles | 01_pool1_first_page_staged.png |
| 02 | unlock | items-only notch staged | trunk sprite only theme; nearest scaling | 03_items_only_staged.png |
| 03 | unlock | Will notch settled | trunk sprite readable under rising cards | 03_will_settled.png |

## Pass criteria

- 1680×1040 shots
- Trunk reads as pixel art (blocky nearest), not vector-ish geometric fill
- Cabin loft trunk prop path unchanged

## Outbox path

`playtest/repot/outbox/REQ-20260101-unlock-trunk-sprite/`
