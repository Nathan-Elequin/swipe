# Matchup full-run budget math

Dec 30, 2026 — Engine module (`scripts/matchup/matchup_engine.gd`).

## Goal

A **full** matchup run seeds six ranking rows (`S A B C D F`) for one group
(catalog `tier` 1/2/3). Nathan asked for the math on how many forced pairs that
needs. A full sort of `n` cards is unnecessary; the player can drag afterward.

## Information target

Rough target: **about 1.5 comparisons per card** (average appearances in a pair).

Each pair involves two cards, so that target is:

\[
\text{info\_pairs}(n) = \left\lceil \frac{1.5\,n}{2} \right\rceil = \left\lceil 0.75\,n \right\rceil
\]

## Connectivity floor

Every card must be seen at least once, and the comparison graph must be
**connected** (otherwise Elo/Bradley–Terry leaves disconnected components with
no shared scale).

A connected graph on `n` labeled cards needs at least **`n − 1`** edges (a tree).

Average appearances under a tree:

\[
\frac{2(n-1)}{n} \approx 2 \quad (n \gg 1)
\]

So the “1.5 per card” wish sits **below** the connectivity floor for `n ≥ 4`.
We keep the wish as a lower bound and raise to the floor when needed.

## Chosen budget

```text
full_budget(n) =
  0                                   if n < 2
  min( C(n,2), max(n - 1, ceil(0.75 n)) )   otherwise
```

- `max(n−1, ceil(0.75 n))` — connectivity wins for live group sizes; the 1.5
  target only binds for tiny `n` (e.g. `n = 3` wants 3 pairs = the triangle).
- Cap at `C(n,2) = n(n−1)/2` so `n = 2` is a single pair (not a forced rematch).

Implemented as `MatchupEngine.full_budget` (`static func full_budget(n)`).

## Schedule

Adaptive Swiss-style pairing inside the budget:

1. Prefer **bridges** between union–find components while the graph is disconnected.
2. Prefer **under-compared** cards (session games + community `games` when present).
3. Prefer **close Elo** (community `rating` as prior when present).
4. Never repeat a pair; randomize left/right.

After each pick, update Elo (`K = 32`, start `1500`). When the budget is spent,
sort by rating and split into six contiguous rows (remainder goes to the stronger
rows first: S, then A, …).

## Live card counts (playtest/latest catalog filter)

Same rules as the picker, all buckets, excluding `todo` / `hold` / `retired` and
non-mill cards (`BucketRules.counts_for_mill`):

| Kind    | Group (tier) | Rank word   | `n` | `full_budget(n)` | Avg games/card |
|---------|--------------|-------------|----:|-----------------:|---------------:|
| item    | 1            | Common      |  34 |               33 |           1.94 |
| item    | 2            | Uncommon    |  39 |               38 |           1.95 |
| item    | 3            | Rare        |  19 |               18 |           1.89 |
| monster | 1            | Minion      |  35 |               34 |           1.94 |
| monster | 2            | Elite       |  30 |               29 |           1.93 |
| monster | 3            | Boss        |  22 |               21 |           1.91 |

Totals: **92** items, **87** monsters.

## Synthetic-player accuracy

Noisy logistic player: latent strength ~ N(0,1), 

\[
P(A \succ B) = \sigma\big((s_A - s_B) / 0.35\big)
\]

Swiss + Elo + six-row split, **80 trials** per group size (Python mirror of the
schedule; same budget formula).

| Group            | `n` | Budget | Connected | Every card seen | Exact row | Row ±1 | Kendall τ |
|------------------|----:|-------:|----------:|----------------:|----------:|-------:|----------:|
| item Common      |  34 |     33 |      1.00 |            1.00 |     0.317 |  0.707 |     0.140 |
| item Uncommon    |  39 |     38 |      1.00 |            1.00 |     0.318 |  0.700 |     0.143 |
| item Rare        |  19 |     18 |      1.00 |            1.00 |     0.336 |  0.701 |     0.228 |
| monster Minion   |  35 |     34 |      1.00 |            1.00 |     0.323 |  0.715 |     0.160 |
| monster Elite    |  30 |     29 |      1.00 |            1.00 |     0.316 |  0.695 |     0.146 |
| monster Boss     |  22 |     21 |      1.00 |            1.00 |     0.312 |  0.699 |     0.177 |

Reading: a tree-thin seed is **not** a finished ranking. Exact sextile recovery
is ~32% (chance alone ≈ 17%). Landing within one row of the latent truth is
~70%. That matches the product: seed the board, then let the player drag.

### What more pairs buy

If the budget were instead `min(C(n,2), max(n−1, ceil(1.5 n)))` (~3 games/card),
exact-row accuracy rises into the high 30%s and ±1 into the mid/high 70%s (40
trials). We did **not** adopt that: Nathan’s brief was ~1.5/card, and the
connectivity floor already pushes live groups to ~2/card.

## Quick run (separate)

Quick mode is fixed at **10** rounds, random group each round, same info-max
pair score (under-compared + close rating), no repeats, random left/right. It
does not use `full_budget`.
