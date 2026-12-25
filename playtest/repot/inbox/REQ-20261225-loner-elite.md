---
id: REQ-20261225-loner-elite
status: open
priority: normal
branch: cursor/loner-pool3-elite-ce4d
created: 2026-12-25T07:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Loner on the wheel (Ashen Crypt / Roster force if needed)
---

# Loner art + living-count HP / Attack

Pool 3 Ashen Crypt Elite **Loner** ships with Pixel's art pack (wheel idle/breathe, facing idle, slash, extra portrait) and Always: +1 max HP and −2 Attack per living Monster on the wheel (including himself).

## What to verify

- Wheel / facing idle reads as Loner's unique sprite (not a reused monster).
- On a 6-monster wheel he starts at **8 HP / 4 Attack**.
- As other monsters die, Attack rises and max HP drops; a damaged Loner at 2 HP is **not** killed when allies die (HP only clamps to the new max).
- Quiet Bell / Silence freezes his current HP, max HP, and Attack through further deaths.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face Loner on a full 6-monster wheel | HP 8/8, Attack 4; wheel sprite readable | 01-six-wheel-8hp-4atk.png |
| 02 | fight | Same fight after most others are Defeated (Loner last or near-last) | Attack high (near 14); max HP low (near 3) | 02-last-standing-stats.png |
| 03 | fight | Damaged Loner (~2 HP) then Defeat another monster | Loner still alive at 2 HP; max HP dropped by 1 | 03-clamp-not-kill.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-loner-elite/`
