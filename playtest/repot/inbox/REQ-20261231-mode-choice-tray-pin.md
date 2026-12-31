---
id: REQ-20261231-mode-choice-tray-pin
status: open
priority: normal
branch: playtest/latest
created: 2026-12-31T21:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / continue into a fight with the combat log open
---

# Mode-choice tray pinned above the card

Knife / Net / Magnet choice trays now pin above the hotbar card that opened them (stacked rows for all, including Throwing Knife). They may overlap the combat log and monster inspect; they must not cover the hand row.

## What to verify

- Click Throwing Knife in the leftmost hand seat: tray sits just above that card, centered (or slid only to stay on-screen), stacked rows like Net (not side-by-side tiles).
- Click Net in a middle seat with the combat log open and a monster inspect panel up: same pin-above-card behavior; overlapping the log/callout is OK.
- Esc / clicking the starter card still cancels; keys 1/2/3 still pick.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | delve fight | log open, inspect up, Knife slot 0 choice open | tray above leftmost card, rows layout | 01-knife-slot0.png |
| 02 | delve fight | log open, inspect up, Net middle-slot choice open | tray above that card, same rows layout | 02-net-mid.png |

## Pass criteria

- All rows shot at 1680×1040.
- Tray is clearly above the opening card, not parked in the top-right free-space gutter.
- Knife and Net share the stacked-rows tray chrome.

## Outbox path

`playtest/repot/outbox/REQ-20261231-mode-choice-tray-pin/`
