---
id: REQ-20261215-hydra-refill-bodyguard
status: open
priority: high
branch: playtest/latest
tip_sha: 15a2715a2e04c50502e9d0f2b23e0d788233d9a5
pr: 641
created: 2026-12-15T17:10:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → Challenge fight with Hydra + Bodyguard on the wheel (fresh save, godot-mcp injected input only, no dev hooks)
---

# Hydra Hungry Heads — seat refill + Bodyguard Defeat credit

Cloud ship for two playtest bugs: (1) when Hungry Heads Defeats a Neighbor, the empty `+` seat must refill from the dungeon deck on the same path as a player kill; (2) when Bodyguard takes Hydra's redirected Attack and dies, Hydra gains +1 head and Bodyguard's seat refills.

## What to verify

- Fresh save. Inject input only through godot-mcp. Do not use QA staging, cheat codes, or `_latest` deck rigs.
- Spin onto a fight that has Hydra and at least one living Neighbor. When Hydra Defeats that Neighbor, the wedge must not stay as a black `+` hole — the next dungeon-deck monster seats with the normal draw animation / ordering.
- In a fight with Bodyguard next to Hydra's aim target: Hydra's Attack redirects to Bodyguard; when Bodyguard dies, Hydra's head count / swing pip goes up by 1, and Bodyguard's seat refills from the deck.
- Empty dungeon deck: the defeated seat collapses (no leftover `+` hole), same as a player kill with an empty deck.
- No change to player-facing card text on screen.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Challenge fight; Hydra on wheel; Spin so Hungry Heads Defeats a Neighbor; deck has a next card | After the bite, the Neighbor's seat shows the new monster (not a `+` hole); next-up preview advanced | 01-hydra-neighbor-refill.png |
| 02 | combat | Same run or new; Hydra aims at a unit protected by Bodyguard; Bodyguard dies from the redirect | Bodyguard gone / seat refilled; Hydra shows +1 swing (×N pop or Take count) | 02-hydra-bodyguard-credit.png |
| 03 | combat | Optional: Hydra Defeat with empty dungeon deck | Seat collapses; no permanent `+` hole | 03-hydra-empty-deck.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.
- Input was godot-mcp only on a fresh save (note that in RESULT.md).

## Outbox path

`playtest/repot/outbox/REQ-20261215-hydra-refill-bodyguard/`
