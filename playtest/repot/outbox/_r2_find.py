#!/usr/bin/env python3
import asyncio
import json
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from _mcp_ws import Mcp, connect

SRC = r"""
var hits = []
var stack = [root]
var n = 0
while not stack.is_empty() and n < 2500:
    var node = stack.pop_back()
    n += 1
    for c in node.get_children():
        stack.append(c)
    var nm = str(node.name).to_lower()
    if nm.find("hub") >= 0 or nm.find("title") >= 0 or nm.find("wheel") >= 0 or nm.find("menu") >= 0 or nm.find("cabin") >= 0 or nm.find("playtest") >= 0:
        var vis = true
        if node is CanvasItem:
            vis = (node as CanvasItem).visible
        hits.append(str(node.get_path()) + " vis=" + str(vis) + " " + node.get_class())
return JSON.stringify({"n": n, "hits": hits})
"""

async def main():
    mcp = await connect()
    await mcp.handshake()
    data = Mcp.exec_payload(await mcp.exec(SRC))
    print(json.dumps(data, indent=2)[:12000])
    await mcp.ws.close()

if __name__ == "__main__":
    asyncio.run(main())
