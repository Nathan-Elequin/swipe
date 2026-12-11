#!/usr/bin/env python3
import asyncio
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from _mcp_ws import connect

OUT = Path(__file__).resolve().parent


async def main():
    mcp = await connect()
    hs = await mcp.handshake()
    print("handshake", json.dumps(hs, indent=2)[:800])
    logs = await mcp.cmd("get_log_messages", {"limit": 8, "severity": "error"})
    print("logs", json.dumps(logs)[:600])
    st = await mcp.cmd("get_runtime_state", {"select": "none", "paths": ["/root"]}, timeout=15)
    print("runtime", json.dumps(st)[:800])
    if st.get("status") == "error":
        print("starting play...")
        run = await mcp.cmd("run_project", {}, timeout=20)
        print("run_project", run)
        await asyncio.sleep(3)
    shot = await mcp.shot(OUT / "_probe.png")
    print("shot", shot)
    probe = await mcp.probe()
    print("probe", json.dumps(probe, indent=2)[:2000])
    ui = await mcp.dump_ui()
    print("ui", json.dumps(ui, indent=2)[:4000])
    await mcp.ws.close()


if __name__ == "__main__":
    asyncio.run(main())
