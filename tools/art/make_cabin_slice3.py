"""Cabin slice 3: lift the Workshop's hanging lamp out of the room picture so it can sway.

Writes two small pictures, both in screen pixels and already facing the way the Workshop
is shown in the cabin (the room picture is mirrored there):

  assets/dungeon/home/props/workshop_lamp.png       the lamp alone, clear around it
  assets/dungeon/home/props/workshop_lamp_wall.png  plain wall, only where the painted
                                                     lamp is, to cover it

Run from the repo root:  py tools/art/make_cabin_slice3.py
The room picture itself is not changed.
"""
from collections import Counter

from PIL import Image

ROOM = "assets/dungeon/home/rooms/room_workshop.png"
OUT_LAMP = "assets/dungeon/home/props/workshop_lamp.png"
OUT_WALL = "assets/dungeon/home/props/workshop_lamp_wall.png"
# The lamp's box on the mirrored room, in screen pixels. scripts/cabin/room_workshop.gd
# places both pictures at BOX[0], BOX[1].
BOX = (1216, 52, 1308, 192)
# Plain wall on either side of the lamp, used to learn the wall's colours row by row.
REF_COLS = list(range(1130, 1200)) + list(range(1320, 1400))
OUTLINE = (16, 14, 12, 255)


def main() -> None:
    room = Image.open(ROOM).convert("RGBA").transpose(Image.FLIP_LEFT_RIGHT)
    x0, y0, x1, y1 = BOX
    wall = set()
    for y in range(y0, y1):
        for x in REF_COLS:
            wall.add(room.getpixel((x, y)))
    # The dark outline colour is also the ceiling line above the box, never the wall here.
    wall.discard(OUTLINE)
    lamp = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
    cover = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
    count = 0
    for y in range(y0, y1):
        row = Counter(room.getpixel((x, y)) for x in REF_COLS)
        base = row.most_common(1)[0][0]
        for x in range(x0, x1):
            p = room.getpixel((x, y))
            if p in wall:
                continue
            lamp.putpixel((x - x0, y - y0), p)
            cover.putpixel((x - x0, y - y0), base)
            count += 1
    lamp.save(OUT_LAMP)
    cover.save(OUT_WALL)
    print("lamp pixels:", count, "box:", BOX)


if __name__ == "__main__":
    main()
