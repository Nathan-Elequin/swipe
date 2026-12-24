#!/usr/bin/env python3
"""Serve the repo root on localhost and open Spinheritance Studio in a browser.

Usage (repo root):
  python3 tools/studio/launch_studio.py
  python3 tools/studio/launch_studio.py --port 8765 --no-open
"""
from __future__ import annotations

import argparse
import functools
import http.server
import os
import socketserver
import sys
import threading
import webbrowser
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
STUDIO = "/tools/studio/spinheritance_studio.html"


def main() -> int:
    parser = argparse.ArgumentParser(description="Launch Spinheritance Studio")
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--no-open", action="store_true")
    parser.add_argument("--export-first", action="store_true", default=True)
    args = parser.parse_args()

    if args.export_first:
        export = ROOT / "tools" / "studio" / "export_studio_data.py"
        if export.exists():
            import subprocess

            subprocess.check_call([sys.executable, str(export)], cwd=str(ROOT))

    os.chdir(ROOT)
    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(ROOT))

    class ReuseTCPServer(socketserver.TCPServer):
        allow_reuse_address = True

    with ReuseTCPServer(("127.0.0.1", args.port), handler) as httpd:
        url = f"http://127.0.0.1:{args.port}{STUDIO}"
        print(f"STUDIO_SERVER_OK {url}")
        print("Serving repo root. Ctrl+C to stop.")
        if not args.no_open:
            threading.Timer(0.4, lambda: webbrowser.open(url)).start()
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nStopped.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
