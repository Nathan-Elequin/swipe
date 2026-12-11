#!/usr/bin/env python3
import asyncio
import json
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from _mcp_ws import Mcp, connect

OUT = Path(__file__).resolve().parent

async def main():
    mcp = await connect()
    await mcp.handshake()
    src = r"""
var kids = []
var scene = tree.current_scene
if scene != null:
    for c in scene.get_children():
        var vis = true
        if c is CanvasItem:
            vis = (c as CanvasItem).visible
        kids.append(str(c.name) + " " + c.get_class() + " vis=" + str(vis))
var tweens = tree.get_processed_tweens()
var looping = 0
for tw in tweens:
    if tw.get_loops() < 0 or tw.get_loops() > 1:
        looping += 1
var rm = false
if scene != null and "reduce_motion" in scene:
    rm = bool(scene.get("reduce_motion"))
return JSON.stringify({
    "kids": kids,
    "tween_count": tweens.size(),
    "looping": looping,
    "reduce_motion": rm,
    "child_count": scene.get_child_count() if scene else -1,
})
"""
    print(json.dumps(Mcp.exec_payload(await mcp.exec(src)), indent=2)[:8000])
    await mcp.key("escape")
    await asyncio.sleep(0.6)
    shot = await mcp.shot(OUT / "_after_esc.png")
    print("after_esc", shot)
    await mcp.click(840, 980)
    await asyncio.sleep(0.5)
    shot2 = await mcp.shot(OUT / "_after_new.png")
    print("after_new", shot2)
    logs = await mcp.cmd("get_log_messages", {"limit": 15, "severity": "error"})
    for m in (logs.get("result") or {}).get("messages") or []:
        print(f"{m.get('file')}:{m.get('line')} {m.get('type')}")
    await mcp.ws.close()

if __name__ == "__main__":
    asyncio.run(main())
