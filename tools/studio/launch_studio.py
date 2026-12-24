#!/usr/bin/env python3
"""Serve Spinheritance Studio on localhost with a fixed allowlist Action API.

Usage (repo root):
  python3 tools/studio/launch_studio.py
  python3 tools/studio/launch_studio.py --port 8765 --no-open
  python3 tools/studio/launch_studio.py --check-only

Binds strictly to 127.0.0.1. Serves the repo root so studio HTML, studio_data.js,
reports, and sprites resolve cleanly. Action endpoints never take free-form shell.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import threading
import time
import traceback
import urllib.error
import urllib.request
import webbrowser
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any, Callable

ROOT = Path(__file__).resolve().parents[2]
STUDIO_DIR = Path(__file__).resolve().parent
REPORTS = STUDIO_DIR / "reports"
STUDIO_PATH = "/tools/studio/spinheritance_studio.html"
DEFAULT_PORT = 8765
ACTION_TIMEOUT_SEC = 600

ALLOWED_ACTIONS = frozenset(
    {
        "refresh_data",
        "run_all_checks",
        "balance_scorecard",
        "perf_benchmark",
        "open_render_lab",
        "proof_artifacts",
        "open_reports_folder",
    }
)


# ---------------------------------------------------------------------------
# Godot discovery
# ---------------------------------------------------------------------------


def _win_userprofile() -> Path | None:
    raw = os.environ.get("USERPROFILE") or os.environ.get("HOME")
    return Path(raw) if raw else None


def _glob_downloads_godot(prefer_gui: bool) -> Path | None:
    """Pick a Godot*win64*.exe under Downloads (Cherry)."""
    profile = _win_userprofile()
    if profile is None:
        return None
    downloads = profile / "Downloads"
    if not downloads.is_dir():
        return None
    candidates: list[Path] = []
    try:
        for path in downloads.rglob("Godot*win64*.exe"):
            if path.is_file():
                candidates.append(path)
    except OSError:
        return None
    if not candidates:
        return None

    def score(p: Path) -> tuple[int, int, str]:
        name = p.name.lower()
        is_console = 1 if "console" in name else 0
        # prefer_gui → console last; headless → console first
        console_rank = is_console if prefer_gui else (0 if is_console else 1)
        # Prefer 4.7.2 when present
        ver_rank = 0 if "4.7.2" in name else 1
        return (console_rank, ver_rank, str(p).lower())

    candidates.sort(key=score)
    return candidates[0]


def find_godot(*, prefer_gui: bool = False) -> Path | None:
    """Locate a Godot binary. prefer_gui=True favors the non-console Windows exe."""
    env = os.environ.get("GODOT_BIN") or os.environ.get("GODOT")
    if env:
        p = Path(env)
        if p.is_file():
            return p

    for name in ("godot", "godot4"):
        which = shutil.which(name)
        if which:
            return Path(which)

    profile = _win_userprofile()
    if profile is not None:
        # Known Cherry paths (Nathan's Downloads folder layout)
        known_gui = (
            profile
            / "Downloads"
            / "Godot_v4.7.2-stable_win64.exe"
            / "Godot_v4.7.2-stable_win64.exe"
        )
        known_console = (
            profile
            / "Downloads"
            / "Godot_v4.7.2-stable_win64.exe"
            / "Godot_v4.7.2-stable_win64_console.exe"
        )
        if prefer_gui:
            for cand in (known_gui, known_console):
                if cand.is_file():
                    return cand
        else:
            for cand in (known_console, known_gui):
                if cand.is_file():
                    return cand

        # Other common Windows install spots
        local = os.environ.get("LOCALAPPDATA")
        if local:
            for name in (
                "Godot_v4.7.2-stable_win64.exe",
                "Godot_v4.7.2-stable_win64_console.exe",
            ):
                cand = Path(local) / "Godot" / name
                if cand.is_file():
                    if prefer_gui and "console" in name and known_gui.is_file():
                        continue
                    return cand

        found = _glob_downloads_godot(prefer_gui=prefer_gui)
        if found is not None:
            return found

    # Linux / Mac home fallbacks used by run_all_checks.sh
    home = Path.home()
    for cand in (
        home / ".local" / "bin" / "godot",
        home / "godot" / "Godot_v4.7.2-stable_linux.x86_64",
        home / "Applications" / "Godot.app" / "Contents" / "MacOS" / "Godot",
    ):
        if cand.is_file() or cand.exists():
            return cand

    return None


def godot_label(path: Path | None) -> str:
    if path is None:
        return ""
    m = re.search(r"(\d+\.\d+(?:\.\d+)?)", path.name)
    if m:
        return m.group(1)
    return path.name


# ---------------------------------------------------------------------------
# Subprocess helpers (fixed argv only — no shell)
# ---------------------------------------------------------------------------


def _run(
    argv: list[str],
    *,
    timeout: int = ACTION_TIMEOUT_SEC,
    cwd: Path | None = None,
) -> tuple[int, str]:
    try:
        proc = subprocess.run(
            argv,
            cwd=str(cwd or ROOT),
            capture_output=True,
            text=True,
            timeout=timeout,
            shell=False,
        )
        out = (proc.stdout or "") + (("\n" + proc.stderr) if proc.stderr else "")
        return proc.returncode, out.strip()
    except subprocess.TimeoutExpired as exc:
        partial = ""
        if exc.stdout:
            partial += exc.stdout if isinstance(exc.stdout, str) else exc.stdout.decode(
                "utf-8", errors="replace"
            )
        if exc.stderr:
            partial += "\n" + (
                exc.stderr
                if isinstance(exc.stderr, str)
                else exc.stderr.decode("utf-8", errors="replace")
            )
        return 124, (partial.strip() + f"\nTIMEOUT after {timeout}s").strip()
    except FileNotFoundError as exc:
        return 127, f"Executable not found: {exc}"
    except OSError as exc:
        return 1, f"OS error: {exc}"


def _python() -> str:
    return sys.executable


def _need_godot(prefer_gui: bool = False) -> tuple[Path | None, dict[str, Any] | None]:
    g = find_godot(prefer_gui=prefer_gui)
    if g is None:
        return None, {
            "ok": False,
            "exit_code": 127,
            "summary": "Godot not found — set GODOT_BIN or install Godot 4.7.2",
            "output": "Checked GODOT_BIN, PATH (godot/godot4), and known Windows Downloads paths.",
        }
    return g, None


# ---------------------------------------------------------------------------
# Actions
# ---------------------------------------------------------------------------


def action_refresh_data() -> dict[str, Any]:
    code, out = _run([_python(), str(STUDIO_DIR / "export_studio_data.py")])
    ok = code == 0 and (STUDIO_DIR / "studio_data.js").is_file()
    return {
        "ok": ok,
        "exit_code": code,
        "summary": "studio_data.js refreshed" if ok else "export_studio_data failed",
        "output": out,
    }


def action_balance_scorecard() -> dict[str, Any]:
    g, err = _need_godot(prefer_gui=False)
    if err:
        return err
    assert g is not None
    code, out = _run(
        [
            str(g),
            "--headless",
            "--path",
            str(ROOT),
            "--script",
            "res://tools/studio/balance_scorecard.gd",
        ]
    )
    report = REPORTS / "balance_scorecard.html"
    # Scorecard may exit non-zero on live-data violations; report file is the success bar.
    ok = report.is_file()
    return {
        "ok": ok,
        "exit_code": code if not ok else 0,
        "summary": "Balance scorecard ready" if ok else "Balance scorecard did not write a report",
        "output": out,
        "report_url": "/tools/studio/reports/balance_scorecard.html" if ok else None,
    }


def action_perf_benchmark() -> dict[str, Any]:
    g, err = _need_godot(prefer_gui=False)
    if err:
        return err
    assert g is not None
    code, out = _run(
        [
            str(g),
            "--headless",
            "--path",
            str(ROOT),
            "--script",
            "res://tools/studio/perf_benchmark.gd",
        ]
    )
    report = REPORTS / "perf_report.html"
    ok = code == 0 and report.is_file()
    return {
        "ok": ok,
        "exit_code": code,
        "summary": "Perf benchmark ready" if ok else "Perf benchmark failed",
        "output": out,
        "report_url": "/tools/studio/reports/perf_report.html" if report.is_file() else None,
    }


def action_open_render_lab() -> dict[str, Any]:
    g, err = _need_godot(prefer_gui=True)
    if err:
        return err
    assert g is not None
    argv = [str(g), "--path", str(ROOT), "res://tools/studio/render_lab.tscn"]
    try:
        kwargs: dict[str, Any] = {
            "cwd": str(ROOT),
            "stdout": subprocess.DEVNULL,
            "stderr": subprocess.DEVNULL,
            "stdin": subprocess.DEVNULL,
            "shell": False,
        }
        if os.name == "nt":
            # DETACHED_PROCESS | CREATE_NEW_PROCESS_GROUP
            kwargs["creationflags"] = 0x00000008 | 0x00000200
            kwargs["close_fds"] = True
        else:
            kwargs["start_new_session"] = True
        subprocess.Popen(argv, **kwargs)
        return {
            "ok": True,
            "exit_code": 0,
            "summary": f"Render Lab launched via {g.name}",
            "output": " ".join(argv),
        }
    except OSError as exc:
        return {
            "ok": False,
            "exit_code": 1,
            "summary": "Failed to launch Render Lab",
            "output": str(exc),
        }


def action_proof_artifacts() -> dict[str, Any]:
    chunks: list[str] = []
    code1, out1 = _run([_python(), str(STUDIO_DIR / "proof_artifacts.py"), "self-check"])
    chunks.append("=== self-check ===\n" + out1)
    pillow_missing = "need Pillow" in out1 or code1 == 1 and "Pillow" in out1

    code2, out2 = _run(
        [
            _python(),
            str(STUDIO_DIR / "proof_artifacts.py"),
            "anim-chart",
            "--preset",
            "rock",
        ]
    )
    chunks.append("=== anim-chart --preset rock ===\n" + out2)
    if "need Pillow" in out2:
        pillow_missing = True

    ok = code1 == 0 and code2 == 0
    if pillow_missing:
        summary = "Pillow missing — install with: pip install Pillow"
        ok = False
    elif ok:
        summary = "Proof artifacts OK (self-check + rock anim chart)"
    else:
        summary = "Proof artifacts failed"
    return {
        "ok": ok,
        "exit_code": 0 if ok else (code1 or code2 or 1),
        "summary": summary,
        "output": "\n\n".join(chunks),
    }


def action_open_reports_folder() -> dict[str, Any]:
    REPORTS.mkdir(parents=True, exist_ok=True)
    path = str(REPORTS)
    try:
        if sys.platform == "win32":
            os.startfile(path)  # type: ignore[attr-defined]
        elif sys.platform == "darwin":
            code, out = _run(["open", path], timeout=30)
            if code != 0:
                return {
                    "ok": False,
                    "exit_code": code,
                    "summary": "open failed",
                    "output": out,
                }
        else:
            opener = shutil.which("xdg-open") or "xdg-open"
            code, out = _run([opener, path], timeout=30)
            if code != 0:
                return {
                    "ok": False,
                    "exit_code": code,
                    "summary": "xdg-open failed",
                    "output": out,
                }
        return {
            "ok": True,
            "exit_code": 0,
            "summary": f"Opened {path}",
            "output": path,
        }
    except OSError as exc:
        return {
            "ok": False,
            "exit_code": 1,
            "summary": "Could not open reports folder",
            "output": str(exc),
        }


def _render_lab_headless_smoke() -> dict[str, Any]:
    g, err = _need_godot(prefer_gui=False)
    if err:
        return err
    assert g is not None
    code, out = _run(
        [
            str(g),
            "--headless",
            "--path",
            str(ROOT),
            "res://tools/studio/render_lab.tscn",
            "--",
            "--preset=all",
        ]
    )
    return {
        "ok": code == 0,
        "exit_code": code,
        "summary": "Render Lab headless smoke OK" if code == 0 else "Render Lab smoke failed",
        "output": out,
    }


def action_run_all_checks() -> dict[str, Any]:
    steps: list[tuple[str, Callable[[], dict[str, Any]]]] = [
        ("balance_scorecard", action_balance_scorecard),
        ("perf_benchmark", action_perf_benchmark),
        ("refresh_data", action_refresh_data),
        ("proof_artifacts", action_proof_artifacts),
        ("render_lab_smoke", _render_lab_headless_smoke),
    ]
    results: list[dict[str, Any]] = []
    lines: list[str] = []
    all_ok = True
    for name, fn in steps:
        res = fn()
        res["step"] = name
        results.append(res)
        mark = "PASS" if res.get("ok") else "FAIL"
        if not res.get("ok"):
            all_ok = False
        lines.append(f"[{mark}] {name}: {res.get('summary', '')}")
        if res.get("output"):
            lines.append(str(res["output"])[:4000])
            lines.append("")

    report_urls = [r.get("report_url") for r in results if r.get("report_url")]
    return {
        "ok": all_ok,
        "exit_code": 0 if all_ok else 1,
        "summary": (
            "All checks passed"
            if all_ok
            else f"{sum(1 for r in results if not r.get('ok'))}/{len(results)} checks failed"
        ),
        "output": "\n".join(lines),
        "steps": results,
        "report_url": report_urls[0] if report_urls else None,
    }


ACTIONS: dict[str, Callable[[], dict[str, Any]]] = {
    "refresh_data": action_refresh_data,
    "run_all_checks": action_run_all_checks,
    "balance_scorecard": action_balance_scorecard,
    "perf_benchmark": action_perf_benchmark,
    "open_render_lab": action_open_render_lab,
    "proof_artifacts": action_proof_artifacts,
    "open_reports_folder": action_open_reports_folder,
}


def run_action(name: str) -> dict[str, Any]:
    if name not in ALLOWED_ACTIONS:
        return {
            "ok": False,
            "action": name,
            "exit_code": 400,
            "summary": f"Unknown action: {name}",
            "output": f"Allowed: {', '.join(sorted(ALLOWED_ACTIONS))}",
        }
    try:
        result = ACTIONS[name]()
    except Exception:  # pragma: no cover — defensive
        return {
            "ok": False,
            "action": name,
            "exit_code": 1,
            "summary": f"Action {name} crashed",
            "output": traceback.format_exc(),
        }
    result["action"] = name
    # Drop None report_url for cleaner JSON
    if result.get("report_url") is None:
        result.pop("report_url", None)
    return result


def status_payload() -> dict[str, Any]:
    g = find_godot(prefer_gui=False)
    g_gui = find_godot(prefer_gui=True)
    path = g or g_gui
    return {
        "ok": True,
        "mode": "server",
        "godot_found": path is not None,
        "godot_path": str(path) if path else "",
        "godot_version": godot_label(path),
        "reports": {
            "balance_html": (REPORTS / "balance_scorecard.html").is_file(),
            "perf_html": (REPORTS / "perf_report.html").is_file(),
        },
    }


# ---------------------------------------------------------------------------
# HTTP
# ---------------------------------------------------------------------------


class StudioHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args: Any, **kwargs: Any) -> None:
        super().__init__(*args, directory=str(ROOT), **kwargs)

    def log_message(self, fmt: str, *args: Any) -> None:
        sys.stderr.write("[studio] " + (fmt % args) + "\n")

    def _json(self, code: int, payload: dict[str, Any]) -> None:
        body = json.dumps(payload, indent=2).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()
        self.wfile.write(body)

    def do_OPTIONS(self) -> None:  # noqa: N802
        self.send_response(204)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()

    def do_GET(self) -> None:  # noqa: N802
        if self.path.split("?", 1)[0] == "/api/status":
            self._json(200, status_payload())
            return
        return super().do_GET()

    def do_POST(self) -> None:  # noqa: N802
        path = self.path.split("?", 1)[0]
        prefix = "/api/action/"
        if not path.startswith(prefix):
            self._json(404, {"ok": False, "summary": "Not found", "output": path})
            return
        name = path[len(prefix) :].strip("/")
        # Drain body if present (ignored — allowlist only)
        length = int(self.headers.get("Content-Length") or 0)
        if length > 0:
            self.rfile.read(length)
        if not name or "/" in name or name not in ALLOWED_ACTIONS:
            self._json(
                400,
                {
                    "ok": False,
                    "action": name,
                    "exit_code": 400,
                    "summary": "Action not allowed",
                    "output": f"Allowed: {', '.join(sorted(ALLOWED_ACTIONS))}",
                },
            )
            return
        result = run_action(name)
        self._json(200 if result.get("ok") else 500, result)


def pick_port(preferred: int) -> int:
    """Bind preferred port, else next free localhost ports, else OS-assigned."""
    if preferred == 0:
        with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
            s.bind(("127.0.0.1", 0))
            return int(s.getsockname()[1])

    candidates = [preferred] + list(range(preferred + 1, preferred + 20))
    for port in candidates:
        with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
            s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            try:
                s.bind(("127.0.0.1", port))
                return port
            except OSError:
                continue
    # Last resort
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return int(s.getsockname()[1])


def export_on_startup() -> None:
    export = STUDIO_DIR / "export_studio_data.py"
    if not export.exists():
        return
    code, out = _run([_python(), str(export)], timeout=60)
    if code == 0:
        print("STUDIO_DATA_REFRESHED")
    else:
        print("STUDIO_DATA_REFRESH_WARN", out[:500], file=sys.stderr)


def _http_json(method: str, url: str, timeout: float = 120.0) -> tuple[int, dict[str, Any]]:
    req = urllib.request.Request(url, method=method)
    if method == "POST":
        req.data = b"{}"
        req.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            raw = resp.read().decode("utf-8")
            return resp.status, json.loads(raw)
    except urllib.error.HTTPError as exc:
        raw = exc.read().decode("utf-8", errors="replace")
        try:
            payload = json.loads(raw)
        except json.JSONDecodeError:
            payload = {"ok": False, "output": raw}
        return exc.code, payload


def run_check_only(port: int) -> int:
    """Start server briefly, hit status + refresh_data + HTML, then exit."""
    httpd = ThreadingHTTPServer(("127.0.0.1", port), StudioHandler)
    thread = threading.Thread(target=httpd.serve_forever, daemon=True)
    thread.start()
    base = f"http://127.0.0.1:{port}"
    failures: list[str] = []
    try:
        time.sleep(0.15)
        st_code, status = _http_json("GET", f"{base}/api/status")
        if st_code != 200 or not status.get("ok") or status.get("mode") != "server":
            failures.append(f"status failed: {st_code} {status}")
        else:
            print("CHECK status OK", json.dumps(status))

        ac_code, action = _http_json("POST", f"{base}/api/action/refresh_data")
        # refresh may return 200 or 500 depending on ok flag; require body ok
        if not action.get("ok"):
            failures.append(f"refresh_data failed: {ac_code} {action}")
        else:
            print("CHECK refresh_data OK")

        html_req = urllib.request.Request(f"{base}{STUDIO_PATH}")
        with urllib.request.urlopen(html_req, timeout=30) as resp:
            html = resp.read().decode("utf-8", errors="replace")
            if resp.status != 200:
                failures.append(f"studio html status {resp.status}")
            if "Spinheritance Studio" not in html or "<!DOCTYPE html>" not in html:
                failures.append("studio html missing expected markers")
            if "Studio Actions" not in html and "studio-actions" not in html:
                failures.append("studio html missing Studio Actions bar markers")
            else:
                print("CHECK studio html OK")

        js_req = urllib.request.Request(f"{base}/tools/studio/studio_data.js")
        with urllib.request.urlopen(js_req, timeout=30) as resp:
            js = resp.read().decode("utf-8", errors="replace")
            if resp.status != 200 or "SPINHERITANCE_STUDIO_DATA" not in js:
                failures.append("studio_data.js missing or invalid")
            else:
                print("CHECK studio_data.js OK")
    except Exception as exc:
        failures.append(f"check exception: {exc}")
    finally:
        httpd.shutdown()
        httpd.server_close()

    if failures:
        for f in failures:
            print("CHECK_FAIL", f, file=sys.stderr)
        return 1
    print("STUDIO_CHECK_ONLY_OK")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Launch Spinheritance Studio + Action API")
    parser.add_argument(
        "--port",
        type=int,
        default=DEFAULT_PORT,
        help="Preferred localhost port (0 = OS-assigned). Falls back if busy.",
    )
    parser.add_argument("--no-open", action="store_true", help="Do not open a browser")
    parser.add_argument(
        "--check-only",
        action="store_true",
        help="Headless self-test of status/refresh/HTML then exit (no browser)",
    )
    parser.add_argument(
        "--skip-export",
        action="store_true",
        help="Skip the startup export_studio_data.py refresh",
    )
    args = parser.parse_args()

    os.chdir(ROOT)
    REPORTS.mkdir(parents=True, exist_ok=True)

    if not args.skip_export:
        export_on_startup()

    port = pick_port(args.port)

    if args.check_only:
        return run_check_only(port)

    httpd = ThreadingHTTPServer(("127.0.0.1", port), StudioHandler)
    url = f"http://127.0.0.1:{port}{STUDIO_PATH}"
    g = find_godot(prefer_gui=False)
    print(f"STUDIO_SERVER_OK {url}")
    print(f"Godot: {g if g else 'not found (set GODOT_BIN)'}")
    print("Serving repo root on 127.0.0.1. Ctrl+C to stop.")
    if not args.no_open:
        threading.Timer(0.4, lambda: webbrowser.open(url)).start()
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nStopped.")
    finally:
        httpd.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
