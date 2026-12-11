#!/usr/bin/env python3
import asyncio
import json
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from _mcp_ws import Mcp, connect

async def main():
    mcp = await connect()
    await mcp.handshake()
    ui = await mcp.dump_ui()
    print("ui", json.dumps(Mcp.exec_payload(ui), indent=2)[:15000])
    probe = await mcp.probe()
    print("probe", json.dumps(Mcp.exec_payload(probe), indent=2)[:4000])
    await mcp.ws.close()

if __name__ == "__main__":
    asyncio.run(main())
