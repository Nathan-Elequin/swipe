---
id: REQ-20261221-tutorial-visual-repair
status: open
priority: high
branch: cursor/tutorial-visual-repair-d792
created: 2026-12-21T20:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → How to Play (full tutorial). Prefer scripts/dev/key_play_tutorial_bot.gd with a shot folder when a windowed Godot is available.
---

# Tutorial visual repair (Nib fit, gold rings, finger, ATK)

Cloud ship for Annie's tutorial clutter report: yellow rings overlapping Nib / banners, Nib lines looking cut off, finger on empty space, Sai missing on B10.2, draft knife showing ATK, Fangs read stacking plates.

## What to verify

- Nib's finished line is fully visible inside the parchment (no mid-word clip, no shaved ascenders).
- Gold rings do not cut through Nib's talk box or the top-right goal banner on wheel / move / deck teaches.
- Finger / dashed shaft land on the teach target (card, Move arc, draft Shield, slice) — not empty space under the wheel or through Nib.
- B10.2: Sai is in the hand and clickable.
- B12.3 draft Throwing Knife shows "Attack", never "ATK".
- B29 Fangs read: one clear plate teach (not plate + card + keyword tips all gold-ringed).
- B44: no gold ring / finger while Nib says the Harpies line ("don't highlight anything").

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | tut B10.2 item:sai | Sai in hand; ring on Sai; full Nib line | 01-b10-sai.png |
| 02 | combat | tut B11.1 after Sai | deck/slice ring only; Nib box clear of gold frame; full "Dungeon Deck" line | 02-b11-deck.png |
| 03 | combat | tut B12.3 draft Shield | finger on Shield card; knife text uses Attack | 03-b12-draft.png |
| 04 | combat | tut B23.2 hover monster | slice ring (not whole wheel); Nib fully readable | 04-b23-hover.png |
| 05 | combat | tut B29 Fangs read | one plate teach; explainer has no "Take Attack" / no ATK | 05-b29-fangs.png |
| 06 | combat | tut B40.3 / B41.1 Move | Move arcs ringed; Nib not bisected; full Move lines | 06-b40-move.png |
| 07 | combat | tut B44.1 | talk only — no gold ring, no floating finger | 07-b44-no-hl.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261221-tutorial-visual-repair/`
