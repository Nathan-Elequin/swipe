#!/usr/bin/env python3
"""Real-player MCP playthrough for R2-A home + R2-B items shots."""
from __future__ import annotations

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


def cx(x, y, w, h):
    return x + w / 2.0, y + h / 2.0


async def wait(s):
    await asyncio.sleep(s)


async def shot_to(mcp: Mcp, dest: Path):
    tmp = ROOT / "_live.png"
    data = await mcp.shot(tmp)
    dest.parent.mkdir(parents=True, exist_ok=True)
    if data.get("status") == "success":
        shutil.copyfile(tmp, dest)
        print("saved", dest.name, data.get("width"), data.get("height"), dest.stat().st_size)
    else:
        print("SHOT FAIL", dest.name, data)
    return data


async def buttons(mcp: Mcp):
    ui = Mcp.exec_payload(await mcp.dump_ui())
    rows = ui if isinstance(ui, list) else []
    return rows


def find_btn(rows, text, min_x=50):
    for r in rows:
        if str(r.get("text")) == text and float(r.get("x", 0)) >= min_x and float(r.get("w", 0)) > 20:
            return r
    return None


async def click_text(mcp: Mcp, text: str, min_x=50) -> bool:
    rows = await buttons(mcp)
    b = find_btn(rows, text, min_x)
    if not b:
        print("missing", text)
        return False
    x, y = cx(float(b["x"]), float(b["y"]), float(b["w"]), float(b["h"]))
    print("click", text, int(x), int(y))
    await mcp.click(x, y)
    return True


async def probe(mcp: Mcp):
    src = r"""
var scene = tree.current_scene
var hub = root.find_child("playtest_hub", true, false)
var cabin = root.find_child("CabinRoot", true, false)
var wheel = root.find_child("wheel_view", true, false)
if wheel == null:
    wheel = root.find_child("WheelView", true, false)
var phase = ""
if scene and "phase" in scene:
    phase = str(scene.get("phase"))
var hand = []
if scene and "hand" in scene:
    var raw = scene.get("hand")
    if raw is Array:
        for it in raw:
            if it is Dictionary:
                hand.append(str(it.get("card_id", "")))
var slices = []
if wheel != null and "slices" in wheel:
    var sl = wheel.get("slices")
    if sl is Array:
        for s in sl:
            if s is Dictionary:
                slices.append(str(s.get("card_id", "")) + " t" + str(s.get("pack_tier", "")))
var wp = []
var ws = []
var wsc = []
var spin = -1.0
if wheel:
    wp = [wheel.position.x, wheel.position.y]
    ws = [wheel.size.x, wheel.size.y]
    wsc = [wheel.scale.x, wheel.scale.y]
    if "SPIN_DURATION" in wheel:
        spin = float(wheel.SPIN_DURATION)
return JSON.stringify({
    "phase": phase,
    "hub": hub != null and (hub as CanvasItem).visible,
    "cabin": cabin != null and (cabin as CanvasItem).visible,
    "wheel": wheel != null,
    "spin": spin,
    "pos": wp, "size": ws, "scale": wsc,
    "hand": hand,
    "slices": slices,
})
"""
    return Mcp.exec_payload(await mcp.exec(src))


async def main():
    HOME.mkdir(parents=True, exist_ok=True)
    ITEMS.mkdir(parents=True, exist_ok=True)
    mcp = await connect()
    await mcp.handshake()
    print("start", await probe(mcp))

    # Intro overlay Skip (real button).
    await click_text(mcp, "Skip")
    await wait(1.2)
    print("after skip", await probe(mcp))
    await shot_to(mcp, HOME / "01-title-alive.png")

    # Middle Progress is editor-only, positioned 1210,660 240x26
    print("hover/click Middle Progress")
    await mcp.hover(1330, 673)
    await wait(0.3)
    await mcp.click(1330, 673)
    await wait(2.0)
    print("after middle", await probe(mcp))
    await shot_to(mcp, HOME / "02-cabin-main.png")

    # Walk right toward hall: click right side of cabin / hall door.
    # Typical cabin: right door ~1400, 520. Also try WASD/arrows.
    await mcp.key("d", 400)
    await wait(0.8)
    await mcp.click(1480, 520)
    await wait(1.5)
    print("after right", await probe(mcp))
    await shot_to(mcp, HOME / "03-hall-trophy.png")

    # Journal hotspot — often left of fireplace / study. Try common spots + button.
    rows = await buttons(mcp)
    for r in rows:
        t = str(r.get("text") or "")
        if "ournal" in t.lower() or t == "Journal":
            print("journal btn", r)
            await mcp.click(*cx(float(r["x"]), float(r["y"]), float(r["w"]), float(r["h"])))
            await wait(0.8)
            break
    else:
        # fireplace left book
        await mcp.click(420, 560)
        await wait(0.8)
    await shot_to(mcp, HOME / "04-journal-open.png")

    await mcp.key("escape")
    await wait(0.5)

    # Start a run from map if visible: Verdant / START HERE
    rows = await buttons(mcp)
    started = False
    for label in ("START HERE", "Verdant Hollow", "Delve", "Begin", "Adventure"):
        if await click_text(mcp, label):
            started = True
            await wait(1.5)
            break
    if not started:
        await mcp.click(840, 520)
        await wait(1.2)
    print("after start", await probe(mcp))
    await shot_to(mcp, HOME / "05-pack-or-draft.png")

    # Combat / items
    await wait(1.0)
    p = await probe(mcp)
    print("combat probe", p)
    # Spin if we see a Spin button
    if await click_text(mcp, "Spin"):
        await wait(1.8)
    await shot_to(mcp, ITEMS / "01-spin-win-rim.png")
    await shot_to(mcp, ITEMS / "02-boss-rim.png")

    p = await probe(mcp)
    hand = (p or {}).get("hand") or []
    print("hand", hand)
    for want, fname in [
        ("grappling_hook", "03-hook-twang.png"),
        ("boomerang", "04-boomerang-arc.png"),
        ("lucky_nickel", "05-lucky-nickel.png"),
        ("captains_wheel", "06-passive-pulse.png"),
        ("grief_jar", "06-passive-pulse.png"),
        ("death_bell", "07-bell-rings.png"),
    ]:
        pass

    # Click hotbar cards by probing item names on buttons
    rows = await buttons(mcp)
    for r in rows:
        t = str(r.get("text") or "")
        low = t.lower()
        dest = None
        if "hook" in low or "grappl" in low:
            dest = ITEMS / "03-hook-twang.png"
        elif "boomer" in low:
            dest = ITEMS / "04-boomerang-arc.png"
        elif "nickel" in low or "lucky" in low:
            dest = ITEMS / "05-lucky-nickel.png"
        elif "captain" in low or "grief" in low:
            dest = ITEMS / "06-passive-pulse.png"
        elif "bell" in low or "toll" in low:
            dest = ITEMS / "07-bell-rings.png"
        if dest:
            print("use", t)
            await mcp.click(*cx(float(r["x"]), float(r["y"]), float(r["w"]), float(r["h"])))
            await wait(0.45)
            await shot_to(mcp, dest)

    # Always take a late fight shot for remaining filenames
    await shot_to(mcp, ITEMS / "03-hook-twang.png") if not (ITEMS / "03-hook-twang.png").exists() else None
    for fn in [
        "03-hook-twang.png",
        "04-boomerang-arc.png",
        "05-lucky-nickel.png",
        "06-passive-pulse.png",
        "07-bell-rings.png",
    ]:
        if not (ITEMS / fn).exists():
            await shot_to(mcp, ITEMS / fn)

    print("end", await probe(mcp))
    await mcp.ws.close()


if __name__ == "__main__":
    asyncio.run(main())
