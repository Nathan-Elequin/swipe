---
id: REQ-20261224-venom-veins-on-spin
status: open
priority: normal
branch: playtest/latest
created: 2026-12-24T21:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Venom Veins in hand
---

# Venom Veins On Spin slash

Rework: Venom Veins fires On Spin for missing HP (not on HP lost), stays Unplayable/Keep, and plays the item slash portrait each fire.

## What to verify

- At full HP, Spin does not show a Venom Veins slash and does not add Poison.
- With missing HP (e.g. 3/6), Spin shows the Venom Veins item slash portrait with a Poison +N line and marks one random living Enemy.
- Losing HP alone does not fire Venom Veins.
- Card stays in the hotbar after it fires.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Venom Veins in hand, HP full (6/6), Spin | no Venom Veins slash; no new Poison from it | 01-full-hp-no-fire.png |
| 02 | fight | Venom Veins in hand, HP 3/6, living enemies, Spin | item slash portrait "Venom Veins" / Poison +3; one Enemy poisoned; card still in hotbar | 02-missing-hp-slash.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261224-venom-veins-on-spin/`
