---
id: REQ-20261225-bookworm-paper-cut
status: open
priority: normal
branch: cursor/bookworm-pool3-elite-7c36
created: 2026-12-25T08:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Bookworm on the wheel (Ashen Crypt / Roster force if needed)
---

# Bookworm Paper Cut art + Discard HP loss

Pool 3 Ashen Crypt Elite **Bookworm** ships with Pixel's art pack (wheel idle/breathe, facing idle, slash Paper Cut cut-in, extra portrait) and Paper Cut: every Item Discard deals 1 HP to every living non-Silenced Bookworm anywhere on the wheel.

## What to verify

- Wheel / facing idle loop reads as Bookworm (not a reused sprite).
- Discarding an Item while facing Bookworm plays Paper Cut feedback and drops HP by 1.
- Discarding while Bookworm is off-facing still drops that seat's HP by 1.
- Multiple Discards stack (−1 each); Silence blocks; Undo restores HP.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face Bookworm at 12 HP, Discard one Item | Paper Cut slash readable; Bookworm HP 11 | 01-paper-cut-facing.png |
| 02 | fight | Bookworm off-facing on the wheel, Discard one Item | Off-facing Bookworm HP drops by 1 | 02-paper-cut-off-facing.png |
| 03 | fight | Wheel idle on Bookworm | Wheel sprite is Bookworm; Elite border | 03-wheel-idle.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-bookworm-paper-cut/`
