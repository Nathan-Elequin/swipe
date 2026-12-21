---
id: REQ-20261221-shared-finger-beside
status: open
priority: high
branch: cursor/shared-finger-beside-b86e
created: 2026-12-21T23:45:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / tutorial (or windowed key_play_tutorial_bot.gd at 1680x1040)
---

# Shared finger beside hand cards (post-#848)

Follow-up to #848. Hand-card highlights stay; fingers must sit beside their card, not on the bottom wheel monster. Stray Goblin tip stays hidden on deck beats.

## What to verify

- B10.2: highlight on Sai; finger beside Sai (not on Goblin).
- B30.2: highlight on Breastplate; finger beside Breastplate (not on Shark).
- B26.3: fingers on Boot/Breastplate teach sit beside those cards (not on Goblin).
- B11aa: no stray Goblin tooltip under Nib.
- B41.1: Nib clear of the right Move highlight if the shared talk nudge can clear it without moving the highlight off the Move teach; otherwise note residual overlap.
- Do not regress: B11* deck on screen; B43 Take; B15/B17/B20/B12/B21/B31/B36/B34; B23; B29; bot_06; Move text B40/B41.
- Bot: "finger overlaps card" only when the glove covers a card/monster/label/chip/Nib — not mere proximity to a neighbor.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial | B10.2 item:sai | finger beside Sai, clear of Goblin | 01-b10-sai-finger.png |
| 02 | tutorial | B30.2 item:breastplate | finger beside Breastplate, clear of Shark | 02-b30-breastplate-finger.png |
| 03 | tutorial | B26.3 choice | Breastplate finger beside card, not on Goblin | 03-b26-choice-finger.png |
| 04 | tutorial | B11aa.1 continue | no Goblin tip under Nib; deck highlight on screen | 04-b11aa-no-stray.png |
| 05 | tutorial | B41.1 move | Nib vs right Move highlight — clear if possible | 05-b41-move-nib.png |
| 06 | tutorial | B15.2 item:breastplate | still good: box on card, finger beside | 06-b15-still-good.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261221-shared-finger-beside/`
