---
id: REQ-20261225-ohhhhhgr-boss
status: open
priority: normal
branch: cursor/ohhhhhgr-pool5-boss-8829
created: 2026-12-25T08:20:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Ohhhhhgr on the wheel (Shadow Abyss / Roster force if needed)
---

# Ohhhhhgr art + God of Empathy

Pool 5 Shadow Abyss Boss **Ohhhhhgr** ships with Pixel's art pack (wheel idle/breathe, facing idle, slash, hit, extra portrait) and God of Empathy: when any other Monster loses actual HP, Ohhhhhgr loses that same amount.

## What to verify

- Wheel / facing idle reads as Ohhhhhgr's unique sprite (not a reused monster).
- Damaging another monster for 3 HP drops Ohhhhhgr by 3 (no overkill mirror).
- Two Ohhhhhgrs bounce HP loss until dead; slash cut-ins accelerate.
- Quiet Bell / Silence turns God of Empathy off.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face Ohhhhhgr on a mixed wheel | HP 22, Attack 9; wheel sprite readable | 01-boss-22hp-9atk.png |
| 02 | fight | Damage another monster for a few HP while Ohhhhhgr lives | Ohhhhhgr HP dropped by the actual loss | 02-empathy-mirror.png |
| 03 | fight | Quiet Bell on Ohhhhhgr, then damage another monster | Ohhhhhgr HP unchanged | 03-silence-blocks.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-ohhhhhgr-boss/`
