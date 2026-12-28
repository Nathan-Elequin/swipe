---
id: REQ-20261228-laws-of-the-wheel
status: open
priority: normal
branch: cursor/laws-of-the-wheel-5694
tip_sha: 51927add47c6d46b0735b291680ceb10be35c85e
created: 2026-12-28T12:55:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / fight → click "?" beside Log
---

# 3 Laws of the Wheel in the ? rules drawer

Adds a tiny three-bullet "3 Laws of the Wheel" reference card at the top of The basics tab in the existing ? rules drawer. No popup. Ctrl+F9 ends with a stop that opens this drawer.

## What to verify

- "?" opens the right-side rules drawer on The basics.
- A compact Laws capsule sits at the top (above the numbered basics), titled **3 Laws of the Wheel**.
- Three bullets read: (1) All On Spin effects finish before any bonus Spin. (2) Full Block = Defeat. (3) Lose HP bypasses Block.
- Keywords tab hides the Laws capsule; returning to The basics shows it again.
- At a smaller window (or resized drawer view), the Laws card stays readable and inside the drawer (scroll if needed — no popup).
- No Tier / ATK / enemy wording on the card.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Stage any fight; press "?" | Laws card visible at top of The basics with the three bullets | 01-laws-basics.png |
| 02 | fight | Same drawer; switch to Keywords | Laws card gone; keyword list as before | 02-laws-keywords-hidden.png |

## Pass criteria

- Both shots at 1680×1040 (or note if viewport differs).
- Laws title and three lines readable without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261228-laws-of-the-wheel/`
