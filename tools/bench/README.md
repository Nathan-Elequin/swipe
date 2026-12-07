# tools/bench — headless turn benchmark

Plays scripted turns with no window and logs how long each frame took and how many
nodes are alive. Use it for before/after numbers on perf PRs.

## Run

From the repo root (Git Bash on Cherry, or Linux):

```bash
./tools/bench/run_bench.sh before          # label is the output folder name
BENCH_TURNS=20 ./tools/bench/run_bench.sh after
GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64 ./tools/bench/run_bench.sh ci
```

It finds Godot 4.7.2 at the Cherry path from `tests/README.md` or on `PATH`; set
`GODOT` to override. The game's save folder (`user://`) is pointed at a throwaway
temp folder, so a bench run never reads or writes a real save.

Output goes to `build/bench/<label>/` (git-ignored):

| File | What |
|---|---|
| `summary.json` | Per-action medians, worst frames, refresh counts, node growth per turn, top 3 hot actions |
| `actions.csv` | One row per action: wall ms, frames, worst frame, node delta, full/light `_refresh` passes, phase before/after, hang flag |
| `frames.csv` | One row per frame: time, frame ms, node count, running full/light refresh totals, turn, action tag |
| `log.txt` | Raw Godot output (`BENCH_*` lines are the summary) |

The script prints `BENCH_OK` once every file is written. Godot 4.7.2 sometimes
segfaults while tearing down after that; `run_bench.sh` treats `BENCH_OK` as success.

## What one turn does

1. `main.qa_staging_fight` with six seats (goblin, ogre, bandit, dire wolf, skeleton,
   wizard), the face rotating each turn, and the combat log open.
2. Uses up to 3 hotbar items, rotating through Arrow Head, Sai, Shield, Spiked Flail,
   Sledgehammer, Breastplate (none of them open a picker). Tag `item_use`. If the item
   kills the face, the auto-Spin and next landing run inside the same action, so
   those rows run several seconds.
3. One monster callout slash on the face (`_announce_slice`). Tag `slash`.
4. Take (`_on_done`), then waits until the fight settles. A kill is followed by the
   auto-Spin and the next monster landing, so this tag includes the Spin. Tag `take`.
5. Opens Grandpa's Map read-only (the peek path, without pausing the tree), idles
   90 frames, closes it. Tag `map_idle`.

The log is never cleared between turns, the same as a real run, so log growth shows
up in `BENCH_NODES ... log_nodes_end`.

Env knobs: `BENCH_TURNS` (12), `BENCH_ITEMS` (3), `BENCH_MAP_FRAMES` (90),
`BENCH_SEED` (1), `BENCH_OUT`, `BENCH_LABEL`.

## Reading the numbers

- Headless Godot uses a dummy renderer. These are **CPU-side** costs (GDScript,
  layout, node churn), not WebGL draw cost. The itch web build is slower in absolute
  terms. Compare runs on the same machine, never across machines.
- `frame_ms` is the wall time between frames. The worst frames are what you feel as a
  hitch. `over_budget_ms` adds up how far each frame went past 16.7 ms (60 fps), per
  action tag. `BENCH_HOT` ranks tags by that total.
- `refresh_full` counts full `main._refresh()` passes (wheel, hotbar, tray, buttons,
  log panel). `refresh_light` counts the hearts/BLK/buttons-only pass that runs while
  a slash or item resolve holds the full one back (SPI-4). The counters are three
  `bench_refresh_*` ints on `main.gd` and have no effect on play.
- Animations run on real time, so `wall_ms` for a Take is mostly tween/timer waits,
  not CPU.

## Older probe

`scripts/dev/perf_probe.gd` is the earlier hover/use/Take probe. On the 2026-12-02 tip
it stalls on its first item use because the boot cabin leaves `SceneTree.paused` on
and the probe never clears it. This bench clears it after staging each fight.
