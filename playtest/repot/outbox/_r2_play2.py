#!/usr/bin/env python3
import asyncio
import json
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from _mcp_ws import Mcp, connect

ROOT = Path(__file__).resolve().parent
HOME = ROOT / "REQ-20261211-anim-r2-home" / "shots"
ITEMS = ROOT / "REQ-20261211-anim-r2-items" / "shots"


def cx(r):
    return float(r["x"]) + float(r["w"]) / 2, float(r["y"]) + float(r["h"]) / 2


async def save(mcp, dest):
    tmp = ROOT / "_live.png"
    data = await mcp.shot(tmp)
    dest.parent.mkdir(parents=True, exist_ok=True)
    if data.get("status") == "success":
        shutil.copyfile(tmp, dest)
        print("saved", dest.name, dest.stat().st_size)
    else:
        print("fail", dest.name, data)
    return data


async def btns(mcp):
    ui = Mcp.exec_payload(await mcp.dump_ui())
    return ui if isinstance(ui, list) else []


async def click_label(mcp, text):
    for r in await btns(mcp):
        if str(r.get("text")) == text and float(r.get("x", 0)) > 20 and float(r.get("w", 0)) > 20:
            x, y = cx(r)
            print("click", text, int(x), int(y), r.get("name"))
            await mcp.click(x, y)
            return True
    print("no", text)
    return False


async def main():
    mcp = await connect()
    await mcp.handshake()
    HOME.mkdir(parents=True, exist_ok=True)
    ITEMS.mkdir(parents=True, exist_ok=True)

    # Cabin fireplace is live. Hover left door, then right door.
    print("hover left door")
    await mcp.hover(90, 520)
    await asyncio.sleep(0.4)
    await save(mcp, HOME / "02-cabin-main.png")

    print("click right door to hall")
    await mcp.hover(1580, 500)
    await asyncio.sleep(0.25)
    await mcp.click(1580, 500)
    await asyncio.sleep(1.4)
    await save(mcp, HOME / "03-hall-trophy.png")

    # If still in main, try walking right with D then click.
    await mcp.key("d", 600)
    await asyncio.sleep(0.8)
    await mcp.click(1620, 480)
    await asyncio.sleep(1.2)
    await save(mcp, HOME / "03-hall-trophy.png")

    # Journal: shelf books ~ center-left wall 700, 280 or radio/journal hotspot
    print("journal shelf")
    await mcp.click(620, 280)
    await asyncio.sleep(0.9)
    await save(mcp, HOME / "04-journal-open.png")
    await mcp.key("escape")
    await asyncio.sleep(0.4)

    # Open wall map
    print("open wall map")
    await mcp.click(820, 210)
    await asyncio.sleep(1.0)
    await save(mcp, HOME / "04b-map.png")
    # START HERE banner ~ 900, 180 on map
    await mcp.click(980, 175)
    await asyncio.sleep(2.2)
    await save(mcp, HOME / "05-pack-or-draft.png")

    rows = await btns(mcp)
    for r in rows:
        t = str(r.get("text") or "")
        if t in ("Spin", "Take", "Skip", "Keep", "Pick", "Delve", "START HERE") and float(r.get("x", 0)) > 40:
            print("visible", t, int(r["x"]), int(r["y"]), int(r["w"]), int(r["h"]))

    await mcp.ws.close()

if __name__ == "__main__":
    asyncio.run(main())
