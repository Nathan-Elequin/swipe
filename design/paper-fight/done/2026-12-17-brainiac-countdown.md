# Paper Fight — Brainiac Countdown (done)

Answers locked 2026-12-17 (Nathan):

1. Per-card Abacus `abacus_step` starts at 1; each instance advances independently on item use.
2. Highest-Block = hotbar Block faces via `_atk_blk_item_value` (not Bag contents); 0 = quiet no chip.
3. On-Spin uses `_chip_hp` (direct HP loss). Lethal → `_begin_slay` + Bounty credit; skip Take Attack.
4. Silence skips enter gift and Spin loss.
5. Full hand = Oligarch over-cap discard path.
6. Enter speech holds through gift + readable beat (Oligarch fixed the same way).
7. Call name Countdown is display-only (not a keyword-defs row).
8. Pool 5 Elite additive; Pixel art + SFX wired 2026-12-17 (`flags.art=true`).

Shipped on `cursor/brainiac-countdown-c246`.
