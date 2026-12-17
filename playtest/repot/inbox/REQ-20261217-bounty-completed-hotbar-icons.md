---
id: REQ-20261217-bounty-completed-hotbar-icons
status: open
priority: normal
branch: cursor/bounty-completed-hotbar-icons-0933
base: playtest/latest
created: 2026-12-17T22:50:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → fight with a Completed Bounty in the hotbar. Face Bounty Hunter, then face any other monster (or select another seat) so the hotbar glyph updates live.
---

# Completed Bounty hotbar Defeat / Draw icons

Cloud ship: Completed Bounty's hotbar icon row no longer shows a checkmark. Facing Bounty Hunter → only the Defeat skull (same as Grandpa's Lantern / Tesla Coil style). Not facing her → only the Draw-1 icon (same glyph Ale Flagon and Grappling Hook use). Open (incomplete) Bounty stays empty of face glyphs. Behavior and Ability/explainer text are unchanged; inspect still shows "Use ✓" (flagged for Nathan).

## What to verify

- Completed Bounty facing Bounty Hunter: hotbar face row is **only** the Defeat skull — no checkmark text, no Draw icon beside it.
- Completed Bounty facing any other monster: hotbar face row is **only** the Draw-1 icon — same look as Ale Flagon / Grappling Hook's draw cell.
- Turning the wheel / changing face updates the glyph live without re-picking the card.
- Open (incomplete) Bounty: still no face glyphs on the icon row (stamp + target art only).
- Using Completed Bounty still Defeats her when facing her, and still Draws 1 when not.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Completed Bounty in hotbar, facing Bounty Hunter | Hotbar face = Defeat skull only | 01-completed-bounty-defeat-skull.png |
| 02 | combat | Same Completed Bounty, face a non-hunter | Hotbar face = Draw-1 icon only | 02-completed-bounty-draw-icon.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-bounty-completed-hotbar-icons/`
