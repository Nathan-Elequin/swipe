---
id: REQ-20261226-poison-vfx-sfx-suite
status: open
priority: high
tip_sha: 65d91273d
branch: cursor/poison-vfx-sfx-suite-4010
created: 2026-12-26T03:45:00Z
created_by: cloud-agent
viewport: 1680x1040
entry: F5 playtest hub → Brand New / Middle Progress → fight with Poison tools (Poison Flask, Miasma, Venom Veins, Kiss of Death) and Poison monsters (Plague Doctor / Fungal Colony / Poison Frog)
---

# Poison animation + SFX suite

Full Poison apply/tick/clear VFX + dedicated SFX cues. Existing seat/hub Poison indicator (drip badge, bob, "Next Spin: −N HP" caption, green heart preview) must look unchanged.

## What to verify

- Monster Poison apply: traveling green droplet from source (item card / attacking seat) into the seat badge, ending in a green splat + badge pop. Stacking an already-poisoned monster shows a rising green `+N` and a punchier pop.
- Player Poison apply: matching travel into the hub Poison badge + crisp hub badge gain pop (not a silent number change).
- Spread applies (Miasma, Plague Doctor Outbreak, Fungal Colony Spore): visible green toxic mist / wave across affected seats — not only isolated tiny badge pops.
- SFX: distinct `status.poison_apply` (splat/hiss), `status.poison_tick` on BOTH monster and player ticks, `status.poison_clear` on clear. Legacy `status.poison` still resolves.
- Lethal Poison: toxic green death burst right before the normal Defeat poof (monster) / before player-down (player).
- Clear: soft green dissipate puff when Poison leaves a seat or the hub (not a bare shrink).
- Venom Veins On Spin plays Poison apply SFX (no silent miss).
- Love Potion heart blossom plays `heal.gain` (not Poison).
- Wheel spin timing and size unchanged (1.56s cubic in-out).

## Screenshots required

| id | room | setup | expect | filename |
|----|------|-------|--------|----------|
| 01 | fight | Poison Flask Mark on a living monster | travel droplet arcs into seat; splat + badge pop; number on drip badge | 01-monster-apply-travel.png |
| 02 | fight | second Poison on already-poisoned seat | rising green `+N` and punchier badge pop | 02-monster-stack-plus.png |
| 03 | fight | Plague Doctor / Poison Frog gives player Poison | droplet flies into hub badge; hub badge pops; caption still readable | 03-player-hub-apply.png |
| 04 | fight | Miasma used with 3+ living monsters | green mist/wave across seats; all badges gain | 04-miasma-spread-wave.png |
| 05 | fight | facing monster with Poison ticks on Spin | burst + `−N` fly; tick SFX audible; if lethal, green death burst before Defeat poof | 05-monster-tick-lethal.png |
| 06 | fight | player Poison ticks to 0 HP (or near) | hub burst; if lethal, toxic pulse before down | 06-player-tick-lethal.png |
| 07 | fight | Poison clears after tick (non-lethal) | soft green dissipate puff on seat | 07-poison-clear-puff.png |

## Pass criteria

- All rows shot at 1680×1040 (or note if viewport differs).
- Existing Poison indicator (drip frames, bob, hub caption, green heart preview) still present and unaltered in look.
- Each `expect` readable in the PNG without guessing.
- `RESULT.md` marks each id pass/fail with one line of evidence.

## Outbox path

`playtest/repot/outbox/REQ-20261226-poison-vfx-sfx-suite/`
