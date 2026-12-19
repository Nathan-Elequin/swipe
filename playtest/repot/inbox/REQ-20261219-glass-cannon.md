---
id: REQ-20261219-glass-cannon
status: open
priority: normal
branch: playtest/latest
created: 2026-12-19T04:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New or Middle Progress → fight with Glass Cannon in hand (dev grant / draft Pool 1 Rare)
---

# Glass Cannon + shards art / shatter VFX

Cloud ship of Glass Cannon (`glass_cannon`) and token shards (`big_shard`, `medium_shard`, `small_shard`) with Pixel's staged icons, 6-frame shatter FX, and split/break SFX. Local Cherry must verify in-game.

## What to verify

- Glass Cannon icon reads as a pale glass barrel on a wooden carriage (not a placeholder).
- Big / Medium / Small Shard icons step down in size and share the glass palette.
- On real HP loss (not full Block), shatter VFX plays on the card and it morphs into two next-size shards (or Small breaks / discards).
- Split uses `glass_cannon_split` SFX; Small break uses `glass_cannon_break`.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Grant Glass Cannon; open a fight; show hotbar card | Glass Cannon icon readable on hotbar | 01-glass-cannon-hotbar.png |
| 02 | combat | Take 1 HP loss with Glass Cannon in hand | Two Big Shards in hotbar; shatter readable if still on screen | 02-split-to-big.png |
| 03 | combat | Continue splits to Small Shard in hand | Small Shard icon readable | 03-small-shard.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261219-glass-cannon/`
