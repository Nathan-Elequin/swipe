# Dec 31 → tip reversion audit

Tip audited: `b1fdc87d` (`playtest/latest`). Restore branch: `cursor/restore-dec31-reversions-dede`.

## What happened

Two “preserve Nathan’s local Cherry edits” waves (Dec 29 `#1059` / `efe6e05fa`, then Dec 31 `6789fe379`…`082505f2`) and tip-smoke `#1094` (`2374d61a1` / merge `b1fdc87d`) mixed **real new designs**, **local WIP**, and **stale-test fixes**. Catalog Ability/defined often stayed newest while runtime or board text drifted the other way.

## Reversion list

| What | Culprit commit | Intended? | Action |
|---|---|---|---|
| Fairweather runtime → Heal-1 grow / Lose-HP half disabled | `efe6e05fa` (Dec 29 preserve) | **No** — newest locked Ability (2026-12-31) is Spin +2 / Lose HP −3 | Tip-smoke restored runtime. This PR: sync catalog `flow`, harden Spin growth so stats always bump |
| Fairweather catalog `flow` still Heal-1 after Ability lock | left stale through Hex lock `7a3a7c4a7` + tip-smoke | **No** | Restored `flow` to match Ability/defined/board |
| Powder Keg Attack-damage Short Fuse → On Spin −1 HP + facing extra Attacks | `efe6e05fa`; tip-smoke then forced board Ability to match | **No** — board kept Attack-damage until tip-smoke; `defined`/`flow` still Attack-damage | Restored Ability/explainer/stats + Attack-damage runtime; removed On-Spin path |
| Story caption bar trim `28` → `−44` (clips multi-line) | tip-smoke `2374d61a1` (`cabin_kit.gd`) | **No** — Dec 24 audit batch 3 fixed this; tip-smoke matched a stale layout test | Restored `STORY_BAR_TRIM := 28.0` |
| Freeze Ray board `pool` 2 → 3 | tip-smoke `2374d61a1` | **No** — Freeze Ray rework `76a870ddc` left pool 2 in catalog+board | Restored board pool to 2 |
| Cabin return / Rope Exit Sprout scale 2.0 (128px) after hub moved to ~137px | incomplete after `#1081`; victory-seal handoff made the shrink obvious | **No** | Rope Exit + clear-parade land scale = `HUB_SPROUT_SCALE` (2.145); cabin exterior walk prefers `sprout_side_run` |
| Fairweather Ability text / On-Lose-HP half (player-facing) | tip-smoke restored | **Yes** (restore) | Kept |
| Phoenix Egg clear / delve hole wait | tip-smoke | **Yes** (bugfix) | Kept |
| mill_filter → `scripts/tools` | tip-smoke | **Yes** (export/preload) | Kept |
| Freeze Ray / Warhorn gold-box rework | `76a870ddc` | **Yes** | Kept |
| Junkie Cheap Habit rework | `b50c90ea1` | **Yes** | Kept |
| Stalemate “broke the game” ending | `#1089` | **Yes** | Kept |
| Double-defeat refill | `#1087` | **Yes** | Kept |
| Oligarch Wealth Tax hatch | related Dec 31 commits | **Yes** | Kept |
| Victory seal wheel exit | `#1091` | **Yes** (new feature) | Kept |
| Stone-slam intro | `#1086` | **Yes** | Kept |
| Heavy wood passes `#1082–#1084` | wood FX iteration | **Yes** (later passes replace earlier) | Kept |
| Hub Sprout size through clear fold `#1081` | size fix | **Yes** | Kept; finished the Rope Exit scale match |
| Heirloom Trunk / Spotlight unlock `#1093` | restore | **Yes** | Kept |
| Will-order: `love_potion` / `recycler` / `shrapnel_gun` moved off numbered pairs into bank | tip-smoke | **Ambiguous** | Needs Nathan |
| `tithe_lantern` rarity `starter` → `unique` | tip-smoke | **Ambiguous** (likely correct; not a starter-hand card) | Needs Nathan |
| Rubber Vest / Crystal Warden tiny Ability wording tweaks in tip-smoke | tip-smoke | **Ambiguous** (Atk capitalization / “permanently”) | Left; not reverted |
| Catalog vs board Ability mismatches (fungal_colony, martyr, clockwork_knight, mirror_shard, chakram, exhaustion, …) | mixed preserve/editor drift | **Ambiguous** | Needs Nathan (not auto-restored) |

## Restored in this PR

1. Fairweather — catalog `flow`; Spin always bumps live HP/max/Attack; Lose-HP half already live at tip.
2. Powder Keg — Attack-damage Short Fuse Ability/explainer/stats/`defined`/`flow` + runtime; selftest + card-expectation updated to follow newest design.
3. Story bar trim `28.0`.
4. Freeze Ray board pool `2`.
5. Sprout run-home — side-run for cabin exterior walk; Rope Exit / clear-parade land scale matches hub.

## Needs Nathan — answered 2027-01-01

1. **Will-order** — restored `love_potion` / `recycler` / `shrapnel_gun` to packets `n` 89 / 91 / 93 (`monster: ""`), removed from bank (pre–tip-smoke `2374d61a1`). `will_rules_selftest` now skips incomplete packets (blank monster/item) so the test follows that numbered-seat design instead of forcing tip-smoke’s bank move.
2. **`tithe_lantern` rarity** — kept `unique` (no change).
3. **Catalog vs board Ability** — newest intentional design edit wins (Nathan Save / preserve of local edits / design PR). Tip-smoke test-shaped edits ignored. Per-card table:

| Card | Chosen Ability (summary) | Newest intentional commit | Date | Winner side |
|---|---|---|---|---|
| fungal_colony | On Spin apply **2** Poison to Neighbors; Poison death → exact Copy of me | `efe6e05faa` Preserve Nathan's local Cherry edits (#1059) | 2026-12-29 | catalog → board |
| martyr | Lose HP → die; **When I am Defeated**, Neighbors gain remaining HP | `efe6e05faa` Preserve (#1059); `locked_at` 2026-12-29 | 2026-12-29 | catalog → board |
| clockwork_knight | Defeated: raise Neighbors' HP and Attack until equal | `efe6e05faa` Preserve (#1059); `locked_at` 2026-12-29 | 2026-12-29 | catalog → board |
| oligarch | Enter: swap 2 up; **only Use highest-Rarity** (Freeze On-Spin retired) | `efe6e05faa` Preserve (#1059); runtime already retired Freeze tax | 2026-12-29 | catalog → board |
| mirror_shard | Block = **highest** Block gained this dungeon | `efe6e05faa` Preserve (#1059); runtime `peak_blk_gain` | 2026-12-29 | catalog → board |
| chakram | Block = Attack damage dealt since last Spin | `efe6e05faa` Preserve (#1059); `locked_at` 2026-12-29 | 2026-12-29 | catalog → board |
| exhaustion | Gain 1 Move, Lose **1** HP, Keep | `efe6e05faa` Preserve (#1059); runtime `_bleed(1)` | 2026-12-29 | catalog → board |
| flare_gun | Select any Monster; Flee/Spin onto them; **Draw 1 Item** | `efe6e05faa` Preserve (#1059); flow/defined updated to any Monster + Draw | 2026-12-29 | catalog → board |

No card had two equally-new conflicting Nathan edits.

## Verify

- `godot --headless --path . --script res://scripts/dev/fairweather_selftest.gd`
- `godot --headless --path . --script res://scripts/dev/powder_keg_selftest.gd`
- `xvfb-run -a godot --path . --rendering-driver opengl3 --script res://scripts/dev/dec31_reversion_verify.gd`
  - artifacts under `design/audit-shots/cursor/dec31_reversion/`
