---
id: REQ-20261218-barkeep-choice-ui
status: open
priority: normal
branch: cursor/barkeep-choice-ui-cfd2
created: 2026-12-18T21:40:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Dev Test (or Middle Progress) → seat Barkeep between two living monsters with items in hand → Spin onto Barkeep
---

# Barkeep toast choice UI matches Hired Hand

Cloud refactor: Barkeep's "A Toast!" drink pick uses the same Hired Hand bribe CHOICE / toss-pick hotbar language (cyan double-ring, dim non-picks, soft wheel dim). Heal 3 / Poison 3 labels, drink icons, toast/splash FX, and mechanics stay the same — no green Merchant plates.

## What to verify

- Spinning onto Barkeep still opens speech/cue plus Heal 3 and Poison 3 tiles.
- Those tiles glow like Hired Hand pay choices (CHOICE cyan), not green Merchant plates.
- Other hand items stay dim / not toss-pick targets; wheel soft-dims without shifting or resizing.
- Heal and Poison still resolve for player + living Neighbors; drinks clear after pick.
- Quiet Bell / silenced Barkeep still skips the prompt.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Barkeep facing after Spin, toast open, hand has other items | cyan CHOICE glow on Heal 3 / Poison 3; soft wheel dim; no green plates | 01-toast-choice-ui.png |
| 02 | fight | same fight after Heal pick | drinks gone; splash / heal resolved | 02-after-heal.png |

## Pass criteria

- Shots at 1680×1040.
- Choice UI readable as Hired Hand–consistent without guessing.
- `RESULT.md` marks each id pass/fail.

## Outbox path

`playtest/repot/outbox/REQ-20261218-barkeep-choice-ui/`
