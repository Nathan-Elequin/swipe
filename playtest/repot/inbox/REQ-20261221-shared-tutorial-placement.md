---
id: REQ-20261221-shared-tutorial-placement
status: open
priority: high
branch: cursor/shared-tutorial-placement-b86e
created: 2026-12-21T22:10:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / tutorial (or windowed key_play_tutorial_bot.gd at 1680x1040)
---

# Shared tutorial highlight / finger placement

One placement rule for every tutorial beat and every Nib lesson outside the tutorial. Replaces per-beat patches from #843–#846.

## What to verify

- Yellow highlight boxes are fully on screen (small margin), hug only the thing being taught, and do not overlap Nib's talk box, the hand, or chips/labels.
- Pointing finger sits beside its target, fully on screen, and does not cover text, labels, chips, the target, or cards.
- No long leader / dashed line across the wheel or hand unless the beat needs it (bot_06 Nib lesson: no cross-play shaft).
- B11 / B11a / B11aa: deck face on screen; finger clear of Tab Read; Nib clear of the box.
- B23.1: Goblin sprite+tag hug (not a tall center/player rectangle); finger beside Goblin.
- B43.2: Take above the hand; finger beside Take (not on the label).
- B29 ask/read: Fangs card/plate, not Shark label; stray monster tips stay hidden.
- Do not regress: stray tips stay gone; Move text readable (B40/B41).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial | beat B11.1 continue | deck face box on screen; clear of Nib; finger clear of Tab Read | 01-b11-deck.png |
| 02 | tutorial | beat B11a.1 continue | deck card (not count-only strip); on screen; clear of Nib | 02-b11a-deck.png |
| 03 | tutorial | beat B11aa.1 continue | deck-top face on screen; finger clear of chips | 03-b11aa-deck.png |
| 04 | tutorial | beat B23.1 continue | Goblin hug only; finger beside Goblin; no tall center box | 04-b23-goblin.png |
| 05 | tutorial | beat B43.2 done | Take above hand; finger beside Take label | 05-b43-take.png |
| 06 | tutorial | beat B29.1 ask | Fangs card highlighted; not Shark label | 06-b29-ask.png |
| 07 | run lesson | Nib lesson pointing at a hand card (bot_06 style) | finger beside card; no long leader across wheel/hand | 07-nib-lesson.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Bot layout warnings (if run) report zero off-screen / Nib-overlap / finger-on-label hits for these beats.

## Outbox path

`playtest/repot/outbox/REQ-20261221-shared-tutorial-placement/`
