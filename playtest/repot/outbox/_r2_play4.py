#!/usr/bin/env python3
import asyncio
import shutil
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from _mcp_ws import Mcp, connect

ROOT = Path(__file__).resolve().parent
HOME = ROOT / "REQ-20261211-anim-r2-home" / "shots"
ITEMS = ROOT / "REQ-20261211-anim-r2-items" / "shots"

async def save(mcp, dest):
    tmp = ROOT / "_live.png"
    data = await mcp.shot(tmp)
    dest.parent.mkdir(parents=True, exist_ok=True)
    if data.get("status") == "success":
        shutil.copyfile(tmp, dest)
        print("saved", dest.name, dest.stat().st_size)
    else:
        print("fail", data)

async def main():
    mcp = await connect()
    await mcp.handshake()
    print("close map X")
    await mcp.click(1615, 55)
    await asyncio.sleep(0.8)
    await save(mcp, HOME / "02c-after-map-close.png")

    print("Study door")
    await mcp.click(95, 530)
    await asyncio.sleep(1.4)
    await save(mcp, HOME / "04-journal-open.png")

    # Click around study for journal
    for pos in [(840, 520), (700, 400), (500, 360), (900, 360), (840, 300)]:
        await mcp.click(*pos)
        await asyncio.sleep(0.6)
        r = await mcp.exec(r"""
var j = root.find_child("JournalOverlay", true, false)
return "vis=" + str(j != null and (j as CanvasItem).visible)
""")
        print("pos", pos, (r.get("result") or {}).get("result"))
        if "vis=true" in str((r.get("result") or {}).get("result")):
            await save(mcp, HOME / "04-journal-open.png")
            break

    await mcp.key("escape")
    await asyncio.sleep(0.4)
    # back if in study
    await mcp.click(80, 520)
    await asyncio.sleep(0.8)
    await mcp.click(820, 200)
    await asyncio.sleep(1.0)
    print("START HERE")
    await mcp.click(1088, 168)
    await asyncio.sleep(2.5)
    await save(mcp, HOME / "05-pack-or-draft.png")
    await save(mcp, ITEMS / "01-spin-win-rim.png")
    await mcp.ws.close()

if __name__ == "__main__":
    asyncio.run(main())
