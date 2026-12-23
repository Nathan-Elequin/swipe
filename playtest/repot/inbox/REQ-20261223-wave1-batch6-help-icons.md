---
id: REQ-20261223-wave1-batch6-help-icons
status: open
priority: high
tip_sha: fc3c33a3b7454a83674789a53834b6227f7e15ca
branch: cursor/wave1-batch6-hotbar-help-icons-4508
created: 2026-12-23T08:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → open a fight with hotbar items
---

# Wave 1 Batch 6 — Help, New tip, hotbar icons

Cloud ship of Dec 22 playtest batch: hotbar text audit, New! tip, Help/Keywords overhaul, Smoke Bomb / Right Bracer / Move icons. Local Godot must verify visuals.

## What to verify

- Hotbar under-picture words fit (Glass Cannon / Lollipop / Smoke Bomb starters).
- New! star hover tip: "Survive without using this item, and we'll add it to the collection."
- Help `?` basics page is shorter with keyword icons.
- Keywords: Core / Items / Monsters filters + A→Z; Marble/Curse/Toll capsules preview real cards.
- Smoke Bomb face = Spin + Draw only (no die).
- Right Bracer read-atk starburst is crisp; Move keyword icon is split left/right curved arrows.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | hotbar with Glass Cannon + Lollipop + Smoke Bomb (Settings item words On) | under-picture blurbs fit; Smoke Bomb shows Spin+Draw only | 01-hotbar-words-smoke.png |
| 02 | fight | hover New! star on an uncollected item | tip matches Survive-without-using copy | 02-new-star-tip.png |
| 03 | fight | open Help `?` → The basics | shorter numbered list; keyword icons visible inline | 03-help-basics.png |
| 04 | fight | Help → Keywords → Core, then Items, then Monsters, then A→Z | category headers/colors; A→Z pure list | 04-help-keywords-cats.png |
| 05 | fight | Keywords → hover Marble (or Toll / Curse) capsule | glowing capsule; real card preview appears | 05-token-capsule-preview.png |
| 06 | fight | Right Bracer on hotbar | cream arrow + crisp orange starburst tip | 06-right-bracer-atk.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261223-wave1-batch6-help-icons/`
