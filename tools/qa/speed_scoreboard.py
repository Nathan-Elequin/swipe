#!/usr/bin/env python3
"""Speed scoreboard: how big is the download, and how long does a turn take?

Two numbers players feel, tracked per build so a change that makes either worse is seen
the day it lands instead of weeks later.

  1. Download size of the web build (index.wasm + index.pck). Checked against the budget in
     tools/qa/build_size_budget.json. Over budget = exit 1.
  2. Turn timing from the headless bench (tools/bench/run_bench.sh): the middle wall-clock
     time of an item use and of a Take, and the worst single frame. Recorded, not gated,
     because bench numbers only compare on the same machine.

Usage (repo root):
  python3 tools/qa/speed_scoreboard.py                          # size check of build/web-playtest
  python3 tools/qa/speed_scoreboard.py --build path/to/export
  python3 tools/qa/speed_scoreboard.py --bench build/bench/<label>/summary.json
  python3 tools/qa/speed_scoreboard.py --record "what changed"  # also add a row to docs/perf/scoreboard.md

Lower the budget whenever the build shrinks, so the gain cannot quietly slip away.
The numbers here are raw file sizes. itch.io compresses the engine file in transit, so the
real download is smaller, but music and images barely compress: raw size is the honest guide.
"""
from __future__ import annotations

import datetime
import io
import json
import os
import subprocess
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BUDGET_FILE = os.path.join(ROOT, "tools", "qa", "build_size_budget.json")
BOARD = os.path.join(ROOT, "docs", "perf", "scoreboard.md")
BOARD_HEAD = (
    "# Speed scoreboard\n\n"
    "One row per recorded build. Sizes are raw megabytes of the web export. Turn times come from\n"
    "the headless bench and only compare between rows recorded on the same machine.\n"
    "Add a row with `python3 tools/qa/speed_scoreboard.py --record \"what changed\"`.\n\n"
    "| Date | Commit | Engine MB | Game data MB | Total MB | Item use ms | Take ms | Worst frame ms | Machine | Note |\n"
    "|---|---|---|---|---|---|---|---|---|---|\n"
)


def _arg(argv, flag, default=None):
    if flag in argv:
        i = argv.index(flag)
        if i + 1 < len(argv):
            return argv[i + 1]
    return default


def _mb(path):
    return os.path.getsize(path) / (1024.0 * 1024.0) if os.path.exists(path) else None


def _commit():
    try:
        return subprocess.check_output(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT, text=True).strip()
    except Exception:
        return "?"


def main(argv) -> int:
    build = os.path.join(ROOT, _arg(argv, "--build", os.path.join("build", "web-playtest")))
    wasm = _mb(os.path.join(build, "index.wasm"))
    pck = _mb(os.path.join(build, "index.pck"))
    failed = False
    lines = []

    if wasm is None or pck is None:
        print("SPEED_SIZE_SKIP no web export at %s (export the Web Playtest preset first)" % build)
    else:
        total = wasm + pck
        with io.open(BUDGET_FILE, encoding="utf-8") as fh:
            budget = json.load(fh)
        rows = (("engine (index.wasm)", wasm, budget["engine_mb"]),
                ("game data (index.pck)", pck, budget["game_data_mb"]),
                ("total", total, budget["total_mb"]))
        for label, size, cap in rows:
            over = size > cap
            failed = failed or over
            lines.append("SPEED_SIZE %-22s %7.1f MB  budget %6.1f MB  %s" % (label, size, cap, "OVER" if over else "ok"))
            if not over and size < cap * 0.93:
                lines.append("  note: %.1f MB under budget. Lower the budget in tools/qa/build_size_budget.json to lock it in." % (cap - size))
        print("\n".join(lines))

    bench = {}
    bench_path = _arg(argv, "--bench")
    if bench_path:
        with io.open(os.path.join(ROOT, bench_path), encoding="utf-8") as fh:
            tags = json.load(fh).get("tags", {})
        for tag in ("item_use", "take"):
            if tag in tags:
                bench[tag] = tags[tag].get("wall_ms_med")
        worst = [t.get("frame_max_ms_max") for t in tags.values() if t.get("frame_max_ms_max") is not None]
        bench["worst"] = max(worst) if worst else None
        print("SPEED_TURN item_use %s ms, take %s ms, worst frame %s ms (headless, this machine only)"
              % (bench.get("item_use"), bench.get("take"), bench.get("worst")))

    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary and lines:
        with io.open(summary, "a", encoding="utf-8") as fh:
            fh.write("### Download size\n\n```\n%s\n```\n" % "\n".join(lines))

    note = _arg(argv, "--record")
    if note is not None:
        def cell(v, fmt="%.1f"):
            return "-" if v is None else fmt % v
        if not os.path.exists(BOARD):
            os.makedirs(os.path.dirname(BOARD), exist_ok=True)
            with io.open(BOARD, "w", encoding="utf-8", newline="\n") as fh:
                fh.write(BOARD_HEAD)
        machine = "CI" if os.environ.get("CI") else os.environ.get("COMPUTERNAME", os.environ.get("HOSTNAME", "local"))
        row = "| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |\n" % (
            datetime.date.today().isoformat(), _commit(), cell(wasm), cell(pck),
            cell(None if wasm is None or pck is None else wasm + pck),
            cell(bench.get("item_use"), "%.0f"), cell(bench.get("take"), "%.0f"), cell(bench.get("worst")),
            machine, note.replace("|", "/"))
        with io.open(BOARD, "a", encoding="utf-8", newline="\n") as fh:
            fh.write(row)
        print("SPEED_RECORDED " + os.path.relpath(BOARD, ROOT).replace("\\", "/"))

    if failed:
        print("SPEED_SIZE_FAIL the download grew past its budget. Find what was added "
              "(music and big background images are the usual cause) or raise the budget on purpose.")
        return 1
    print("SPEED_SCOREBOARD_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
