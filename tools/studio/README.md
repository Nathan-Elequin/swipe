# Spinheritance Studio Tooling Suite

Local tooling for Nathan’s Godot 4.7.2 Spinheritance checkout. Everything here stays under `tools/studio/` plus two design JSON files. **Do not** preload any of these scripts from runtime game code or web export.

## One-click (Windows)

Double-click:

```
tools\studio\Open Spinheritance Studio.bat
```

That starts a localhost-only server, refreshes `studio_data.js`, opens the Studio Workbench in your browser, and turns on the **Studio Actions** bar:

- Refresh Data
- Run All Checks
- Balance Scorecard (+ View Report)
- Perf Benchmark (+ View Report)
- Open Render Lab
- Proof Artifacts
- Open Reports Folder

If you open the HTML via `file://` instead, the workbench still works offline from bundled data, but the action buttons stay disabled until you use the launcher.

Linux / Mac equivalent from the repo root:

```bash
python3 tools/studio/launch_studio.py
```

Headless self-test (CI / no browser):

```bash
python3 tools/studio/launch_studio.py --check-only
```

## Terminal one-shot

From the repo root:

```bash
# Linux / Mac
./tools/studio/run_all_checks.sh

# Windows (Cherry)
tools\studio\run_all_checks.bat
```

That runs: Experience Scorecard → Perf Benchmark → Studio data export → Proof-of-work self-check → Render Lab headless preset.

## Individual tools

### 1. Experience rules & balance scorecard

- Rules: `design/experience_rules.json`
- Runner:

```bash
godot --headless --path . --script res://tools/studio/balance_scorecard.gd
```

Writes `tools/studio/reports/balance_scorecard.md` + `.html`. Prints `BALANCE_SCORECARD_OK` or listed violations.

### 2. Target hardware & perf benchmark

- Targets: `design/target_hardware.json`
- Runner:

```bash
godot --headless --path . --script res://tools/studio/perf_benchmark.gd
```

Writes `tools/studio/reports/perf_baseline.json` + `perf_report.html`. Prints `PERF_BENCHMARK_OK`.

### 3–4. Web studio (Story / Content / Cabin map)

```bash
python3 tools/studio/export_studio_data.py   # builds studio_data.js from live data/*.json
python3 tools/studio/launch_studio.py        # serves repo root + Action API, opens the HTML
```

Or double-click `tools/studio/spinheritance_studio.html` after exporting (offline via bundled `studio_data.js` — action buttons need the launcher).

Tabs:

- **A — Story & Progression Mapper** — zoom/pan node graph, inspector, orphan validator, JSON export
- **B — Content & Template Previewer** — searchable items/monsters/copy with rarity badges + balance warnings
- **C — 2D Map & Cabin Layout** — biome chain map + hotspot editor over `data/cabin-layout.json` with JSON diff export

### 5. Render Lab (in-engine)

```bash
# Interactive (also: Studio Actions → Open Render Lab)
godot --path . res://tools/studio/render_lab.tscn

# Headless smoke
godot --headless --path . res://tools/studio/render_lab.tscn -- --preset=all
```

Raw / Grid / Full framing, animation scrub, Before/After split.

### 6. Proof-of-work artifacts

```bash
python3 tools/studio/proof_artifacts.py self-check
python3 tools/studio/proof_artifacts.py anim-chart --preset rock
python3 tools/studio/proof_artifacts.py pixel-diff --before a.png --after b.png --out tools/studio/reports/diff.png
```

Needs Pillow (`pip install Pillow`). Matplotlib is optional.

## Reports folder

Generated outputs land in `tools/studio/reports/`. Safe to commit sample baselines/charts from a verified run. The Studio Actions bar can open this folder in File Explorer.

## Safety

- Never referenced from `scripts/` gameplay paths.
- `tools/qa/parse_gate.gd` does not load `tools/` (by design).
- Does not touch `data/editor-pending.json` or runtime combat/cabin UI scripts.
- Action API is allowlist-only (`POST /api/action/<name>`) and binds to `127.0.0.1` only.
