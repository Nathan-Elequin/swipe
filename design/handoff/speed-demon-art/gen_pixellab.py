"""PixelLab batch for Speed Demon still + facing idle + Enter chips.

Run from anywhere. Token: env PIXELLAB_API_TOKEN. Never logs the token.
"""
from __future__ import annotations

import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
PL_DIR = ROOT / "design" / "handoff" / "CURSOR-AGENT" / "pixellab"
RUN = Path(__file__).resolve().parent / "pl-run"
os.environ["PL_RUN_DIR"] = str(RUN)
os.environ.setdefault("PL_BUDGET", "18")
RUN.mkdir(parents=True, exist_ok=True)
(RUN / "raw").mkdir(exist_ok=True)
(RUN / "init").mkdir(exist_ok=True)
(RUN / "work").mkdir(exist_ok=True)

sys.path.insert(0, str(PL_DIR))
import pl  # noqa: E402
from clean import clean, x  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

pl.LOG = str(RUN / "calls.log")
FLOOR = 200

STILL_DESC = (
    "full body red-skinned arch-demon with curved black horns and black sunglasses "
    "driving a hot cherry-red convertible sports car facing right, sitting in the driver's seat, "
    "green toxic exhaust smoke puffing from the rear tailpipe, chrome wheels, "
    "three-quarter side view, high detail pixel art monster, clean readable silhouette, "
    "crisp 1px dark outline, 3-4 tone shading lit from upper left, dark fantasy dungeon game, no text"
)
CHIP_DESC = (
    "tiny gold game UI glyph, a downward gold arrow dropping into a gold circular wheel ring, "
    "bold simple shapes like a keyword icon, 1px dark outline, no background, no letters, no numbers"
)
IDLE_ACT = (
    "the convertible idles in place facing right: the car body bounces one pixel, "
    "green toxic exhaust puffs grow and shrink from the tailpipe, sunglasses glint, "
    "keep the same character design, arch-demon with sunglasses in the red car"
)


def make_init(path: Path, size: int = 64) -> Path:
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # car body
    d.rounded_rectangle((6, 34, 54, 52), radius=4, fill=(180, 32, 28, 255))
    d.polygon([(14, 34), (22, 22), (40, 22), (50, 34)], fill=(200, 40, 32, 255))
    # wheels
    d.ellipse((12, 46, 22, 56), fill=(16, 14, 12, 255))
    d.ellipse((40, 46, 50, 56), fill=(16, 14, 12, 255))
    d.ellipse((15, 49, 19, 53), fill=(180, 180, 190, 255))
    d.ellipse((43, 49, 47, 53), fill=(180, 180, 190, 255))
    # windshield
    d.polygon([(24, 24), (38, 24), (42, 34), (26, 34)], fill=(80, 140, 170, 255))
    # demon head
    d.ellipse((28, 10, 42, 26), fill=(140, 36, 28, 255))
    d.polygon([(30, 12), (28, 4), (33, 12)], fill=(24, 18, 16, 255))
    d.polygon([(40, 12), (42, 4), (37, 12)], fill=(24, 18, 16, 255))
    # sunglasses
    d.rectangle((29, 16, 41, 20), fill=(16, 14, 12, 255))
    d.rectangle((30, 17, 34, 19), fill=(80, 90, 110, 255))
    d.rectangle((36, 17, 40, 19), fill=(80, 90, 110, 255))
    # exhaust green
    d.ellipse((52, 38, 62, 50), fill=(80, 180, 70, 255))
    d.ellipse((56, 34, 63, 44), fill=(120, 200, 90, 180))
    im.save(path)
    return path


def make_chip_init(path: Path, size: int = 48) -> Path:
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    gold = (255, 216, 74, 255)
    ink = (16, 14, 12, 255)
    d.ellipse((8, 14, 40, 44), outline=ink, width=3)
    d.ellipse((11, 17, 37, 41), outline=gold, width=3)
    d.polygon([(24, 4), (32, 16), (16, 16)], fill=gold, outline=ink)
    d.rectangle((22, 14, 26, 28), fill=gold)
    im.save(path)
    return path


def pix(desc, w, h, prefix, seed, init=None, init_s=150, **kw):
    b0 = pl.balance()
    if b0 - 1 < FLOOR:
        print(f"STOP: balance {b0} below floor {FLOOR}")
        return []
    p = {
        "description": desc,
        "image_size": {"width": w, "height": h},
        "no_background": True,
        "color_image": pl.b64(pl.palette_img()),
        "text_guidance_scale": 8,
        "seed": seed,
        "outline": "single color black outline",
        "shading": "medium shading",
        "detail": "medium detail",
        "view": "side",
        "direction": "east",
    }
    p.update(kw)
    if init is not None:
        p["init_image"] = pl.b64(str(init) if not isinstance(init, str) else init)
        p["init_image_strength"] = init_s
    return pl.call("/create-image-pixflux", p, str(RUN / "raw" / prefix), FLOOR)


def anim(base, action, prefix, seed=11, n=4):
    b0 = pl.balance()
    if b0 - 1 < FLOOR:
        print(f"STOP: balance {b0} below floor {FLOOR}")
        return []
    p = {
        "first_frame": pl.b64(str(base)),
        "action": action,
        "frame_count": n,
        "no_background": True,
        "seed": seed,
    }
    return pl.call("/animate-with-text-v3", p, str(RUN / "raw" / prefix), FLOOR)


def ship_16_4x(src: Path, dest: Path, native: int = 16) -> None:
    im = Image.open(src).convert("RGBA")
    cl = clean(im, target=native, outline=True)
    dest.parent.mkdir(parents=True, exist_ok=True)
    x(cl, 4).save(dest)
    cl.save(RUN / "work" / (dest.stem + "_n16.png"))


def main():
    print("balance", pl.balance())
    init = make_init(RUN / "init" / "speed_demon_64.png")
    chip_init = make_chip_init(RUN / "init" / "kw_enter_48.png")

    stills = []
    for seed, strength in ((11, 140), (27, 160), (43, 120)):
        stills.append(pix(STILL_DESC, 64, 64, f"still_s{seed}", seed, init=init, init_s=strength))
    print("stills", stills)

    faces = []
    for seed in (19, 37):
        faces.append(pix(STILL_DESC, 64, 64, f"face_s{seed}", seed, init=init, init_s=150))
    print("faces", faces)

    chips = []
    for seed in (5, 13):
        chips.append(pix(CHIP_DESC, 48, 48, f"chip_s{seed}", seed, init=chip_init, init_s=180, view="high angle"))
    print("chips", chips)

    # animate from first successful face, else first still
    face_file = None
    for group in faces + stills:
        if group:
            face_file = group[0]
            break
    anim_files = []
    if face_file:
        anim_files = anim(face_file, IDLE_ACT, "idle_s11", seed=11, n=4)
    print("anim", anim_files)
    print("balance_after", pl.balance())
    print("DONE_LISTS", {"stills": stills, "faces": faces, "chips": chips, "anim": anim_files})


if __name__ == "__main__":
    main()
