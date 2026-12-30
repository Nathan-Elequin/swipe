# Matchup full-run budget math

Dec 30, 2026 — Engine module (`scripts/matchup/matchup_engine.gd`).
Updated the same day: Nathan clarified **total matchups ≈ 1.5 × n**
(≈ 3 appearances per card), not 1.5 appearances.

## Goal

A **full** matchup run seeds six ranking rows (`S A B C D F`) for one group
(catalog `tier` 1/2/3). A full sort of `n` cards is unnecessary; the player can
drag afterward.

## Information target

Clarified target: **about 1.5 × n total pairs** ⇒ average **3 appearances per card**.

\[
\text{info\_pairs}(n) = \mathrm{round}(1.5\,n)
\]

## Connectivity floor

Every card must be seen, and the comparison graph must be **connected**
(otherwise a global strength model has no shared scale across components).

A connected graph needs at least **`n − 1`** edges. Average appearances under a
tree ≈ 2 — below the 3-appearance target — so for live group sizes the
information target is the binding constraint, not the tree floor.

## Chosen budget

```text
full_budget(n) =
  0                                              if n < 2
  min( C(n,2), max(n - 1, round(1.5 n)) )        otherwise
```

- Default **≈ 1.5n** pairs (see sweep below).
- Still raised to `n − 1` if the rounded target were somehow thinner.
- Cap at `C(n,2)` so tiny pools never request rematches they cannot play.

Implemented as `static func full_budget(n)`.

## Why the first cut scored poorly (τ ≈ 0.15)

The first engine used **bridge-first chaining** (always prefer a new union–find
edge) plus **online Elo** as the final ranking. At a tree-thin budget that is
almost a path of comparisons: online Elo then overweight recent upsets and never
re-solves the whole tournament. Under the same noisy logistic player
(`noise = 0.35`), that stack sits around **Kendall τ ≈ 0.14** at ~n pairs and
only climbs to ~0.32 even at 1.5n.

Replacing the schedule / fit (40 trials, n = 34, budget = 51):

| Stack                         | τ     | Exact row | Row ±1 |
|-------------------------------|------:|----------:|-------:|
| Bridge-first + online Elo     | 0.321 |     0.394 |  0.785 |
| Balanced Swiss + online Elo   | 0.473 |     0.363 |  0.785 |
| Balanced Swiss + Colley-like  | 0.580 |     0.383 |  0.803 |
| Balanced Swiss + BT (L2)      | 0.585 |     0.381 |  0.810 |
| Bridge-first + BT (L2)        | 0.598 |     0.429 |  0.807 |

**Finding:** the end-of-run **regularized Bradley–Terry** refit recovers most of
the missing signal; balanced Swiss keeps degrees even so every card informs the
fit. We ship **Swiss pairing + BT refit** (online Elo is kept only as a mid-run
hint for quick mode / community priors, not as the final row order).

## Schedule + fit (shipped)

1. **Balanced Swiss rounds** of up to `⌊n/2⌋` pairs: standings by wins, pair
   nearby free cards that have not met; while the graph is disconnected, stage
   **bridges first** so connectivity is guaranteed once the budget clears `n−1`.
2. No repeat pairs; randomize left/right.
3. After the last pick, **regularized Bradley–Terry** over all results
   (`L2 = 0.25`, 100 gradient steps) → sort → split into six contiguous rows
   (remainder to the stronger rows first).

## Budget sweep (Swiss + BT, 80 trials, noise = 0.35)

| n  | Mult | Budget | Games/card | Connected | Exact row | Row ±1 | Kendall τ |
|---:|-----:|-------:|-----------:|----------:|----------:|-------:|----------:|
| 20 | 1.0n |     20 |       2.00 |      0.40 |     0.346 |  0.733 |     0.509 |
| 20 | 1.5n |     30 |       3.00 |      1.00 |     0.395 |  0.797 |     0.605 |
| 20 | 2.0n |     40 |       4.00 |      1.00 |     0.445 |  0.839 |     0.672 |
| 20 | 2.5n |     50 |       5.00 |      1.00 |     0.501 |  0.888 |     0.725 |
| 40 | 1.0n |     40 |       2.00 |      0.29 |     0.346 |  0.736 |     0.501 |
| 40 | 1.5n |     60 |       3.00 |      1.00 |     0.412 |  0.822 |     0.605 |
| 40 | 2.0n |     80 |       4.00 |      1.00 |     0.451 |  0.861 |     0.658 |
| 40 | 2.5n |    100 |       5.00 |      1.00 |     0.495 |  0.892 |     0.701 |

**Pick: 1.5n.** At 1.0n the graph is often disconnected. 2.0n / 2.5n still help,
but gains diminish (~+0.05–0.07 τ per +0.5n) while the session gets longer.
1.5n is the first reliably connected point with τ ≈ 0.60 and ±1-row ≈ 0.80 —
enough to seed a board the player can drag.

## Live card counts → budgets

Same filter as the picker, all buckets, excluding `todo` / `hold` / `retired`
and non-mill cards (`BucketRules.counts_for_mill`):

| Kind    | Group (tier) | Rank word   | `n` | `full_budget(n)` | Avg games/card |
|---------|--------------|-------------|----:|-----------------:|---------------:|
| item    | 1            | Common      |  34 |               51 |           3.00 |
| item    | 2            | Uncommon    |  39 |               59 |           3.03 |
| item    | 3            | Rare        |  19 |               29 |           3.05 |
| monster | 1            | Minion      |  35 |               53 |           3.03 |
| monster | 2            | Elite       |  30 |               45 |           3.00 |
| monster | 3            | Boss        |  22 |               33 |           3.00 |

Totals: **92** items, **87** monsters.

## Quick run (separate)

Quick mode stays fixed at **10** rounds, random group each round, info-max pair
score (under-compared + close rating), no repeats, random left/right. It does
not use `full_budget`.

## Close wins (soft outcomes)

Holding **Shift** records a **Close win**: the winner only just edged out the
loser. Optional Pick field `close: true` (missing = false).

In the Bradley–Terry fit (engine end-of-run and Worker community ratings) a
close win counts as outcome **0.75** for the winner and **0.25** for the loser
instead of 1.0 / 0.0. Mid-run online Elo uses the same soft target so pairing
stays consistent. **Win and game counts stay integers** — a close pick still
adds one win for the winner and one game for each side.
