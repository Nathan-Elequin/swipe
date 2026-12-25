---
id: REQ-20261225-fairweather-mood
status: open
priority: normal
branch: cursor/fairweather-pool2-72a3
created: 2026-12-25T08:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Fairweather on the wheel (Crystal Cavern / Roster force if needed)
---

# Fairweather art + On Spin grow / Lose HP shrink

Pool 2 Crystal Cavern Minion **Fairweather** ships with Pixel's art pack (wheel idle/breathe, facing idle, slash cut-in, extra portrait) and Fairweather: real Spin Gains +2 HP and +2 Attack; when you Lose HP she loses 3 HP and 3 Attack (Attack floors at 0; can kill her).

## What to verify

- Wheel / facing idle loop reads as Fairweather, copper Minion border.
- On a real Spin, Fairweather slash / HP and Attack pips rise by +2 each.
- After you Lose HP (not a fully Blocked 0), her HP and Attack drop by 3.
- Silence freezes both halves; Move does not trigger the On Spin grow.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Fairweather on the wheel after a real Spin | HP/Attack pips show grown (e.g. 6 HP / 5 Attack from 4 / 3) | 01-spin-grown.png |
| 02 | fight | Same fight, take real HP loss with Fairweather alive | HP/Attack pips show shrunk by 3 | 02-lose-hp-shrunk.png |
| 03 | fight | Quiet Bell / Silence Fairweather, then Spin | Stats unchanged — no grow flash | 03-silence-frozen.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-fairweather-mood/`
