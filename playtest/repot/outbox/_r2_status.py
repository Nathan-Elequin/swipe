#!/usr/bin/env python3
import asyncio
import json
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from _mcp_ws import connect

async def main():
    mcp = await connect()
    await mcp.handshake()
    logs = await mcp.cmd("get_log_messages", {"limit": 40, "severity": "error"})
    msgs = (logs.get("result") or {}).get("messages") or []
    print("error_count", len(msgs))
    for m in msgs[-25:]:
        print(f"{m.get('file')}:{m.get('line')} {m.get('type')} {m.get('message')}")
    st = await mcp.cmd("get_runtime_state", {"select": "none", "paths": ["/root"]}, timeout=10)
    print("runtime", json.dumps(st)[:500])
    if st.get("status") == "success":
        shot = await mcp.shot(Path(__file__).resolve().parent / "_probe2.png")
        print("shot", shot)
        probe = await mcp.probe()
        print("probe", json.dumps(probe)[:1500])
    await mcp.ws.close()

if __name__ == "__main__":
    asyncio.run(main())
