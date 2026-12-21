---
id: REQ-20261221-shared-placement-anchor
status: open
priority: high
branch: cursor/shared-placement-anchor-b86e
created: 2026-12-21T23:15:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / tutorial (or windowed key_play_tutorial_bot.gd at 1680x1040)
---

# Shared placement anchor fix (post-#847)

Follow-up to #847. Highlights must stay on the taught element (shrink/clip, never relocate). Hotbar is a finger avoid only. Finger-overlap warnings only fire for text/labels/chips/cards/Nib.

## What to verify

- B11 / B11a / B11aa: deck highlight fully on screen (top gold edge visible); finger beside deck, clear of Tab Read.
- B10.2 / B15.2 / B17.4 / B30.2: highlight hugs the hand card (Sai / Breastplate), not the wheel slot or Take area above it.
- B20.2: highlight on Spiked Flail (not empty space left of it).
- B26.3: no extra Boot-only box from hotbar hug; choice rings stay on the intended cards/Take.
- B31.1: Fangs card only — not one tall box spanning Shark panel + Fangs.
- B36.2: highlight on Arrow Head, not empty wheel above it.
- B34.1: finger clear of Nib's talk box.
- B12.3 / B21.2: draft Shield / Fangs — no shaft across card art; highlight not clipped at the top edge.
- B43.2: Take ring above the hand; finger beside Take, not on Breastplate.
- Kept: B23.1 Goblin hug; B29 ask/read; bot_06 no long leader; stray tips hidden; Move text on B40/B41 readable.
- Bot: "finger overlaps highlight/label" no longer fires for the finger kissing its own ring.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | tutorial | B11a.1 continue | deck box on screen (top edge visible); finger clear of Read | 01-b11a-deck.png |
| 02 | tutorial | B10.2 item:sai | gold box on Sai card, not wheel Safe/Take | 02-b10-sai.png |
| 03 | tutorial | B17.4 ask | gold box on Breastplate card; finger on Breastplate | 03-b17-breastplate.png |
| 04 | tutorial | B31.1 item:fangs | gold box hugs Fangs only (not Shark panel) | 04-b31-fangs.png |
| 05 | tutorial | B43.2 done | Take above hand; finger beside Take, clear of Breastplate | 05-b43-take.png |
| 06 | tutorial | B12.3 draft:shield | Shield box on screen; no shaft across Shield art | 06-b12-shield.png |
| 07 | tutorial | B36.2 item:arrow_head | box on Arrow Head, not empty wheel | 07-b36-arrow.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each expect readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261221-shared-placement-anchor/`
