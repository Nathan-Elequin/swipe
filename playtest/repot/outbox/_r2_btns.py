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
    ui = Mcp.exec_payload(await mcp.dump_ui())
    if isinstance(ui, list):
        for row in ui:
            if row.get("type") in ("Button", "Label") and float(row.get("w", 0)) > 20:
                print(f"{row.get('text')!r:40} {row.get('name'):20} xy={int(row.get('x')):4},{int(row.get('y')):4} {int(row.get('w'))}x{int(row.get('h'))}")
    await mcp.ws.close()

if __name__ == "__main__":
    asyncio.run(main())
