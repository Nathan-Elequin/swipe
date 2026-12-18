---
id: REQ-20261218-cube-leap-entrance
status: open
priority: normal
tip_sha: c4cdf17b
branch: playtest/latest
created: 2026-12-18T21:50:00Z
created_by: cursor-cloud
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → delve with Gelatinous Cube on the starting wheel (or in the dungeon deck)
---

# Gelatinous Cube leap entrance

Phantom-style slash portrait, then a high leap from the wheel seat (or dungeon deck pile) into the hotbar with a thud and a short speech bubble.

## What to verify

- When Gelatinous Cube is on the **starting wheel**, Enter plays a slash portrait cut-in, then the Cube leaps high and slams into its hotbar curse card.
- When Gelatinous Cube is **drawn from the dungeon deck**, the same sequence runs with the leap starting from the deck pile.
- On impact: hotbar card appears with a squash thud, brief shake, slime ring, and layered gulp/impact SFX.
- Speech bubble above the Cube hotbar card says a cozy / hungry quip, then clears cleanly (no stuck bubble or leap sprite after Undo / Spin / leave).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | delve | Cube on starting wheel at Enter | slash portrait cut-in visible (or just after), leap arc toward hotbar | 01-wheel-slash-or-leap.png |
| 02 | delve | same run, after land | Cube curse seated in hotbar; speech bubble above it; no orphan leap sprite | 02-hotbar-land-speech.png |
| 03 | delve | Cube drawn from dungeon deck into a hole | leap originates near deck pile / lands in hotbar | 03-deck-leap.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261218-cube-leap-entrance/`
