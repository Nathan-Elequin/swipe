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
    st = await mcp.cmd("get_runtime_state", {"select": "none", "paths": ["/root"]}, timeout=15)
    print("runtime", st.get("status"), (st.get("error") or st.get("result") or {}).get("scene") or st.get("error"))
    if st.get("status") != "success":
        print("waiting...")
        await asyncio.sleep(8)
        st = await mcp.cmd("get_runtime_state", {"select": "none", "paths": ["/root"]}, timeout=15)
        print("runtime2", st.get("status"), st)
    shot = await mcp.shot(OUT / "_restart.png")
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
return JSON.stringify({"phase": phase, "n": names.size(), "names": names})
"""
    print("probe", json.dumps(Mcp.exec_payload(await mcp.exec(src)), indent=2)[:5000])
    ui = Mcp.exec_payload(await mcp.dump_ui())
    if isinstance(ui, list):
        for row in ui:
            if row.get("type") == "Button" and float(row.get("w", 0)) > 50 and float(row.get("x", 0)) > 10:
                print("btn", row.get("text"), "xy", int(row.get("x")), int(row.get("y")))
    await mcp.ws.close()

if __name__ == "__main__":
    asyncio.run(main())
