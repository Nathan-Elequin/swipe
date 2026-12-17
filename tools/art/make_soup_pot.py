"""Stand-in pixel art for Bartleby's soup pot (rest room between dungeons).

Draws every sprite at native size; the game scales them 4x with nearest filtering.
Replace any PNG in assets/dungeon/home/soup/ with real art of the same size and this
script is no longer needed.  Run from the repo root:  py tools/art/make_soup_pot.py
"""
import math
import os
import random

from PIL import Image

OUT = "assets/dungeon/home/soup"
INK = (16, 14, 12, 255)
IRON = [(22, 20, 26), (36, 34, 44), (54, 52, 66), (78, 76, 94), (112, 110, 130)]
SOUP = [(44, 92, 40), (72, 138, 46), (116, 184, 58), (176, 222, 92), (228, 248, 160)]
WOOD = [(58, 34, 22), (92, 54, 32), (132, 82, 46), (172, 116, 66)]
FIRE = [(150, 40, 24), (222, 92, 32), (248, 168, 52), (255, 232, 140)]
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

W, H = 76, 80
CX = 38.0
RIM_Y, RIM_RX, RIM_RY = 20.0, 30.0, 7.0
BODY_Y, BODY_RX, BODY_RY = 42.0, 34.0, 26.0


def new(w=W, h=H):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def ramp(pal, v, x, y):
    """v 0..1 to a palette step, dithered so it reads as hand-placed pixels."""
    v = max(0.0, min(0.999, v)) * (len(pal) - 1)
    i = int(v)
    if (v - i) > (BAYER[y % 4][x % 4] + 0.5) / 16.0:
        i += 1
    return pal[min(i, len(pal) - 1)] + (255,)


def inside(x, y, cx, cy, rx, ry):
    return ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2


def outline(im):
    src = im.copy()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if src.getpixel((x, y))[3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src.getpixel((nx, ny))[3]:
                    im.putpixel((x, y), INK)
                    break
    return im


def pot_back():
    im = new()
    for y in range(H):
        for x in range(W):
            if inside(x, y, CX, RIM_Y, RIM_RX + 3, RIM_RY + 3) <= 1:
                im.putpixel((x, y), ramp(IRON, 0.62 - 0.4 * (x / W), x, y))
            if inside(x, y, CX, RIM_Y, RIM_RX, RIM_RY) <= 1:
                im.putpixel((x, y), IRON[0] + (255,))
    return outline(im)


def soup(f, frames=4):
    """The surface. Slow swirl plus bubbles that swell and pop over the loop."""
    im = new()
    rnd = random.Random(11)
    bubbles = [(rnd.uniform(-0.75, 0.75), rnd.uniform(-0.6, 0.6), rnd.randrange(frames), rnd.choice([1.6, 2.2, 3.0])) for _ in range(9)]
    for y in range(H):
        for x in range(W):
            d = inside(x, y, CX, RIM_Y + 1.5, RIM_RX - 1, RIM_RY - 1)
            if d > 1:
                continue
            ux = (x + 0.5 - CX) / RIM_RX
            uy = (y + 0.5 - RIM_Y - 1.5) / RIM_RY
            a = math.atan2(uy, ux) + f * (math.tau / frames)
            swirl = 0.5 + 0.5 * math.sin(a * 2 + math.hypot(ux, uy) * 7.0)
            im.putpixel((x, y), ramp(SOUP, 0.22 + 0.4 * swirl - 0.16 * d, x, y))
    for bx, by, phase, r in bubbles:
        age = (f + phase) % frames
        if age == frames - 1:
            continue
        rr = r * (0.5 + 0.3 * age)
        px, py = CX + bx * (RIM_RX - 5), RIM_Y + 1.5 + by * (RIM_RY - 2)
        for y in range(H):
            for x in range(W):
                if inside(x, y, CX, RIM_Y + 1.5, RIM_RX - 1, RIM_RY - 1) > 1:
                    continue
                d = math.hypot(x + 0.5 - px, (y + 0.5 - py) * 1.2)
                if d <= rr:
                    im.putpixel((x, y), (SOUP[4] if d < rr * 0.5 else SOUP[3]) + (255,))
    return im


# "SOUP", painted on a plank tied to the front, so there can be no confusion.
FONT = {
    "S": ["1111", "1000", "1111", "0001", "1111"],
    "O": ["1111", "1001", "1001", "1001", "1111"],
    "U": ["1001", "1001", "1001", "1001", "1111"],
    "P": ["1111", "1001", "1111", "1000", "1000"],
}


def pot_front():
    im = new()
    # feet
    for fx in (15, 57):
        for y in range(58, 75):
            for x in range(fx - 1, fx + 6):
                im.putpixel((x, y), ramp(IRON, 0.5 - 0.06 * (x - fx), x, y))
    for y in range(H):
        for x in range(W):
            d = inside(x, y, CX, BODY_Y, BODY_RX, BODY_RY)
            if d <= 1 and y >= RIM_Y:
                if y < RIM_Y + 8 and inside(x, y, CX, RIM_Y, RIM_RX, RIM_RY) <= 1:
                    continue
                nx = (x + 0.5 - CX) / BODY_RX
                ny = (y + 0.5 - BODY_Y) / BODY_RY
                light = 0.62 - 0.45 * nx - 0.3 * ny - 0.28 * d
                # firelight from below
                glow = max(0.0, ny - 0.55) * 1.5
                c = ramp(IRON, light, x, y)
                if glow > (BAYER[y % 4][x % 4] + 1) / 12.0:
                    c = (116, 58, 38, 255)
                im.putpixel((x, y), c)
    # front lip of the rim
    for y in range(H):
        for x in range(W):
            if inside(x, y, CX, RIM_Y, RIM_RX + 3, RIM_RY + 3) <= 1 < inside(x, y, CX, RIM_Y, RIM_RX, RIM_RY) and y >= RIM_Y:
                im.putpixel((x, y), ramp(IRON, 0.95 - 0.55 * (x / W) - 0.03 * (y - RIM_Y), x, y))
    # ring handles
    for hx, s in ((5, -1), (70, 1)):
        for y in range(28, 44):
            for x in range(W):
                d = math.hypot(x + 0.5 - hx, y + 0.5 - 36)
                if 3.4 <= d <= 5.6:
                    im.putpixel((x, y), ramp(IRON, 0.8 if s < 0 else 0.5, x, y))
    outline(im)
    # the plank
    for y in range(37, 51):
        for x in range(21, 56):
            edge = x in (21, 55) or y in (37, 50)
            grain = 1 if (y * 3 + x // 7) % 5 else 0
            im.putpixel((x, y), INK if edge else WOOD[2 + grain - (1 if y > 47 else 0)] + (255,))
    x0 = 26
    for ch in "SOUP":
        for r, row in enumerate(FONT[ch]):
            for c, bit in enumerate(row):
                if bit == "1":
                    im.putpixel((x0 + c, 41 + r), (44, 20, 14, 255))
        x0 += 6 + (1 if ch == "O" else 0)
    for nx in (23, 53):
        im.putpixel((nx, 39), (220, 210, 190, 255))
    return im


def fire(f, frames=4):
    im = new()
    for lx, ly, tilt in ((14, 73, 0.10), (34, 74, -0.12)):
        for i in range(30):
            for t in range(4):
                y = int(ly + t + (i - 15) * tilt)
                if 0 <= y < H:
                    im.putpixel((lx + i - 4, y), WOOD[(2 if t == 0 else 1 if t < 3 else 0)] + (255,))
    rnd = random.Random(5)
    for k in range(9):
        bx = 19 + k * 4.6
        tall = 9 + 5 * math.sin(k * 1.9 + f * math.tau / frames) + rnd.uniform(-1, 2)
        for y in range(H):
            up = 74 - y
            if up < 0 or up > tall:
                continue
            half = 2.9 * (1 - up / max(1.0, tall)) ** 0.7
            wob = math.sin(up * 0.6 + f * math.tau / frames + k) * 0.9
            for x in range(W):
                d = abs(x + 0.5 - bx - wob)
                if d <= half:
                    heat = (1 - up / tall) * 0.7 + (1 - d / max(0.4, half)) * 0.45
                    im.putpixel((x, y), ramp(FIRE, heat, x, y))
    return im


def spoon():
    im = new(14, 46)
    for y in range(2, 46):
        for x in range(5, 9):
            im.putpixel((x, y), WOOD[3 if x == 5 else 2 if x < 8 else 1] + (255,))
    for y in range(0, 5):
        for x in range(4, 10):
            im.putpixel((x, y), WOOD[3 if x < 6 else 2] + (255,))
    return outline(im)


def heart(im, cx, cy, r, pal):
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            u = (x + 0.5 - cx) / r
            v = -(y + 0.5 - cy) / r
            if (u * u + v * v - 0.62) ** 3 - u * u * v ** 3 <= 0:
                im.putpixel((x, y), ramp(pal, 0.75 - 0.35 * u + 0.35 * v, x, y))


HEART = [(96, 14, 24), (158, 26, 36), (212, 48, 52), (244, 112, 100)]
RANK = {
    "common": [(84, 48, 26), (140, 84, 48), (192, 128, 80), (226, 172, 124)],
    "uncommon": [(74, 82, 96), (128, 138, 152), (190, 200, 212), (232, 238, 244)],
    "rare": [(128, 84, 24), (188, 136, 44), (232, 195, 106), (255, 236, 168)],
    "utility": [(22, 78, 84), (36, 124, 128), (70, 180, 176), (160, 232, 220)],
}
QUESTION = ["01110", "10001", "00001", "00110", "00100", "00000", "00100"]


def token_heart():
    im = new(24, 24)
    heart(im, 12, 12, 10.0, HEART)
    return outline(im)


def token_boot():
    """A winged boot: one more Move."""
    im = new(24, 24)
    leather = [(70, 40, 24), (122, 78, 43), (168, 114, 64), (206, 156, 98)]
    rows = {4: (8, 14), 5: (8, 14), 6: (8, 14), 7: (8, 14), 8: (8, 14), 9: (8, 14), 10: (8, 14), 11: (8, 15),
            12: (8, 16), 13: (8, 18), 14: (8, 20), 15: (8, 20), 16: (8, 20)}
    for y, (a, b) in rows.items():
        for x in range(a, b):
            im.putpixel((x, y), ramp(leather, 0.85 - (x - a) / 14.0, x, y))
    for x in range(8, 20):
        im.putpixel((x, 17), leather[0] + (255,))
        im.putpixel((x, 18), leather[0] + (255,))
    for x in range(8, 14):
        im.putpixel((x, 4), (255, 216, 74, 255))
        im.putpixel((x, 5), (226, 172, 44, 255))
    outline(im)
    for k, (y, n) in enumerate(((7, 7), (9, 6), (11, 5), (13, 3))):
        for i in range(n):
            im.putpixel((max(0, 9 - i), y - i // 3), (240, 230, 216, 255))
            im.putpixel((max(0, 9 - i), y + 1 - i // 3), (196, 186, 176, 255))
    return im


def token_item(name):
    im = new(24, 24)
    pal = RANK[name]
    for y in range(2, 22):
        for x in range(4, 20):
            edge = x in (4, 5, 18, 19) or y in (2, 3, 20, 21)
            im.putpixel((x, y), ramp(pal, 0.9 - (x + y) / 60.0, x, y) if edge else (34, 27, 23, 255))
    if name == "utility":
        for i in range(8):  # crossed tools
            for d in (0, 1):
                im.putpixel((8 + i, 8 + i + d if 8 + i + d < 18 else 17), pal[3] + (255,))
                im.putpixel((15 - i, 8 + i + d if 8 + i + d < 18 else 17), pal[2] + (255,))
    else:
        for r, row in enumerate(QUESTION):
            for c, bit in enumerate(row):
                if bit == "1":
                    im.putpixel((9 + c + (1 if c > 4 else 0), 8 + r), pal[3] + (255,))
    return outline(im)


def monster_head(name):
    """A horned head in the colour of its rank: the back of a monster tile."""
    im = new(24, 24)
    skin = {"minion": RANK["common"], "elite": RANK["uncommon"], "boss": RANK["rare"]}[name]
    for y in range(24):
        for x in range(24):
            if inside(x, y, 12, 13, 8, 7.5) <= 1:
                im.putpixel((x, y), ramp(skin, 0.8 - x / 30.0 - (y - 8) / 34.0, x, y))
    for s in (-1, 1):
        for i in range(6):
            for t in range(3 - i // 2):
                x = int(12 + s * (6 + i * 0.6)) - t * s
                y = 8 - i
                if 0 <= x < 24 and 0 <= y < 24:
                    im.putpixel((x, y), (228, 214, 188, 255))
    for ex in (8, 14):
        for dx in range(2):
            for dy in range(2):
                im.putpixel((ex + dx, 12 + dy), INK)
    for x in range(9, 15):
        im.putpixel((x, 17), INK)
    return outline(im)


def token_weaken(name):
    """That head with a fat arrow pointing down: this one is getting weaker."""
    im = monster_head(name)
    arrow = new(24, 24)
    for y in range(10, 17):
        for x in range(16, 20):
            arrow.putpixel((x, y), (150, 226, 92, 255) if x < 18 else (104, 178, 60, 255))
    for i in range(5):
        for x in range(13 + i, 23 - i):
            arrow.putpixel((x, 17 + i), (150, 226, 92, 255) if x < 18 else (104, 178, 60, 255))
    im.alpha_composite(outline(arrow))
    return im


def drop():
    im = new(8, 8)
    for y in range(8):
        for x in range(8):
            if inside(x, y, 4, 4.5, 3, 3) <= 1:
                im.putpixel((x, y), ramp(SOUP, 0.95 - (x + y) / 14.0, x, y))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    save = lambda im, n: im.save(os.path.join(OUT, n + ".png"))
    save(pot_back(), "pot_back")
    save(pot_front(), "pot_front")
    for f in range(4):
        save(soup(f), "pot_soup_f%d" % f)
        save(fire(f), "pot_fire_f%d" % f)
    save(spoon(), "pot_spoon")
    save(drop(), "soup_drop")
    save(token_heart(), "token_hp")
    save(token_boot(), "token_move")
    for n in RANK:
        save(token_item(n), "token_item_%s" % n)
    for n in ("minion", "elite", "boss"):
        save(monster_head(n), "back_%s" % n)
    for n in ("elite", "boss"):
        save(token_weaken(n), "token_weaken_%s" % n)


if __name__ == "__main__":
    main()
