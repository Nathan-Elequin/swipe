#!/usr/bin/env python3
"""Godot editor MCP websocket client (127.0.0.1:6550). Injected input only."""
from __future__ import annotations

import asyncio
import base64
import json
import time
import uuid
from pathlib import Path

import websockets

URI = "ws://127.0.0.1:6550"


class Mcp:
    def __init__(self, ws):
        self.ws = ws

    async def cmd(self, command: str, params: dict | None = None, timeout: float = 45.0) -> dict:
        msg_id = str(uuid.uuid4())
        payload = {"id": msg_id, "command": command, "params": params or {}}
        await self.ws.send(json.dumps(payload))
        deadline = time.monotonic() + timeout
        while True:
            remaining = deadline - time.monotonic()
            if remaining <= 0:
                raise TimeoutError(f"{command} timed out after {timeout}s")
            raw = await asyncio.wait_for(self.ws.recv(), timeout=remaining)
            data = json.loads(raw)
            if str(data.get("id")) != msg_id:
                continue
            return data

    async def handshake(self) -> dict:
        return await self.cmd("mcp_handshake", {"server_version": "cherry-repot"})

    async def exec(self, source: str, timeout: float = 28.0) -> dict:
        return await self.cmd("exec_run", {"source": source}, timeout=timeout)

    @staticmethod
    def exec_payload(data: dict):
        res = (data.get("result") or {}).get("result")
        if isinstance(res, str):
            s = res.strip()
            if s.startswith("{") or s.startswith("["):
                try:
                    return json.loads(s)
                except json.JSONDecodeError:
                    return res
        return res

    async def shot(self, path: Path, max_width: int = 1680) -> dict:
        data = await self.cmd("capture_game_screenshot", {"max_width": max_width}, timeout=20.0)
        if data.get("status") != "success":
            return data
        result = data.get("result") or {}
        b64 = result.get("image_base64") or ""
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(base64.b64decode(b64))
        return {
            "status": "success",
            "width": result.get("width"),
            "height": result.get("height"),
            "path": str(path),
            "bytes": path.stat().st_size,
        }

    async def click(self, x: float, y: float) -> dict:
        src = f"""
var vp = root.get_viewport()
var pos = Vector2({float(x)}, {float(y)})
var motion = InputEventMouseMotion.new()
motion.position = pos
motion.global_position = pos
vp.push_input(motion)
var press = InputEventMouseButton.new()
press.button_index = MOUSE_BUTTON_LEFT
press.pressed = true
press.position = pos
press.global_position = pos
press.button_mask = MOUSE_BUTTON_MASK_LEFT
vp.push_input(press)
var rel = InputEventMouseButton.new()
rel.button_index = MOUSE_BUTTON_LEFT
rel.pressed = false
rel.position = pos
rel.global_position = pos
rel.button_mask = 0
vp.push_input(rel)
return [pos.x, pos.y]
"""
        return await self.exec(src)

    async def hover(self, x: float, y: float) -> dict:
        src = f"""
var vp = root.get_viewport()
var pos = Vector2({float(x)}, {float(y)})
var motion = InputEventMouseMotion.new()
motion.position = pos
motion.global_position = pos
vp.push_input(motion)
return [pos.x, pos.y]
"""
        return await self.exec(src)

    async def key(self, name: str, duration_ms: int = 40) -> dict:
        return await self.cmd(
            "execute_input_sequence",
            {"inputs": [{"key": name, "start_ms": 0, "duration_ms": duration_ms}]},
            timeout=20.0,
        )

    async def dump_ui(self) -> dict:
        src = r"""
var out = []
var n = 0
var stack = [root]
while not stack.is_empty() and n < 400:
    var node = stack.pop_back()
    n += 1
    for c in node.get_children():
        stack.append(c)
    if node is Control:
        var c = node as Control
        if not c.visible:
            continue
        var r = c.get_global_rect()
        if r.size.x < 8 or r.size.y < 8:
            continue
        var text = ""
        if c is Button:
            text = str((c as Button).text)
        elif c is Label:
            text = str((c as Label).text)
        elif "text" in c:
            text = str(c.get("text"))
        if text == "" and not (c is Button):
            continue
        out.append({
            "name": str(c.name),
            "type": c.get_class(),
            "text": text.substr(0, 80),
            "x": r.position.x,
            "y": r.position.y,
            "w": r.size.x,
            "h": r.size.y,
        })
return JSON.stringify(out)
"""
        return await self.exec(src)

    async def probe(self) -> dict:
        src = r"""
var scene = tree.current_scene
var names = []
if scene != null:
    for c in scene.get_children():
        names.append(str(c.name) + ":" + c.get_class())
var wheel = root.find_child("wheel_view", true, false)
var hub = root.find_child("playtest_hub", true, false)
var cabin = root.find_child("HomeCabin", true, false)
if cabin == null:
    cabin = root.find_child("home_cabin", true, false)
var journal = root.find_child("JournalOverlay", true, false)
var phase = ""
if scene != null and "phase" in scene:
    phase = str(scene.get("phase"))
var hand = []
if scene != null and "hand" in scene:
    var raw = scene.get("hand")
    if raw is Array:
        for it in raw:
            if it is Dictionary:
                hand.append(str(it.get("card_id", it.get("id", ""))))
            else:
                hand.append(str(it))
var slices = []
if wheel != null and "slices" in wheel:
    var sl = wheel.get("slices")
    if sl is Array:
        for s in sl:
            if s is Dictionary:
                slices.append(str(s.get("card_id", "")) + ":" + str(s.get("pack_tier", s.get("tier", ""))))
var d = {
    "scene": str(scene) if scene else "",
    "phase": phase,
    "children": names,
    "hub_visible": hub != null and (hub as CanvasItem).visible,
    "cabin": str(cabin.name) if cabin else "",
    "journal": str(journal.name) if journal else "",
    "wheel": wheel != null,
    "wheel_pos": [wheel.position.x, wheel.position.y] if wheel else [],
    "wheel_size": [wheel.size.x, wheel.size.y] if wheel else [],
    "wheel_scale": [wheel.scale.x, wheel.scale.y] if wheel else [],
    "spin": float(wheel.SPIN_DURATION) if wheel else -1.0,
    "hand": hand,
    "slices": slices,
}
return JSON.stringify(d)
"""
        return await self.exec(src)


async def connect() -> Mcp:
    ws = await websockets.connect(URI, max_size=32 * 1024 * 1024)
    return Mcp(ws)
