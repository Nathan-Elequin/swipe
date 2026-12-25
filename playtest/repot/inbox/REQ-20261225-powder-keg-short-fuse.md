---
id: REQ-20261225-powder-keg-short-fuse
status: open
priority: normal
branch: cursor/powder-keg-short-fuse-cd2d
created: 2026-12-25T08:00:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Powder Keg on the wheel (Ashen Crypt / Roster force if needed)
---

# Powder Keg Short Fuse art + Attack-damage chain

Pool 3 Ashen Crypt Minion **Powder Keg** ships with Pixel's art pack (wheel idle/breathe, facing idle, slash Short Fuse cut-in, extra portrait) and Short Fuse: when it takes Attack damage, deal 1 to Neighbors, itself, and you (self-chains until dead; lethal Attack still fires once; Defeat does not).

## What to verify

- Wheel / facing idle loop reads as the powder keg (not a generic barrel duplicate).
- Short Fuse slash cut-in plays when Powder Keg takes Attack damage.
- A hit for 1 on 3 HP chains three blasts; neighbors and the player each take 3.
- Defeat (Boot) does **not** Short Fuse.
- Block soaks the face-hit.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Face Powder Keg, hit for lethal Attack | Short Fuse slash portrait readable; keg at 0; neighbors −1 | 01-short-fuse-lethal.png |
| 02 | fight | Same fight, wheel idle on Powder Keg | Wheel sprite is the powder keg; copper Minion border | 02-wheel-idle.png |
| 03 | fight | Hit Powder Keg for 1 with Block 0 | Three blasts; keg dead; player −3 | 03-self-chain.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261225-powder-keg-short-fuse/`
