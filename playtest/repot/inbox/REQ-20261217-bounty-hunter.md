---
id: REQ-20261217-bounty-hunter
status: open
priority: normal
branch: cursor/bounty-hunter-0933
created: 2026-12-17T07:30:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → Shadow Abyss fight with Bounty Hunter on the wheel
---

# Bounty Hunter + Bounty token

Pool 5 Minion grants a stamped Bounty token on facing Spin; completed Bounties Use to Defeat her or Draw 1.

## What to verify

- Spin onto Bounty Hunter: speech "Here, take care of this for me", she walks a Bounty into the hotbar stamped with another monster's face, titled `Bounty: <Name>`.
- Open Bounty is Unplayable (hatch). Completing a real Defeat of that name flips it to Completed Bounty with a check.
- Bag capture / Catapult eject / Flee of the mark do **not** complete the Bounty.
- Use Completed Bounty while facing a living Bounty Hunter: she says a thanks line and is Defeated.
- Use Completed Bounty elsewhere: Draw 1 Item.
- After she dies, open and completed Bounties stay in hand.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face Bounty Hunter after her On Spin grant | Hotbar shows `Bounty: <Name>` with monster stamp; speech line visible or just cleared | 01-bounty-granted.png |
| 02 | fight | Complete the named Defeat, then face her with Completed Bounty | Completed Bounty usable; icon/text reads Defeat the Bounty Hunter | 02-completed-facing-her.png |
| 03 | fight | Completed Bounty while facing someone else | Card text reads Draw 1 Item | 03-completed-draw.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261217-bounty-hunter/`
