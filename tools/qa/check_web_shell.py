#!/usr/bin/env python3
"""Check the web loading page before it ships.

The loading page (tools/web/loading_shell.html) is a template: Godot swaps the
$GODOT_ placeholders for real values when it exports the web build. A missing
placeholder gives a page that never starts the game, and nothing else catches
that until a player sees it. This check is quick and needs no Godot.

Usage:
    python3 tools/qa/check_web_shell.py            check the template and presets
    python3 tools/qa/check_web_shell.py PATH.html  also check an exported page

Prints WEB_SHELL_OK on success; exits 1 with one line per problem otherwise.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SHELL = ROOT / "tools" / "web" / "loading_shell.html"
PRESETS = ROOT / "export_presets.cfg"
SHELL_RES = "res://tools/web/loading_shell.html"

# Every placeholder the page needs for the game to start.
REQUIRED = ["$GODOT_URL", "$GODOT_CONFIG", "$GODOT_THREADS_ENABLED", "$GODOT_HEAD_INCLUDE", "$GODOT_PROJECT_NAME"]
# Element ids the page's own script looks up.
IDS = ["canvas", "status", "status-notice", "load-bar", "load-fill", "load-what", "load-count", "load-line", "load-nib", "load-num", "small-screen", "small-screen-go", "full-screen", "rotate-ask", "rotate-full", "rotate-skip"]
MAX_LINE_CHARS = 90


def check_template(problems: list[str]) -> str:
    if not SHELL.is_file():
        problems.append(f"missing {SHELL.relative_to(ROOT)}")
        return ""
    text = SHELL.read_text(encoding="utf-8")
    for token in REQUIRED:
        if token not in text:
            problems.append(f"loading page lost the {token} placeholder")
    for el in IDS:
        if f'id="{el}"' not in text:
            problems.append(f'loading page lost the element id="{el}"')
    if "engine.startGame" not in text or "'onProgress'" not in text:
        problems.append("loading page no longer starts the game with a progress callback")
    if "window.spinGameReady" not in text or "READY_WAIT_MS" not in text:
        problems.append("loading page no longer waits for the game's first screen (window.spinGameReady)")
    main_gd = (ROOT / "scripts" / "main.gd").read_text(encoding="utf-8")
    if "window.spinGameReady" not in main_gd:
        problems.append("the game no longer tells the loading page its first screen is drawn")
    block = re.search(r"const NIB_LINES = \[(.*?)\];", text, re.S)
    if not block:
        problems.append("loading page has no NIB_LINES list")
    else:
        lines = re.findall(r"^\s*'((?:[^'\\]|\\.)*)',\s*$", block.group(1), re.M)
        if len(lines) < 5:
            problems.append(f"only {len(lines)} Nib lines; want at least 5 so they do not repeat at once")
        for ln in lines:
            if len(ln) > MAX_LINE_CHARS:
                problems.append(f"Nib line over {MAX_LINE_CHARS} characters: {ln[:40]}...")
        if len(set(lines)) != len(lines):
            problems.append("a Nib line is listed twice")
    return text


def check_presets(problems: list[str]) -> None:
    text = PRESETS.read_text(encoding="utf-8")
    rows = re.findall(r'^html/custom_html_shell="(.*)"$', text, re.M)
    if not rows:
        problems.append("export_presets.cfg has no web presets")
    for row in rows:
        if row != SHELL_RES:
            problems.append(f'a web preset uses "{row}" as its page, not {SHELL_RES}')


def check_export(path: Path, problems: list[str]) -> None:
    if not path.is_file():
        problems.append(f"no exported page at {path}")
        return
    text = path.read_text(encoding="utf-8")
    left = sorted(set(re.findall(r"\$GODOT_[A-Z_]+", text)))
    if left:
        problems.append("exported page still has unfilled placeholders: " + ", ".join(left))
    if 'id="load-bar"' not in text:
        problems.append("exported page is not the Spinheritance loading page (stock engine page?)")
    if not re.search(r'const GODOT_CONFIG = \{.*"fileSizes"', text):
        problems.append("exported page has no download sizes, so the bar cannot show real progress")


def main() -> int:
    problems: list[str] = []
    check_template(problems)
    check_presets(problems)
    for arg in sys.argv[1:]:
        check_export(Path(arg), problems)
    if problems:
        for p in problems:
            print("WEB_SHELL_FAIL " + p)
        return 1
    print("WEB_SHELL_OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
