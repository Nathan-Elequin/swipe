---
id: REQ-20261222-shared-finger-fallback
status: open
priority: high
branch: cursor/shared-finger-fallback-b86e
created: 2026-12-22T00:40:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / tutorial (or windowed key_play_tutorial_bot.gd at 1680x1040)
---

# Shared finger fallback (post-#850)

Follow-up to #850. Hand-card fingers must stay beside their card and must never disappear when every neighbor seat is crowded. Deck finger must stay fully on screen.

## What to verify

- B10.2: highlight on Sai; finger drawn beside Sai (on screen), not missing, not on Goblin.
- B30.2: highlight on Breastplate; finger drawn beside Breastplate, not missing, not on Shark.
- B36.2: finger drawn beside Arrow Head (restored after #850 hid it).
- B11a.1: finger fully on screen beside/below the Dungeon Deck (not clipped by the top edge).
- Do not regress: B26.3 Boot finger; B11aa no stray Goblin tip; B41 Nib clear of Move; B11* deck highlights on screen; B43.2; B15.2 / B17.4 fingers right of card; B20; B12; B21; B31; B34; B23; B29; bot_06; Move text.
- Bot warns on missing finger for teach beats and on finger clipped by the screen edge.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial | B10.2 item:sai | finger beside Sai, on screen, clear of Goblin | 01-b10-sai-finger.png |
| 02 | tutorial | B30.2 item:breastplate | finger beside Breastplate, on screen, clear of Shark | 02-b30-breastplate-finger.png |
| 03 | tutorial | B36.2 item:arrow_head | finger beside Arrow Head, on screen | 03-b36-arrow-head-finger.png |
| 04 | tutorial | B11a.1 continue | deck highlight on screen; finger fully on screen beside/below deck | 04-b11a-deck-finger.png |
| 05 | tutorial | B15.2 item:breastplate | still good: finger to the right of the card | 05-b15-still-good.png |
| 06 | tutorial | B26.3 choice | Boot/Breastplate fingers still beside cards | 06-b26-still-good.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261222-shared-finger-fallback/`
