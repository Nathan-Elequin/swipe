#!/usr/bin/env python3
"""Drive the running Godot editor MCP websocket (port 6550). Injected input only."""
from __future__ import annotations

import argparse
import asyncio
import base64
import json
import sys
import time
import uuid
from pathlib import Path

import websockets

PORT = 6550
URI = f"ws://127.0.0.1:{PORT}"
OUT = Path(__file__).resolve().parent
SHOTS = OUT / "shots"


class Mcp:
    def __init__(self, ws):
        self.ws = ws

    async def cmd(self, command: str, params: dict | None = None, timeout: float = 60.0):
        msg_id = str(uuid.uuid4())
        payload = {"id": msg_id, "command": command, "params": params or {}}
        await self.ws.send(json.dumps(payload))
        deadline = time.monotonic() + timeout
        while True:
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise TimeoutError(f"{command} timed out")
            raw = await asyncio.wait_for(self.ws.recv(), timeout=remaining)
            data = json.loads(raw)
            if str(data.get("id")) != msg_id:
                continue
            return data

    async def handshake(self):
        return await self.cmd("mcp_handshake", {"server_version": "repot-local"}, timeout=10)

    async def exec(self, source: str, timeout: float = 30.0):
        return await self.cmd("exec_run", {"source": source}, timeout=timeout)

    async def keys(self, sequence: list[dict], timeout: float = 30.0):
        return await self.cmd("execute_input_sequence", {"inputs": sequence}, timeout=timeout)

    async def tap_key(self, key: str, duration_ms: int = 50, start_ms: int = 0):
        return await self.keys([{"key": key, "start_ms": start_ms, "duration_ms": duration_ms}])

    async def screenshot(self, filename: str, max_width: int = 1680) -> dict:
        data = await self.cmd("capture_game_screenshot", {"max_width": max_width}, timeout=15)
        result = data.get("result") or {}
        b64 = result.get("image_base64") or result.get("image") or ""
        if not b64:
            raise RuntimeError(f"no image in screenshot response: {json.dumps(data)[:800]}")
        path = SHOTS / filename
        path.write_bytes(base64.b64decode(b64))
        info = {
            "file": str(path),
            "width": result.get("width"),
            "height": result.get("height"),
            "bytes": path.stat().st_size,
        }
        print(json.dumps({"shot": filename, **info}))
        return info


PROBE = r"""
var lines = PackedStringArray()
var n = root.find_child("playtest_hub", true, false)
lines.append("hub vis=%s" % (n.visible if n else "none"))
var t = root.find_child("TitleScreen", true, false)
lines.append("title vis=%s" % (t.visible if t else "none"))
var ap = root.find_child("ArtPreviewRoom", true, false)
if ap:
    var lab = ap.get_node_or_null("DevLabel")
    lines.append("preview vis=%s label=%s" % [ap.visible, lab.text.replace("\n", " | ") if lab else ""])
else:
    lines.append("preview none")
var main = tree.current_scene
lines.append("scene=%s phase=%s" % [str(main.name) if main else "?", str(main.get("phase")) if main and ("phase" in main) else "?"])
var wv = root.find_child("WheelView", true, false)
if wv:
    var r = wv.get_global_rect()
    lines.append("wheel %.1f,%.1f %.1fx%.1f vis=%s" % [r.position.x, r.position.y, r.size.x, r.size.y, wv.visible])
var mid = root.find_child("MiddleProgress", true, false)
if mid:
    var mr = mid.get_global_rect()
    lines.append("mid vis=%s %.0f,%.0f %.0fx%.0f '%s'" % [mid.visible, mr.position.x, mr.position.y, mr.size.x, mr.size.y, mid.text])
for i in range(6):
    var row = root.find_child("Row_%d" % i, true, false)
    if row == null:
        continue
    var tag = row.find_child("Tag", true, false)
    if tag:
        var tr = tag.get_global_rect()
        lines.append("row%d vis=%s '%s' %.0f,%.0f %.0fx%.0f" % [i, row.visible, tag.text, tr.position.x, tr.position.y, tr.size.x, tr.size.y])
var settings = root.find_child("SettingsScreen", true, false)
lines.append("settings vis=%s" % (settings.visible if settings else "none"))
var defeat = root.find_child("DefeatSpotlight", true, false)
lines.append("defeat vis=%s" % (defeat.visible if defeat else "none"))
var sack = root.find_child("SackPeek", true, false)
if sack == null:
    sack = root.find_child("sack_peek", true, false)
lines.append("sack vis=%s" % (sack.visible if sack else "none"))
var pause = root.find_child("PauseLayer", true, false)
if pause == null:
    pause = root.find_child("settings_ui", true, false)
lines.append("pause vis=%s" % (pause.visible if pause else "none"))
var vp = root.get_viewport().get_visible_rect().size
lines.append("vp %.0fx%.0f" % [vp.x, vp.y])
return "\n".join(lines)
"""

DUMP_UI = r"""
var lines = PackedStringArray()
var stack = [root]
var depth = [0]
var seen = 0
while stack.size() > 0 and seen < 800:
    var n = stack.pop_back()
    var d = depth.pop_back()
    seen += 1
    if n is Control and n.is_visible_in_tree():
        var txt = ""
        if "text" in n:
            txt = str(n.text)
        var nm = str(n.name)
        var r = n.get_global_rect()
        var interesting = (txt != "" and r.size.x > 20 and r.size.y > 12) or nm.findn("skip") >= 0 or nm.findn("teaser") >= 0 or nm.findn("intro") >= 0
        if interesting and r.size.x > 4:
            lines.append("%s %s [%s] %.0f,%.0f %.0fx%.0f" % [nm, n.get_class(), txt.substr(0, 70), r.position.x, r.position.y, r.size.x, r.size.y])
    if d < 10:
        var kids = n.get_children()
        var i = kids.size() - 1
        while i >= 0:
            stack.append(kids[i])
            depth.append(d + 1)
            i -= 1
return "\n".join(lines)
"""

CLICK = r"""
var vp = root.get_viewport()
var pos = Vector2(%f, %f)
var motion = InputEventMouseMotion.new()
motion.position = pos
motion.global_position = pos
vp.push_input(motion)
var down = InputEventMouseButton.new()
down.button_index = MOUSE_BUTTON_LEFT
down.pressed = true
down.position = pos
down.global_position = pos
vp.push_input(down)
var up = InputEventMouseButton.new()
up.button_index = MOUSE_BUTTON_LEFT
up.pressed = false
up.position = pos
up.global_position = pos
vp.push_input(up)
return {"clicked": [pos.x, pos.y]}
"""


async def probe(mcp: Mcp):
    data = await mcp.exec(PROBE)
    if data.get("status") != "success":
        print(json.dumps(data, indent=2)[:2000])
        return data
    print(data.get("result", {}).get("result", ""))
    return data


async def click(mcp: Mcp, x: float, y: float):
    src = CLICK % (x, y)
    data = await mcp.exec(src)
    print("click", x, y, json.dumps(data)[:400])
    return data


async def main_async(argv):
    SHOTS.mkdir(parents=True, exist_ok=True)
    parser = argparse.ArgumentParser()
    parser.add_argument("action")
    parser.add_argument("--file", default="")
    parser.add_argument("--key", default="")
    parser.add_argument("--x", type=float, default=0)
    parser.add_argument("--y", type=float, default=0)
    args = parser.parse_args(argv)
    async with websockets.connect(URI, max_size=20_000_000, open_timeout=5) as ws:
        mcp = Mcp(ws)
        hs = await mcp.handshake()
        print("handshake", json.dumps(hs)[:500])
        if args.action == "handshake":
            return
        if args.action == "stop":
            print(await mcp.cmd("stop_project", {}))
            return
        if args.action == "run":
            print(await mcp.cmd("run_project", {}, timeout=20))
            await asyncio.sleep(2)
            await probe(mcp)
            return
        if args.action == "probe":
            await probe(mcp)
            return
        if args.action == "dump":
            data = await mcp.exec(DUMP_UI)
            print(data.get("result", {}).get("result", "") if data.get("status") == "success" else data)
            return
        if args.action == "find":
            name = args.file or "playtest_intro"
            src = (
                f'var n = root.find_child("{name}", true, false)\n'
                f'if n == null:\n'
                f'    return "missing {name}"\n'
                'var vis_tree = n.is_visible_in_tree() if n is CanvasItem else false\n'
                'var vis = n.visible if n is CanvasItem else false\n'
                'var r = n.get_global_rect() if n is Control else Rect2()\n'
                'var extra = ""\n'
                'if n is Control:\n'
                '    extra = " children=" + str(n.get_child_count())\n'
                'return str(n.get_path()) + " vis=" + str(vis) + " tree=" + str(vis_tree) + extra + " rect=" + str(r)\n'
            )
            data = await mcp.exec(src)
            print(data.get("result", {}).get("result", "") if data.get("status") == "success" else data)
            return
        if args.action == "shot":
            await mcp.screenshot(args.file or "probe.png")
            return
        if args.action == "key":
            print(await mcp.tap_key(args.key))
            return
        if args.action == "click":
            await click(mcp, args.x, args.y)
            return
        if args.action == "click-skip":
            src = r"""
var intro = root.find_child("playtest_intro", true, false)
if intro == null:
    return "no intro"
var stack = [intro]
var hit = ""
while stack.size() > 0:
    var n = stack.pop_back()
    if n is Button and str(n.text).findn("Skip") >= 0:
        var r = n.get_global_rect()
        var pos = r.get_center()
        var vp = root.get_viewport()
        var motion = InputEventMouseMotion.new()
        motion.position = pos
        motion.global_position = pos
        vp.push_input(motion)
        var down = InputEventMouseButton.new()
        down.button_index = MOUSE_BUTTON_LEFT
        down.pressed = true
        down.position = pos
        down.global_position = pos
        vp.push_input(down)
        var up = InputEventMouseButton.new()
        up.button_index = MOUSE_BUTTON_LEFT
        up.pressed = false
        up.position = pos
        up.global_position = pos
        vp.push_input(up)
        hit = "clicked Skip at " + str(pos) + " size " + str(r.size)
        break
    for c in n.get_children():
        stack.append(c)
if hit == "":
    return "no Skip button under intro vis=" + str(intro.visible)
return hit
"""
            data = await mcp.exec(src)
            print(data.get("result", {}).get("result", "") if data.get("status") == "success" else data)
            return
        if args.action == "preview-pages":
            pages = [
                ("02-preview-i06-rarity.png", None),
                ("03-preview-i07-sack.png", "right"),
                ("04-preview-i09-postcard.png", "right"),
                ("05-preview-i12-tunnel.png", "right"),
                ("06-preview-i13-capsule.png", "right"),
                ("07-preview-i14-banner.png", "right"),
                ("08-preview-i15-bestiary.png", "right"),
            ]
            for fname, key in pages:
                if key:
                    await mcp.tap_key(key)
                    await asyncio.sleep(0.25)
                await probe(mcp)
                await mcp.screenshot(fname)
            await mcp.tap_key("escape")
            await asyncio.sleep(0.3)
            await probe(mcp)
            await mcp.screenshot("09-title-after-esc.png")
            return
        if args.action == "click-text":
            needle = args.file or "Settings"
            src = f'''
var stack = [root]
var hit = "miss"
while stack.size() > 0:
    var n = stack.pop_back()
    if n is Button and n.is_visible_in_tree() and str(n.text) == "{needle}":
        var r = n.get_global_rect()
        var pos = r.get_center()
        var vp = root.get_viewport()
        var motion = InputEventMouseMotion.new()
        motion.position = pos
        motion.global_position = pos
        vp.push_input(motion)
        var down = InputEventMouseButton.new()
        down.button_index = MOUSE_BUTTON_LEFT
        down.pressed = true
        down.position = pos
        down.global_position = pos
        vp.push_input(down)
        var up = InputEventMouseButton.new()
        up.button_index = MOUSE_BUTTON_LEFT
        up.pressed = false
        up.position = pos
        up.global_position = pos
        vp.push_input(up)
        hit = "clicked " + str(n.text) + " at " + str(pos) + " path=" + str(n.get_path())
        break
    for c in n.get_children():
        stack.append(c)
return hit
'''
            data = await mcp.exec(src)
            print(data.get("result", {}).get("result", "") if data.get("status") == "success" else data)
            return
        if args.action == "wait-fight":
            # Skip cutscenes / tutorial until a dungeon wheel is on screen, or timeout.
            for i in range(80):
                st = await mcp.exec(
                    'var wv = root.find_child("WheelView", true, false)\n'
                    'var vis = wv != null and wv.is_visible_in_tree() and wv.get_global_rect().size.x > 80\n'
                    'var main = tree.current_scene\n'
                    'var phase = str(main.get("phase")) if main and ("phase" in main) else "?"\n'
                    'return "phase=" + phase + " wheel=" + str(vis)'
                )
                line = (st.get("result") or {}).get("result", "")
                print(i, line)
                if "wheel=true" in str(line):
                    return
                # Prefer Skip if visible, else Space.
                skip = await mcp.exec(
                    r'''
var stack = [root]
var pos = Vector2.ZERO
var found = false
while stack.size() > 0:
    var n = stack.pop_back()
    if n is Button and n.is_visible_in_tree() and str(n.text) == "Skip":
        pos = n.get_global_rect().get_center()
        found = true
        break
    for c in n.get_children():
        stack.append(c)
if found:
    var vp = root.get_viewport()
    var motion = InputEventMouseMotion.new()
    motion.position = pos
    motion.global_position = pos
    vp.push_input(motion)
    var down = InputEventMouseButton.new()
    down.button_index = MOUSE_BUTTON_LEFT
    down.pressed = true
    down.position = pos
    down.global_position = pos
    vp.push_input(down)
    var up = InputEventMouseButton.new()
    up.button_index = MOUSE_BUTTON_LEFT
    up.pressed = false
    up.position = pos
    up.global_position = pos
    vp.push_input(up)
    return "skip " + str(pos)
return "no-skip"
'''
                )
                print("  ", (skip.get("result") or {}).get("result"))
                if "no-skip" in str((skip.get("result") or {}).get("result")):
                    await mcp.tap_key("space")
                    await mcp.tap_key("enter")
                await asyncio.sleep(0.6)
            print("timeout waiting for fight")
            return
        if args.action == "find-text":
            needle = (args.file or "START").lower()
            src = f'''
var lines = PackedStringArray()
var stack = [root]
while stack.size() > 0 and lines.size() < 30:
    var n = stack.pop_back()
    var txt = ""
    if "text" in n:
        txt = str(n.text)
    if n.is_visible_in_tree() and txt.to_lower().find("{needle}") >= 0:
        var r = n.get_global_rect() if n is Control else Rect2()
        lines.append(n.get_class() + " " + str(n.name) + " [" + txt.substr(0, 50) + "] " + str(r))
    for c in n.get_children():
        stack.append(c)
return "\\n".join(lines)
'''
            data = await mcp.exec(src)
            print(data.get("result", {}).get("result", "") if data.get("status") == "success" else data)
            return
        if args.action == "logs":
            print(json.dumps(await mcp.cmd("get_log_messages", {"limit": 30, "severity": "error"}), indent=2)[:3000])
            return
        raise SystemExit(f"unknown action {args.action}")


if __name__ == "__main__":
    asyncio.run(main_async(sys.argv[1:]))
