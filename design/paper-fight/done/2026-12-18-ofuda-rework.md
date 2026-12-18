# Paper Fight — Ofuda rework (done)

Locked 2026-12-18.

## Pitch

**Ofuda** (item): Lose 1 HP, then Attack 2 to both Neighbors. Heal 2 if you Defeat an Enemy. Does not Keep. Heal once even if two or more die. Tier 2.

## Locked rulings

1. **0 living Neighbors** — Unplayable / disabled (same gate as Crossbow).
2. **1 living Neighbor** — Playable. Empty / dead seat skipped.
3. **Order at 1 HP** — `_bleed(1)` first. If that kills the player (or runs `_try_potion`), stop before Attack / Heal.
4. **Snapshot** — Remember both living Neighbor monsters at click, then Attack 2 each even if the first death moves seats.
5. **Attack 2** — Flat 2 via `_plan_redirect` + `_deal_atk_at` (Bodyguard, Needleback Thorns, Goblin immunity, Lich Undying, Bounty, Undo freeze on Defeat all apply). No Arrow Head.
6. **Heal 2 once** — If this use Defeats any enemy (including a redirected Bodyguard), Heal 2 once, even if two Neighbors die.
7. **Used up** — Not Keep.
8. **Mill** — Pool 4, Uncommon / Tier 2, Attack, `count: 1`. Fills the Pool 4 T2 Attack hole; no other mill cards moved.

## Ability (exact)

`Lose 1 HP, then Attack 2 to both Neighbors. Heal 2 if you Defeat an Enemy.`

## Ops

`{"kind": "atk_both_neighbors", "n": 2, "bleed": 1, "heal": 2}`
