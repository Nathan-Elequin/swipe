---
id: REQ-20261229-blightblade
status: open
priority: normal
branch: cursor/blightblade-ed42
tip_sha: f8bf296074b1444fccab4da9ccd7cb5ded3bedb6
created: 2026-12-29T21:55:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Middle Progress / Continue → fight with Blightblade in hand (cheat/dev add if needed)
---

# Blightblade formula Attack

New Pool 2 Tier 1 Attack item. Hotbar shows live `1 + facing Poison`. Placeholder art until Pixel. Poison must not change on Use.

## What to verify

- Hotbar number is 1 with 0 Poison on the facing Monster, and rises with Poison.
- Inspect equation reads like `(1 + Poison)` (Attack / Poison keywords painted).
- Use hits facing for that total; Poison badge/amount unchanged after the hit.
- With an adjacent Bodyguard, damage redirects but the bonus still uses the aimed Monster's Poison.
- Card leaves the hand after Use (normal Attack discard).
- No Poison apply / tick / clear VFX or SFX on Use.

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | combat | Facing a Monster with Poison 0, Blightblade in hotbar | Face shows Attack 1; placeholder/missing art OK | 01-zero-poison.png |
| 02 | combat | Same fight, facing Monster with Poison ≥ 2 | Face shows 1+Poison; inspect equation shows Poison | 02-poison-bonus.png |
| 03 | combat | After Use on Poisoned facing | Poison amount unchanged; card gone from hand | 03-after-use.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261229-blightblade/`

## Asset paths awaiting Pixel (do not invent)

- Hotbar icon: `assets/dungeon/items/blightblade.png`
- Slash / strike strip stem: `assets/dungeon/fx/items/blightblade_slash` (`ITEM_STRIKE` → `blightblade_slash`)
- SFX cues: `item.use.blightblade` → `item_use_blightblade`; optional `item.hit.blightblade` → `item_hit_blightblade` (venom layer when bonus > 0)
- Never reuse `status.poison_apply` / `status.poison_tick` / `status.poison_clear` for this card
