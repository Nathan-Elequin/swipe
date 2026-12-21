---
id: REQ-20261221-tutorial-visual-repair-2
status: open
priority: high
tip_sha: 1951513bc
branch: playtest/latest
created: 2026-12-21T20:40:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / tutorial (or key_play_tutorial_bot.gd)
---

# Tutorial visual repair pass 2

Follow-up to #843. Fixes Nib keyword-chip garble on Move lines, move-arc rings cutting through Nib, stray tooltips, finger aim on plates/draft/Take, and B29 callout clutter.

## What to verify

- B40.3 / B41.1: Nib text fully readable; Move/Spin/Movement chips not stacked on letters; gold ring clears Nib parchment.
- B10.2: Sai card visible (tip not covering it); finger on card rim, not tip edge.
- B47.3: no half-wheel yellow square under Nib; no Sai tip covering the Dragon.
- B29 read: Fangs callout only — no Defeated stack + Boot ring pile.
- B20 read: finger beside Spiked Flail plate, not over Ability text.
- B43.2: finger on Take, not Breastplate; ring does not cover hotbar.
- B12.3: finger above Shield, clear of "Press 1 again" hint.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial | beat B40.3 move | Nib Move line readable; ring clears parchment | 01-b40-move.png |
| 02 | tutorial | beat B41.1 continue | Movement chip + word side by side; ring clears Nib | 02-b41-move.png |
| 03 | tutorial | beat B10.2 item:sai | Sai card not covered by tip; finger on card | 03-b10-sai.png |
| 04 | tutorial | beat B47.3 continue | Boss slice ring only; no Sai tip on Dragon | 04-b47-boss.png |
| 05 | tutorial | beat B29 read | Fangs plate + one ring; no keyword stack pile | 05-b29-read.png |
| 06 | tutorial | beat B20 read | finger beside plate, Ability text clear | 06-b20-read.png |
| 07 | tutorial | beat B43.2 done | finger/ring on Take, hotbar clear | 07-b43-done.png |
| 08 | tutorial | beat B12.3 draft:shield | finger above Shield, hint readable | 08-b12-draft.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261221-tutorial-visual-repair-2/`
