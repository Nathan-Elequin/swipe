---
id: REQ-20270101-fairweather-keg-text
status: open
priority: high
tip_sha: aef0ed1829cf4c54f87665d781e69cb9c4580648
branch: cursor/fairweather-powder-keg-align-1c9d
created: 2027-01-01T23:10:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress → fight with Fairweather or Powder Keg on the wheel; hover the face seat
---

# Fairweather Heal-grow + Powder Keg Short Fuse text

Catalog / board / hover Ability now match tip `main.gd` (Nathan 2027-01-01): Fairweather Heals you 1 then grows only if Heal landed (no Lose-HP shrink). Powder Keg loses 1 HP every real Spin; facing Defeat Attacks twice more. Stats Powder Keg 4 HP / 2 Attack.

## What to verify

- Fairweather hover / inspect Ability is Heal-then-grow (no −3 Lose HP line).
- Powder Keg hover / inspect Ability is On Spin −1 HP + facing Defeat twice more (not Attack-damage blast).
- Powder Keg plate shows 4 HP / 2 Attack at fight start.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Fairweather facing, hover plate open | Ability: On Spin, I Heal you for 1. If I do, I Gain +2 HP and Attack. | 01-fairweather-hover.png |
| 02 | fight | Powder Keg facing, hover plate open | Ability Short Fuse: On Spin Lose 1 HP; facing Defeat Attack twice more; plate 4/2 | 02-powder-keg-hover.png |

## Pass criteria

- Both rows shot at 1680×1040.
- Ability text readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20270101-fairweather-keg-text/`

## Cloud note

xvfb opengl3 frames already captured on the PR branch under `/opt/cursor/artifacts/fairweather-keg-hover/` for Spin; Cherry should still fulfill this inbox from F5.
