---
id: REQ-20260101-wheel-layout-after-remove
status: open
priority: high
branch: cursor/wheel-center-after-defeat-76ea
created: 2027-01-01T08:50:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Campaign / Verdant Hollow Dungeon 1 (or Logic-QA stage six Monsters, empty deck)
---

# Wheel equal wedges after empty-deck defeat

Empty-deck Defeat (and Smoke leave → Defeat → Spin) must leave N equal slices with the facing Monster centered under the pointer. Cloud ship includes OpenGL proof frames; local Cherry should confirm in F5.

## What to verify

- After a Defeat with an empty Dungeon Deck (no refill), the wheel shows N equal wedges — not the old half-compass / uneven layout.
- Facing Monster sits centered under the pointer before and after the next auto-Spin.
- Smoke Bomb escape then a later empty-deck Defeat still re-spaces correctly.
- Data seats and painted slices stay the same length.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat wheel | six Monsters, empty deck, Smoke leave, Defeat facing with no refill | five equal wedges; no collapse hold; deck badge 0 | 01_after_empty_deck_defeat.png |
| 02 | combat wheel | same run, next auto-Spin | facing Monster centered; still five equal wedges | 02_after_next_spin.png |

## Pass criteria

- All rows shot at 1680×1040.
- Each `expect` readable in the PNG.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20260101-wheel-layout-after-remove/`

## Cloud proof (already attached on the PR)

OpenGL shots (xvfb + `--rendering-driver opengl3`):

- `/opt/cursor/artifacts/01_after_empty_deck_defeat.png`
- `/opt/cursor/artifacts/02_after_next_spin.png`

Also under `design/audit-shots/cursor/` on the branch.
