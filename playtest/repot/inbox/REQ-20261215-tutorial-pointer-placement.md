---
id: REQ-20261215-tutorial-pointer-placement
status: open
priority: high
branch: playtest/latest
created: 2026-12-15T17:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → cabin / first dungeon lessons that show Nib or tutorial pointers
---

# Tutorial / Nib pointer placement (hand beside target, ring on target)

Cloud ship for systemic pointer bugs: the glove was parking on the top edge of Nib's dialog while the gold ring/arrow landed on the real target (wall map after keys, Verdant lamp, Spin label, New! star). Shared `PointerPlacement` seats the hand with the fingertip on the ring edge, keeps the arrowhead outside the art, dims with a cutout, and hides when the target cannot be resolved.

## What to verify

- Hand never sits on the dialog panel top edge for a targeted Nib/tutorial line.
- Gold ring pads the declared target only (map / lamp / Spin / New! star / hotbar / Move / Take) — not a second object named in the same sentence unless a sequence is defined.
- Arrowhead / shaft stop at the ring edge; nothing drawn over the mountain map art.
- Unresolved / off-page targets hide the pointer instead of a stale dialog-edge park.
- Reduce Motion: no bob, ring still readable.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | tutorial / coach line pointing at Spin | ring around Spin control; hand beside it, fingertip on ring; Spin label readable | 01-spin.png |
| 02 | combat | objective / hearts teach line | ring on objective; hand off the talk bar | 02-objective.png |
| 03 | combat | hotbar / item teach | ring on the card; hand not covering Ability text | 03-hotbar.png |
| 04 | combat | Move arrow teach | ring near Moves count; hand clear of the wheel | 04-move.png |
| 05 | combat | Take teach | ring on Take; hand beside, not on dialog | 05-take.png |
| 06 | combat | New! star lesson | ring ≥48px around the star; hand above / beside, not under the lifted dialog | 06-new-star.png |
| 07 | hall | Verdant first-light lamp line | ring on the lit lamp; hand beside lamp (not on dialog); dialog undimmed | 07-verdant-lamp.png |
| 08 | main | after keys found — continue-mission / five_finds line | ring on wall map with padding; dim cutout; no arrow over mountain art; hand from lower-right / side with room, fingertip on ring; trophy cabinet not ringed | 08-hub-map-keys.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261215-tutorial-pointer-placement/`
