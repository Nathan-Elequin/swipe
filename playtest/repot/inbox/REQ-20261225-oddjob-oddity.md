---
id: REQ-20261225-oddjob-oddity
status: open
priority: normal
branch: cursor/oddjob-crystal-cavern-a901
created: 2026-12-25T08:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Oddjob on the wheel (Crystal Cavern / Roster force if needed)
---

# Oddjob Oddity art + even-block / On Spin HP 4

Pool 2 Crystal Cavern Minion **Oddjob** ships with Pixel's art pack (wheel idle/breathe, facing idle, slash Oddity cut-in, extra portrait) and Oddity: even Attack damage does nothing; odd Attack damage lands; On Spin anywhere resets HP to 4.

## What to verify

- Wheel / facing idle loop reads as Oddjob, copper Minion border.
- Even Attack (2/4/6) shows blocked / immune feedback and HP stays put.
- Odd Attack (1/3/5) lowers HP normally.
- Real Spin with Oddjob alive facing or off-facing resets his HP pip to 4.
- Move does **not** reset HP. Silence allows even Attack and suppresses the Spin reset.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face Oddjob, deal even Attack (e.g. 2) | HP stays; blocked / immune feedback | 01-even-blocked.png |
| 02 | fight | Face Oddjob, deal odd Attack (e.g. 3) | HP drops by 3 | 02-odd-lands.png |
| 03 | fight | Oddjob at low HP off-facing, real Spin elsewhere | Oddjob HP pip shows 4 | 03-spin-reset-hp4.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-oddjob-oddity/`
