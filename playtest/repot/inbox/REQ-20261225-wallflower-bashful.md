---
id: REQ-20261225-wallflower-bashful
status: open
priority: normal
branch: cursor/wallflower-pool2-f965
created: 2026-12-25T07:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Wallflower on the wheel (Crystal Cavern / Roster force if needed)
---

# Wallflower Bashful art + Spin Attack grow / reset

Pool 2 Crystal Cavern Minion **Wallflower** ships with Pixel's art pack (wheel idle/breathe, facing idle, slash Bashful cut-in, extra portrait) and Bashful: real Spin away Gains +2 Attack; Spin onto her resets Attack to 2.

## What to verify

- Wheel / facing idle loop reads as Wallflower (shy flower-girl minion), copper Minion border.
- Bashful slash cut-in plays on a real Spin that lands away from her (Attack pip rises +2) and on Spin onto her (Attack resets to 2).
- Move onto her does **not** Bashful.
- Quiet Bell / Silence freezes Attack — neither +2 nor reset while silenced.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face another monster with Wallflower on the wheel after a real Spin | Bashful slash / Attack pip shows grown (e.g. 4 from 2) | 01-bashful-grown.png |
| 02 | fight | Same fight, Spin onto Wallflower after she is buffed | Attack pip shows 2 (reset) | 02-bashful-reset.png |
| 03 | fight | Move onto Wallflower (do not Spin) | Attack still 2 — no Bashful flash | 03-move-no-trigger.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-wallflower-bashful/`
