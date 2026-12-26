---
id: REQ-20261226-f5-pick2-hotbar-log-overlap
status: open
priority: high
branch: fix/f5-pick2-hotbar-log-overlap
created: 2026-12-26T20:00:00Z
created_by: claude-code
viewport: 1680x1040
entry: Fresh save → play the real player path from the title (no dev hooks) → first dungeon fights → clear into a loot Pick-2 → finish the dungeon → Rest Area → cook the soup until it offers a Pick-2
---

# F5 fixes — Pick-2 right way up, two-row item bar, log arrows, Rest Area overlap

Nathan's four live F5 notes (2026-12-26). This request is for **real-player visual QA
through godot-mcp**: fresh save, the real player path, input only through godot-mcp
(clicks and keys), no dev hooks, no staged fights, no save edits. Viewport 1680×1040.
Never show the word "Tier".

## What to verify

- **Pick-2 cards are the right way up** (fight loot pick and the Rest Area soup pick).
  Top of each card: rarity ribbon (`Common` / `Uncommon` / `Rare`), then the item title,
  then the framed item picture. Middle: the icon row and the full rules text. Bottom: the
  **Pick** button, on the card's bottom edge, both cards' buttons on one line. Nothing sits
  under Pick, nothing is clipped, nothing overlaps.
- **Two-row item bar is back.** Two rows of five tall cards under the wheel (not one row
  of ten). Block items are still ice-blue. Rank pips are back on the cards. Keys `1`–`5`
  use the top row; `Shift`+`1`–`5` use the bottom row. Holding `Shift` shows the equation
  inside the card and the bar does not grow.
- **Wheel does not move or resize** through setup, ready, spinning, fighting and between
  fights. Compare stills pixel-for-pixel: the wheel rim must be at the same place and size
  in every one. Please include a fight with a **Sai** in hand across a Spin (its flip used
  to make the bar jump for a moment).
  Note for the reviewer: the wheel is smaller than in the single-row build, because the
  single row had let it grow into the freed space. It should match the two-row build from
  before the single-row change (about 594 px wide at 1680×1040).
- **Combat log**: every entry is collapsed when it appears. An arrow shows only on an entry
  that has hidden rows under it; clicking that entry opens it, clicking again closes it.
  A one-row line and an entry with nothing under it have no arrow and do nothing on click.
  Rows inside an opened entry carry a small dot, not an arrow.
- **Rest Area**: the "Waiting in ..." monster cards sit in the strip of wall above the
  glowing hanging area sign and do not touch it. Check with two cards (the case Nathan
  saw, e.g. Speed Demon second) and, if the run reaches one, an area that shows three
  cards. The sign's chains still pass behind the cards on their way to the ceiling.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | First fight, before the first Spin | Two rows of five; Block items ice-blue; wheel clear of the bar | 01-two-row-ready.png |
| 02 | combat | Same fight, mid-Spin | Wheel rim at the same place and size as 01 | 02-two-row-spinning.png |
| 03 | combat | Same fight, after the Spin | Wheel rim at the same place and size as 01 | 03-two-row-fighting.png |
| 04 | combat | Right after a monster is beaten, before the next Spin | Wheel rim at the same place and size as 01 | 04-two-row-between-fights.png |
| 05 | combat pick-2 | Loot pick open | Ribbon + title + framed picture at the top, rules text in the middle, Pick at the bottom, on both cards | 05-pick2-fight.png |
| 06 | combat log | Log open after a few turns | Every entry collapsed; arrows only on entries with hidden rows | 06-log-collapsed.png |
| 07 | combat log | Click one entry that has an arrow | It opens cleanly inside the log; rows under it show dots, not arrows | 07-log-opened.png |
| 08 | combat log | Click a one-row line | Nothing changes; no arrow on it | 08-log-one-row.png |
| 09 | rest area | Arrive in the Rest Area | "Waiting in ..." cards above the hanging sign, clear of it | 09-rest-waiting-clear.png |
| 10 | rest area pick-2 | Soup offers two items | Same right-way-up cards as 05; Pick at the bottom | 10-pick2-rest.png |

## Pass criteria

- All rows shot at 1680×1040 from a fresh save on the real player path, input only through godot-mcp.
- Each `expect` readable in the PNG without guessing.
- Wheel rim identical in 01–04 (same centre, same size).
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Never show the word "Tier".

## Outbox path

`playtest/repot/outbox/REQ-20261226-f5-pick2-hotbar-log-overlap/`
