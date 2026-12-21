---
id: REQ-20261221-tutorial-visual-repair-3
status: open
priority: high
branch: playtest/latest
created: 2026-12-21T21:00:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / tutorial (or windowed key_play_tutorial_bot.gd at 1680x1040)
---

# Tutorial visual repair pass 3

Follow-up after #844 (tip 71e17190). Root-fix stray inspect/keyword tips; fix B43.2 Take ring/finger; fix B17 plate finger/hand overlap; bot now shots B11/B23 continue lines.

## What to verify

- B40.3 / B41.1: no Breastplate tip or Keep keyword plate over the hand during Move.
- B15.2: no Sai tip while Nib says use Breastplate.
- B06.1: no Arrow Head tip during Spin.
- B43.2 / B44.1 / B47.2: no Sai tip; B43.2 Take ring is a compact box on Take (not framing Sai/Breastplate); finger approaches from above/side, not up from the hand row.
- B17a read: finger beside Breastplate plate; plate gold box does not cover hand cards.
- B11.1 / B23.1 (and B23.2 ask/read): bot writes shot files for these beats.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial | beat B40.3 move | no Breastplate/Keep tip over hand | 01-b40-no-stray.png |
| 02 | tutorial | beat B41.1 move/continue | no Breastplate/Keep tip over hand | 02-b41-no-stray.png |
| 03 | tutorial | beat B15.2 item:breastplate | no Sai tip on left | 03-b15-no-sai.png |
| 04 | tutorial | beat B06.1 spin | no Arrow Head tip over hand | 04-b06-no-arrow.png |
| 05 | tutorial | beat B43.2 done | Take ring above hand; finger not on cards; no Sai tip | 05-b43-take.png |
| 06 | tutorial | beat B44.1 continue | no Sai tip; no ring/finger | 06-b44-clean.png |
| 07 | tutorial | beat B17a / B17 read | finger beside plate; plate box clears hand | 07-b17-finger.png |
| 08 | tutorial | beat B11.1 continue | shot exists; deck/wheel teach readable | 08-b11-continue.png |
| 09 | tutorial | beat B23.2 ask or read | shot exists; hover teach readable | 09-b23-hover.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261221-tutorial-visual-repair-3/`
