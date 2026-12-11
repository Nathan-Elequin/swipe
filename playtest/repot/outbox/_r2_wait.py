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
    for i in range(12):
        st = await mcp.cmd("get_runtime_state", {"select": "none", "paths": ["/root"]}, timeout=12)
        status = st.get("status")
        print(i, status, (st.get("error") or {}).get("code"), (st.get("result") or {}).get("scene"))
        if status == "success":
            break
        await asyncio.sleep(2)
    else:
        logs = await mcp.cmd("get_log_messages", {"limit": 15, "severity": "error"})
        for m in (logs.get("result") or {}).get("messages") or []:
            print("ERR", m.get("file"), m.get("line"), str(m.get("type"))[:200])
        await mcp.ws.close()
        return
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
var hub = scene.get_node_or_null("playtest_hub") if scene else null
return JSON.stringify({"phase": phase, "n": names.size(), "names": names, "has_hub": hub != null})
"""
    print("probe", json.dumps(Mcp.exec_payload(await mcp.exec(src)), indent=2)[:5000])
    logs = await mcp.cmd("get_log_messages", {"limit": 12, "severity": "error"})
    for m in (logs.get("result") or {}).get("messages") or []:
        t = str(m.get("type") or "")
        if "Parse" in t or "Failed to load" in t:
            print("ERR", m.get("file"), m.get("line"), t[:200])
    await mcp.ws.close()

if __name__ == "__main__":
    asyncio.run(main())
