---
id: REQ-20261221-tutorial-visual-repair-4
status: open
priority: high
branch: playtest/latest
created: 2026-12-21T21:10:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / tutorial (or windowed key_play_tutorial_bot.gd at 1680x1040)
---

# Tutorial visual repair pass 4

Follow-up after #845 (tip 28d8fa7f). Fixes B11 dungeon-deck clip, B23.1 Goblin aim, and B43.2 Take vs hand.

## What to verify

- B11.1 / B11.2 / B11a.1 / B11aa.1: Dungeon Deck / next-monster yellow box fully on screen (not cut by the top edge); pointing finger fully on screen; Nib's talk box does not overlap the highlight.
- B23.1: tight yellow box on the Goblin (bottom wedge only); finger beside that Goblin; no giant right-half wheel frame; no long dashed line across the wheel unless required.
- B43.2: Take highlight stays on the Take arc and fully above the hand row (does not cover Breastplate).

Do not regress: stray tips stay gone; B40/B41 Move; B10.2 Sai; B29/B20 reads; B12.3 draft; B17 plate/finger.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial | beat B11.1 continue | deck box + finger fully on screen; clear of Nib | 01-b11-deck.png |
| 02 | tutorial | beat B11aa.1 continue | deck-top box + finger on screen; clear of Nib | 02-b11aa-deck.png |
| 03 | tutorial | beat B23.1 continue | Goblin wedge only; finger beside Goblin; no cross-wheel dash | 03-b23-goblin.png |
| 04 | tutorial | beat B43.2 done | Take box above hand; no Breastplate overlap | 04-b43-take.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261221-tutorial-visual-repair-4/`
