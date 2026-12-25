# Tests (tip smoke)

Spinheritance has **no GUT / gdUnit4** addons yet. Headless checks are thin `SceneTree` scripts under `scripts/dev/*_selftest.gd` and `tools/qa/*.gd`, run with Godot **4.7.2** (matches `project.godot` `config/features`).

## The one command

```bash
./tools/qa/run_tip_smoke.sh
```

It is what CI runs on every PR and push to `playtest/latest`. In order:

1. **Import**, retried (the 4.7.2 importer has a known late crash).
2. **Load gate.** `tools/qa/parse_gate.gd` loads every script that ships (everything under `scripts/` except `scripts/dev/`, plus `addons/`), then the main scene boots for a few seconds. A script that does not parse, or a script error while starting, stops the run here with the error. This is the "F5 will not load" class of break.
3. **Every self-test**, to the end. The curated list runs first, then every other `scripts/dev/*selftest*.gd` on disk. A new self-test needs no wiring: drop the file in and it runs. One failure no longer hides the rest.
4. **Banned words** in text players read (`tools/qa/check_banned_words.py`, see below).
5. **Web loading page** (`tools/qa/check_web_shell.py`, see below), **card data**, and the **devlog tool** (`tools/devlog/test_make_devlog.py`, see below).
5. **One summary** listing everything that failed. Exit `1` if anything failed that is not in `tools/qa/smoke_known_failing.txt`.

Logs for each check are in `build/smoke/<name>.log` (uploaded as a CI artifact).

`tools/qa/smoke_known_failing.txt` lists checks that were already red when the full list was switched on (2026-12-13). They still run and are reported as `known`, but do not fail the run. The list may only shrink: fix the test, delete its line. A listed test that starts passing is reported as `fixed` so the line gets removed.

Useful knobs: `SMOKE_ONLY='sling|undo'` runs only checks whose name matches that pattern (`SMOKE_ONLY=load_gate` for just the gate). `SMOKE_SKIP_IMPORT=1` skips the import when the cache is already there. `SMOKE_CHECK_SEC` (300) caps one check.

**Save safety.** The script points the game's save folder at a throwaway temp folder for everything it starts. Running a self-test by hand with plain `godot --script ...` writes to your real save.

**Tests that write into the repo.** A few self-tests rewrite tracked files (for example `data/keyword-defs.json`). The summary ends with a note listing any file a test changed; review or discard those before committing.

## Banned words

```bash
python3 tools/qa/check_banned_words.py           # exit 1 on a new hit
python3 tools/qa/check_banned_words.py --list    # every hit, old ones included
python3 tools/qa/check_banned_words.py --update  # shrink the baseline after a cleanup
```

Fails when text a player can read gains a retired word: the old "stolen items" word for monsters, Tier / Weak / Tough / Deadly as rank words, the old mode names, or "Swipe" as the game's name. It reads `data/player-copy.json`, card text in `data/catalog.json`, `data/lore.json`, `data/keyword-defs.json`, the name and description in `project.godot`, and prose string literals in shipped scripts. Hits that existed on 2026-12-13 are in `tools/qa/banned_words_baseline.json` and do not fail; only new ones do. The pre-commit hook runs the same check.

## Web loading page

```bash
python3 tools/qa/check_web_shell.py                               # the template and the export presets
python3 tools/qa/check_web_shell.py build/web-playtest/index.html # also an exported page
```

The page a player sees while the web build downloads is `tools/web/loading_shell.html`: the game's name, Nib with a rotating line, and a bar showing real megabytes. Godot fills in its `$GODOT_...` placeholders at export, and both web presets point at it. The check fails if a placeholder or an element the page's script needs goes missing, since that gives a page that never starts the game. Nib's lines are the `NIB_LINES` list near the bottom of the file; each must be true of the game.

## Devlog drafts

```bash
python3 tools/devlog/test_make_devlog.py
```

`tools/devlog/make_devlog.py` turns a "What's new" note into a devlog post draft under `playtest/itch/devlog/` (see `tools/devlog/README.md`). The check makes a draft from every note in `data/whats-new.json` and looks for each section, then tries the optional extra fields in a temp folder. It posts nothing and writes nothing into the repo. Tip smoke runs it as `devlog`.

## Speed scoreboard

```bash
python3 tools/qa/speed_scoreboard.py                               # size of build/web-playtest vs the budget
./tools/bench/run_bench.sh mylabel
python3 tools/qa/speed_scoreboard.py --bench build/bench/mylabel/summary.json --record "what changed"
```

Checks the web export's download size against `tools/qa/build_size_budget.json` (over budget = exit `1`; the itch workflow runs this before anything is pushed) and, with `--record`, adds a row to `docs/perf/scoreboard.md` with the sizes and the bench's turn timings. Lower the budget whenever the build shrinks.

## Tip smoke (tutorial rails)

Catches Brand New / Skip / draft / choice / Harpy→Dragon / cabin-arrive **data + script** soft-lock classes without rendering or an Autopilot play-agent.

| Check | Why (soft-lock / rail bug class) |
|---|---|
| `draft:fangs` wait present | Missing wait soft-locks Fangs take |
| Goblin `choice` allow = Boot / Breastplate / Take, **no Shield** | Wrong allow soft-locks or teaches Shield |
| `B27c` rows with `branch=breastplate` | Breastplate Keep path missing |
| Every player-copy wait is a known rail kind | Unknown wait never resolves |
| `_wait_shows_next`: continue yes; choice / draft / item / done / auto_spin / move no | Next hidden/shown wrong |
| No script `hint` on TutorialGuide + no `tut.hint` assignments | False `tut.hint =` crash |
| Skip path: `S1` `skip_only` + `B54` `rig=reveal` before `B55` | Skip/Yes lose pool-1 reveal before cabin arrive |
| Harpy→Dragon spine waits (`auto_spin` harpy_a/dragon, `item:arrow_head`, `move`, `item:shield`, `item:spiked_flail`) | Spine beats dropped from tip copy |
| Yes-path `auto_spin` preceded by `continue` or `draft:*` | Kill/loot no longer auto-lands the next foe |
| Arrow Head: tip says from start + `_start_tutorial` hotbar includes it | Mid-tutorial grant / missing starter |
| Cabin under road: `_hide_cabin_under_road` + unlock before `music_cabin` / arrive | Cabin chrome/music under road / arrive order flipped |

### Local (Linux / CI)

From repo root (Godot 4.7.2 on `PATH`, or set `GODOT`):

```bash
./tools/qa/run_tip_smoke.sh
```

Or directly:

```bash
godot --headless --path . --import
godot --headless --path . --script res://scripts/dev/tip_smoke_selftest.gd
```

Expect `TIP_SMOKE_OK` and exit `0`.

### Local (Cherry / Windows)

Same script path under Git Bash, or:

```powershell
& 'C:\Users\Natha\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe' `
  --headless --path . --script res://scripts/dev/tip_smoke_selftest.gd
```

### CI

`.github/workflows/tip-smoke.yml` runs on PRs to `playtest/latest`, **push** to `playtest/latest`, and `workflow_dispatch`.

## Soft-lock fuzz (random legal inputs, many seeds)

`tools/qa/softlock_fuzz.gd` boots main once per seed, stages a random fight from
`data/runtime.json` (4–6 monsters, 3–6 items, random face), then clicks random
**legal** inputs through the same handlers the mouse uses: hotbar items, Take, Move,
Spin, chooser options, mark targets, cancel, and an occasional Undo.

A seed **fails** when the fight is not finished and no forward input (Take, Spin, a
useful item, Move, a chooser option or mark target) is accepted for more than
`FUZZ_BLOCK_SEC` seconds, or when one input never returns while input stays blocked.
It also fails when the game **freezes** (main thread never yields): the fuzz prints a
heartbeat every 5 s, and `run_softlock_fuzz.sh` kills Godot if the log is silent for
`FUZZ_FREEZE_SEC` (30) seconds, then prints `FUZZ_FREEZE`, the seed setup and the last inputs.
Undo does not count as forward input. With `FUZZ_UNDO_MID=1` (default), the fuzz also
breaks out mid-animation (snap / lunge / banner / chooser / item resolve) and prefers
Undo ~1/4 of the time while the board is busy. A seed passes when the fight ends (rest,
victory, defeat, title, next-dungeon draft, home cabin, HP 0) or after `FUZZ_ACTIONS`
inputs.

### Undo audit selftest

`scripts/dev/undo_audit_selftest.gd` stages a few fights and presses Undo during Bear Trap
snap, Take lunge, item banner, plus a Tesla spam case and an empty-stack busy clear.

```bash
godot --headless --path . --script res://scripts/dev/undo_audit_selftest.gd
```

Expect `UNDO_AUDIT_OK`.

### Local (Cherry / Git Bash, or Linux)

```bash
./tools/qa/run_softlock_fuzz.sh                                  # seeds 1..12
FUZZ_SEEDS=40 ./tools/qa/run_softlock_fuzz.sh                    # more seeds
FUZZ_SEED_START=7 FUZZ_SEEDS=1 ./tools/qa/run_softlock_fuzz.sh   # replay seed 7
```

Expect `FUZZ_OK` and exit `0`. On a failure it prints `FUZZ_FAIL_DETAIL` (the staged
fight, the last inputs, and the busy/hold flags at the moment input got stuck) and
exits `1`. Full log: `build/fuzz/softlock-<start>-<count>.txt`. The save folder
(`user://`) points at a temp dir for the run.

Knobs: `FUZZ_SEEDS` (12), `FUZZ_SEED_START` (1), `FUZZ_ACTIONS` (40),
`FUZZ_BLOCK_SEC` (20), `FUZZ_SEED_SEC` (240), `FUZZ_UNDO` (1; 0 = never Undo),
`FUZZ_BLK` (12). Staging starts you at HP 6 / BLK 2, so fights end in a few clicks;
the fuzz raises starting Block to `FUZZ_BLK` to reach deeper states. That is a test
setup choice, not a game rule.

A seed pins the staged fight and the input picks. Animations run on real time, so a
timing race may not fail on every rerun of the same seed. It runs a few minutes per
dozen seeds and is not wired into the Tip smoke CI job.

## Related existing checks

- `tools/qa/check_tutorial_beats.gd` — older beat wait inventory
- `scripts/dev/campaign_shell_selftest.gd` — campaign shell
- `scripts/dev/banking_contract_selftest.gd` — ARC2 banking contract (held / duplicate / carry-in / threshold / persist / attribution). Run: `./tools/qa/run_banking_contract.sh`. Report: `tools/qa/ARC2_banking_contract_report.md`
- `scripts/dev/collection_journey_selftest.gd` — Journey A seen/carried/banked projection (offer→seen, provisional distinct, 4+1 gate, milestones). Run: `./tools/qa/run_collection_journey.sh`
- `tools/dev/godot-check.ps1` — import + parse only (not tip rails)
- `scripts/dev/next_spin_selftest.gd` — what the next Spin does for certain (`scripts/next_spin.gd`): HP taken by your own Poison and Cursed Scroll, when that would finish you (potion and Pacemaker counted), what the wheel hands you, the strip's line, and that the Spin hover still marks the same threats. In Tip smoke; expect `NEXT_SPIN_OK`.
- `scripts/dev/combat_log_cap_selftest.gd` — combat log keeps the last 200 lines (oldest drop, open capsule kept, node count flat). In Tip smoke; expect `COMBAT_LOG_CAP_OK`.
- `scripts/dev/combat_log_capsules_selftest.gd` — Batch 5 Option C compact capsules (rank rims, gold items, ability chips), click-to-expand detail, auto-scroll, wheel rect unchanged. In Tip smoke; expect `COMBAT_LOG_CAPSULES_OK`.
- `scripts/dev/combat_outer_chrome_selftest.gd` — Option A outer chrome (carved dark-oak & brass corner buttons, slim biome/dungeon strip, log frame, edge vignette); wheel / hub / Undo / Take unchanged; no overlap with wheel or hotbar. In Tip smoke; expect `COMBAT_OUTER_CHROME_OK`.
- `scripts/dev/ability_families_selftest.gd` — every live monster has an ability family (one colour, wheel icon, movement and sound each, table in `scripts/fx/ability_families.gd`); no two families share an icon or colour. In Tip smoke; expect `ABILITY_FAMILIES_OK`.
