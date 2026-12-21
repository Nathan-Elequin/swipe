"""Stand-in art for the "Designed with" cabinet in the workshop (B04).

A small glass-fronted wall cabinet, drawn at native size and scaled 4x like every cabin
prop. Writes designed_cabinet.png (28x34 native) and designed_cabinet_hover.png (30x36
native, one pixel of warm rim all round, the cabin's hover convention).
Replace with painted art when it exists; keep the sizes or update data/cabin-layout.json.

Run from the repo root:  py tools/art/make_designed_cabinet.py
"""
import os
from PIL import Image

OUT = "assets/dungeon/home/props"
PX = 4
W, H = 28, 34

OUTLINE = (34, 22, 14, 255)
WOOD = (107, 74, 44, 255)
WOOD_HI = (140, 100, 60, 255)
WOOD_LO = (78, 52, 30, 255)
GLASS = (46, 58, 62, 255)
GLASS_HI = (88, 112, 118, 255)
SHELF = (122, 86, 50, 255)
BRASS = (232, 195, 106, 255)
RIM = (246, 214, 140, 255)


def cabinet() -> Image.Image:
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    p = im.load()
    for y in range(H):
        for x in range(W):
            edge = x in (0, W - 1) or y in (0, H - 1)
            p[x, y] = OUTLINE if edge else WOOD
    # top cap and base, a shade lighter / darker
    for x in range(1, W - 1):
        p[x, 1] = WOOD_HI
        p[x, 2] = WOOD_HI
        p[x, H - 2] = WOOD_LO
        p[x, H - 3] = WOOD_LO
    # brass plaque under the cap
    for x in range(10, 18):
        p[x, 4] = BRASS
        p[x, 5] = BRASS
    # glass doors: two panes split by a middle stile
    for y in range(7, H - 4):
        for x in range(3, W - 3):
            if x in (13, 14):
                p[x, y] = WOOD_LO
            elif y in (7, H - 5) or x in (3, W - 4):
                p[x, y] = OUTLINE
            else:
                p[x, y] = GLASS
    # two shelves seen through the glass
    for sy in (15, 22):
        for x in range(4, W - 4):
            if x not in (13, 14):
                p[x, sy] = SHELF
    # a glint on each pane
    for x, y in ((5, 9), (6, 10), (16, 9), (17, 10)):
        p[x, y] = GLASS_HI
    # knobs
    p[12, 18] = BRASS
    p[15, 18] = BRASS
    return im


def hover(base: Image.Image) -> Image.Image:
    im = Image.new("RGBA", (W + 2, H + 2), (0, 0, 0, 0))
    p = im.load()
    for y in range(H + 2):
        for x in range(W + 2):
            if x in (0, W + 1) or y in (0, H + 1):
                p[x, y] = RIM
    im.paste(base, (1, 1), base)
    return im


def up(im: Image.Image) -> Image.Image:
    return im.resize((im.width * PX, im.height * PX), Image.NEAREST)


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    base = cabinet()
    up(base).save(os.path.join(OUT, "designed_cabinet.png"))
    up(hover(base)).save(os.path.join(OUT, "designed_cabinet_hover.png"))
    print("wrote designed_cabinet.png and designed_cabinet_hover.png")


if __name__ == "__main__":
    main()
