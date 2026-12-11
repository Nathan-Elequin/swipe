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
    hs = await mcp.handshake()
    print("hs", hs.get("result"))
    stop = await mcp.cmd("stop_project", {})
    print("stop", stop)
    await asyncio.sleep(1.5)
    run = await mcp.cmd("run_project", {}, timeout=25)
    print("run", run)
    await asyncio.sleep(4)
    shot = await mcp.shot(OUT / "_restart.png")
    print("shot", shot)
    src = r"""
var scene = tree.current_scene
var names = []
if scene:
    for c in scene.get_children():
        names.append(str(c.name))
return JSON.stringify({"phase": str(scene.get("phase")) if scene and "phase" in scene else "", "n": names.size(), "names": names})
"""
    print("probe", json.dumps(Mcp.exec_payload(await mcp.exec(src)), indent=2)[:4000])
    ui = Mcp.exec_payload(await mcp.dump_ui())
    if isinstance(ui, list):
        for row in ui:
            if row.get("type") == "Button" and row.get("w", 0) > 40:
                print("btn", row.get("text"), "xy", row.get("x"), row.get("y"), "wh", row.get("w"), row.get("h"))
    logs = await mcp.cmd("get_log_messages", {"limit": 12, "severity": "error"})
    for m in (logs.get("result") or {}).get("messages") or []:
        t = str(m.get("type") or "")
        if "Parse" in t or "Failed to load" in t or "SCRIPT" in t:
            print("ERR", m.get("file"), m.get("line"), t)
    await mcp.ws.close()

if __name__ == "__main__":
    asyncio.run(main())
