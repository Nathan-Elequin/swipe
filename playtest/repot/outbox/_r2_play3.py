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
        print("fail", dest)
    return data

async def main():
    mcp = await connect()
    await mcp.handshake()
    print("space dismiss Nib")
    await mcp.key("space", 80)
    await asyncio.sleep(0.6)
    # Hover trophy board center
    await mcp.hover(840, 420)
    await asyncio.sleep(0.4)
    await save(mcp, HOME / "03-hall-trophy.png")
    await mcp.click(840, 480)
    await asyncio.sleep(0.5)
    await save(mcp, HOME / "03b-slot-click.png")

    # Back to main: left doorway
    print("back to main")
    await mcp.click(80, 520)
    await asyncio.sleep(1.3)
    await save(mcp, HOME / "02b-back-main.png")

    # Journal: books on shelf ~ 680, 255
    for pos in [(680, 255), (640, 250), (720, 250), (200, 430), (430, 200)]:
        print("try journal", pos)
        await mcp.click(*pos)
        await asyncio.sleep(0.7)
        await save(mcp, HOME / "04-journal-open.png")
        # if overlay opened, dump a marker via exec
        src = r"""
var j = root.find_child("JournalOverlay", true, false)
if j == null:
    j = root.find_child("journal_overlay", true, false)
var vis = j != null and (j as CanvasItem).visible
return "journal=" + str(vis)
"""
        r = await mcp.exec(src)
        print("journal?", (r.get("result") or {}).get("result"))
        if "journal=true" in str((r.get("result") or {}).get("result")):
            break
        await mcp.key("escape")
        await asyncio.sleep(0.3)

    await mcp.key("escape")
    await asyncio.sleep(0.4)
    # Wall map
    await mcp.click(820, 200)
    await asyncio.sleep(1.0)
    await save(mcp, HOME / "04c-held-map.png")
    # START HERE around 980, 160
    await mcp.click(1020, 155)
    await asyncio.sleep(2.5)
    await save(mcp, HOME / "05-pack-or-draft.png")
    await mcp.ws.close()

if __name__ == "__main__":
    asyncio.run(main())
