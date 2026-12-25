---
id: REQ-20261225-admirer-devoted
status: open
priority: normal
branch: cursor/admirer-pool3-dd24
created: 2026-12-25T07:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Admirer on the wheel (Ashen Crypt / Roster force if needed)
---

# Admirer Devoted art + Spin Heal/Gain Attack

Pool 3 Ashen Crypt Minion **Admirer** ships with Pixel's art pack (wheel idle/breathe, facing idle, slash Devoted cut-in, extra portrait) and Devoted: real Spin onto her Heals you to full, then she Gains that much Attack.

## What to verify

- Wheel / facing idle loop reads as Admirer (not a reused sprite).
- Devoted slash cut-in plays on a real Spin that lands on her when you are below full HP.
- Player HP fills; her Attack rises by the healed amount; a second Spin stacks.
- Move onto her does **not** Devoted.
- Quiet Bell / Silence after a gain keeps the raised Attack and blocks further Devoted.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face Admirer at 3/6 HP after a real Spin | Devoted slash readable; player at 6/6; Admirer Attack 5 (from 2+3) | 01-devoted-healed.png |
| 02 | fight | Same fight, wheel idle on Admirer | Wheel sprite is Admirer; copper Minion border | 02-wheel-idle.png |
| 03 | fight | Move onto Admirer (do not Spin) while below full HP | Player HP unchanged — no Devoted flash | 03-move-no-trigger.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-admirer-devoted/`
