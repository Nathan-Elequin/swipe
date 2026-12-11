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
    print("rescan", await mcp.cmd("rescan_filesystem", {}, timeout=70))
    print("stop", await mcp.cmd("stop_project", {}))
    await asyncio.sleep(2)
    print("run", await mcp.cmd("run_project", {}, timeout=25))
    await asyncio.sleep(10)
    st = await mcp.cmd("get_runtime_state", {"select": "none", "paths": ["/root"]}, timeout=15)
    print("runtime", st.get("status"), (st.get("result") or {}).get("scene"))
    shot = await mcp.shot(OUT / "_reboot2.png")
    print("shot", shot)
    src = r"""
var scene = tree.current_scene
var names = []
if scene:
    for c in scene.get_children():
        names.append(str(c.name))
var phase = ""
if scene and "phase" in scene:
    phase = str(scene.get("phase"))
return JSON.stringify({"phase": phase, "n": names.size(), "names": names, "has_hub": scene.get_node_or_null("playtest_hub") != null if scene else false})
"""
    print("probe", json.dumps(Mcp.exec_payload(await mcp.exec(src)), indent=2)[:4000])
    logs = await mcp.cmd("get_log_messages", {"limit": 20, "severity": "error"})
    for m in (logs.get("result") or {}).get("messages") or []:
        t = str(m.get("type") or "")
        if "Parse" in t or "Failed to load" in t:
            print("ERR", m.get("file"), m.get("line"), t[:180])
    await mcp.ws.close()

if __name__ == "__main__":
    asyncio.run(main())
