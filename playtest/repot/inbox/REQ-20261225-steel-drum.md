---
id: REQ-20261225-steel-drum
status: needs_fix
priority: normal
branch: cursor/steel-drum-e7ca
tip_sha: 7f914f53
created: 2026-12-25T23:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New or Middle Progress → enter a fight with Block and Neighbors, Steel Drum in hand
---

# Steel Drum item — combat VFX / art

Cloud ship of the new Pool 3 Uncommon Attack item `steel_drum` (Steel Drum). Art PNG, Block-to-Neighbor Attack rules, mallet→Block shatter→blue shard flight VFX, and steel-pan SFX are on this branch. Cloud cannot F5; local Cursor should shoot the combat surface.

## What to verify

- Steel Drum card art reads as a steel drum (not a placeholder or reused sprite).
- With Block > 0 and at least one living Neighbor, the card is playable; at 0 Block or a solo monster it is greyed out.
- On use: mallet strikes the Take-button Block pip, Block clears, blue shards fly to both Neighbors (not the facing enemy).
- Facing monster HP is unchanged; Neighbors lose HP equal to the Block you had.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Fight with 3+ monsters, Block ≥ 3, Steel Drum in hand (hover/inspect) | Card art + Ability "Lose all Block. Deal that much Attack to both Neighbors." | 01-steel-drum-inspect.png |
| 02 | combat | Same fight, after clicking Steel Drum | Block pip cracked/empty; Neighbors took damage; facing untouched | 02-steel-drum-after.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-steel-drum/`
