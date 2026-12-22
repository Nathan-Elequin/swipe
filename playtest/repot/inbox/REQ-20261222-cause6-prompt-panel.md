---
id: REQ-20261222-cause6-prompt-panel
status: open
priority: high
tip_sha: 654dfbf4d
branch: cursor/cause6-prompt-panel-clearance-4e04
created: 2026-12-22T03:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New (commitment picker) and Brand New intro road choice
---

# Cause 6 — notice clearance + road prompt panel

Play-data notice on the commitment picker no longer crosses Pick buttons; the road tutorial question sits on a parchment panel.

## What to verify

- On the New Game commitment picker, the line about anonymous play data sits **below** the three cards / Pick buttons with clear air — never drawn across the middle or right Pick buttons.
- On the intro road Yes/Skip choice (`Go through the tutorial with Nib?`), the question sits inside a solid parchment/dialog panel so enemy labels and road art cannot show through the words.
- Bottom-left F2 note hint is unchanged.
- Yes / Skip planks still work.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | commitment picker | F5 → Brand New until the three goal cards appear | Play-data notice is under the cards; Pick buttons fully clear of that text | 01-picker-notice.png |
| 02 | road choice | Brand New intro through ambush to Yes/Skip | Question text is on an opaque panel; no background labels bleeding through the words | 02-road-choice-panel.png |

## Pass criteria

- Both shots at 1680×1040.
- Notice has zero overlap with any Pick button or card face.
- Road prompt panel fully encloses the question label.

## Outbox path

`playtest/repot/outbox/REQ-20261222-cause6-prompt-panel/`
