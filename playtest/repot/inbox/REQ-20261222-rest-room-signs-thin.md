---
id: REQ-20261222-rest-room-signs-thin
status: open
priority: normal
branch: cursor/thin-rest-room-signs-fa41
created: 2026-12-22T06:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: rest room between biomes (RopeExit) via F5 playtest hub → Middle Progress → clear a dungeon into Cleared · Verdant Hollow
---

# Thin out rest-room wall signs

Cloud shipped Nathan's approved "Thin them out" pass: on rest-room entry the permanent Soup Pot joke sign, Grandpa's Emergency Exit sign, and "Comes down with you" vitals plaque stay hidden. Concise info surfaces on hover/focus of Soup Pot / Ladder (Gate and Map already had parchment tips). Room header stays; at most one permanent wall board ("Waiting in …" boss preview above the gate).

## What to verify

- Fresh rest-room entry with nothing hovered: walls look calm — no Emergency Exit plaque, no soup joke plaque, no "Comes down with you" board. Header + optional Waiting-in board only.
- Hover (or Tab-focus) the soup pot: joke plaque + vitals board appear; tip parchment readable; leave and they tuck away.
- Hover (or Tab-focus) the ladder: Emergency Exit plaque + climb tip; leave and they tuck away.
- Map / Ladder / Gate / Pot still clickable; key_scan badges still land on those four hits.
- Opening a key_modal still dims rest-room chrome (ModalDim unchanged).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | rest | enter Cleared · Verdant Hollow, nothing hovered | no joke / exit / vitals plaques; header clean; at most Waiting-in board | 01-rest-calm.png |
| 02 | rest | hover Soup Pot | vitals + joke plaque (or tip) readable; pot hot | 02-pot-hover.png |
| 03 | rest | hover Ladder | Emergency Exit plaque + climb tip; ladder hot | 03-ladder-hover.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261222-rest-room-signs-thin/`
