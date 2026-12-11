#!/usr/bin/env python3
"""Crypt Classic post-step: turn an AI pixel-art render into a game-ready sprite.

Stdlib + PIL + numpy. Steps (each optional via flags):
  1. detect the render's pixel grid (pitch + phase) and sample one color per cell
  2. hard alpha (0 or 255 only)
  3. palette snap to N colors (k-means), optional desaturate / darken for crypt grit
  4. crisp 1px #100e0c outline around the silhouette
  5. fit onto an exact canvas (bottom-anchored, 1px side/top margin), integer scale
  6. write a Godot .import (Nearest look: lossless, no mipmaps, fresh uid)

  python tools/art/crypt_classic.py snap gen.png out.png --canvas 48 --colors 24
  python tools/art/crypt_classic.py import assets/dungeon/extra/brick.png
"""
from __future__ import annotations

import argparse
import hashlib
import random
from pathlib import Path

import numpy as np
from PIL import Image

OUTLINE = (0x10, 0x0E, 0x0C)
ROOT = Path(__file__).resolve().parents[2]


# ---------- grid ----------
def detect_pitch(a: np.ndarray, lo: float = 6, hi: float = 48) -> tuple[float, float, float]:
    """Return (pitch, phase_x, phase_y) of the render's pixel grid via edge periodicity."""
    rgb = a[..., :3].astype(float)
    out = []
    for ax in (1, 0):  # x edges, y edges
        d = np.abs(np.diff(rgb, axis=ax)).sum(-1).sum(axis=1 - ax)
        d = d - d.mean()
        n = np.arange(len(d))
        best = (0.0, lo, 0.0)
        for p in np.arange(lo, hi, 0.05):
            z = (d * np.exp(2j * np.pi * n / p)).sum()
            if abs(z) > best[0]:
                best = (abs(z), p, np.angle(z))
        out.append(best)
    pitch = (out[0][1] + out[1][1]) / 2
    # edges sit between cells; phase -> offset of first cell boundary
    ph = [((-o[2]) / (2 * np.pi) * pitch + 0.5) % pitch for o in out]
    return pitch, ph[0], ph[1]


def sample_grid(a: np.ndarray, pitch: float, ox: float, oy: float) -> np.ndarray:
    h, w = a.shape[:2]
    xs = np.arange(ox, w, pitch)
    ys = np.arange(oy, h, pitch)
    if xs[0] > pitch * 0.5:
        xs = np.concatenate([[xs[0] - pitch], xs])
    if ys[0] > pitch * 0.5:
        ys = np.concatenate([[ys[0] - pitch], ys])
    cells = np.zeros((len(ys), len(xs), 4), np.uint8)
    q = pitch * 0.25
    for j, y in enumerate(ys):
        for i, x in enumerate(xs):
            y0, y1 = int(max(0, y + q)), int(min(h, y + pitch - q))
            x0, x1 = int(max(0, x + q)), int(min(w, x + pitch - q))
            if y1 <= y0 or x1 <= x0:
                continue
            blk = a[y0:y1, x0:x1].reshape(-1, 4)
            cells[j, i] = np.median(blk, axis=0)
    return cells


# ---------- color ----------
def hard_alpha(c: np.ndarray, thr: int = 128) -> np.ndarray:
    c = c.copy()
    on = c[..., 3] >= thr
    c[..., 3] = np.where(on, 255, 0)
    c[~on, :3] = 0
    return c


def kmeans_palette(px: np.ndarray, k: int, iters: int = 25, seed: int = 1, merge: float = 10.0) -> np.ndarray:
    """k-means++ palette, then merge centroids closer than `merge` (RGB distance)
    so we never ship near-duplicate shades like #caa481 / #caa480."""
    rng = np.random.default_rng(seed)
    px = px.astype(float)
    uniq = np.unique(px, axis=0)
    k = min(k, len(uniq))
    cent = [uniq[rng.integers(len(uniq))]]
    for _ in range(k - 1):
        d = ((uniq[:, None] - np.array(cent)[None]) ** 2).sum(-1).min(1)
        cent.append(uniq[rng.choice(len(uniq), p=d / d.sum())] if d.sum() else uniq[0])
    cent = np.array(cent)
    for _ in range(iters):
        lab = ((px[:, None] - cent[None]) ** 2).sum(-1).argmin(1)
        for i in range(len(cent)):
            m = px[lab == i]
            if len(m):
                cent[i] = m.mean(0)
    keep: list[np.ndarray] = []
    for c in cent:
        if all(np.sqrt(((c - q) ** 2).sum()) >= merge for q in keep):
            keep.append(c)
    return np.clip(np.array(keep).round(), 0, 255).astype(np.uint8)


def grit(rgb: np.ndarray, desat: float, darken: float) -> np.ndarray:
    f = rgb.astype(float)
    g = f.mean(-1, keepdims=True)
    f = f + (g - f) * desat
    f = f * (1 - darken)
    return np.clip(f.round(), 0, 255).astype(np.uint8)


def palette_snap(c: np.ndarray, colors: int, desat: float = 0.0, darken: float = 0.0,
                 palette: np.ndarray | None = None) -> np.ndarray:
    c = c.copy()
    on = c[..., 3] == 255
    px = grit(c[on, :3], desat, darken)
    pal = palette if palette is not None else kmeans_palette(px, colors)
    lab = ((px[:, None].astype(int) - pal[None].astype(int)) ** 2).sum(-1).argmin(1)
    c[on, :3] = pal[lab]
    return c


def near_black_to_outline(c: np.ndarray, lum: int = 40) -> np.ndarray:
    c = c.copy()
    on = c[..., 3] == 255
    dark = on & (c[..., :3].astype(int).sum(-1) < lum * 3)
    c[dark, :3] = OUTLINE
    return c


def add_outline(c: np.ndarray) -> np.ndarray:
    """1px #100e0c ring on transparent cells 4-adjacent to unoutlined silhouette."""
    on = c[..., 3] == 255
    # only ring cells next to a non-outline pixel, so an existing AI outline
    # is not doubled into a 2px border
    body = on & ~(c[..., :3] == OUTLINE).all(-1)
    p = np.pad(body, 1)
    ring = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~on
    c = c.copy()
    c[ring] = (*OUTLINE, 255)
    return c


def drop_specks(c: np.ndarray, min_n: int = 6) -> np.ndarray:
    """Remove tiny disconnected opaque islands (AI cutout crumbs)."""
    on = c[..., 3] == 255
    lab = np.zeros(on.shape, int)
    n = 0
    sizes = {}
    for y, x in zip(*np.nonzero(on)):
        if lab[y, x]:
            continue
        n += 1
        st = [(y, x)]
        lab[y, x] = n
        cnt = 0
        while st:
            yy, xx = st.pop()
            cnt += 1
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                a, b = yy + dy, xx + dx
                if 0 <= a < on.shape[0] and 0 <= b < on.shape[1] and on[a, b] and not lab[a, b]:
                    lab[a, b] = n
                    st.append((a, b))
        sizes[n] = cnt
    c = c.copy()
    for i, s in sizes.items():
        if s < min_n:
            c[lab == i] = 0
    return c


def rim_light(c: np.ndarray, hi: float = 0.16, lo: float = 0.14) -> np.ndarray:
    """Crypt Classic upper-left light: lighten body pixels whose up/left neighbor is
    outline or empty, darken ones whose down/right neighbor is. Adds the 2-tone
    edge ramp the hand-made roster has and flat AI renders lack."""
    on = c[..., 3] == 255
    ol = (c[..., :3] == OUTLINE).all(-1)
    body = on & ~ol
    edge = ~body
    p = np.pad(edge, 1, constant_values=True)
    up, down = p[:-2, 1:-1], p[2:, 1:-1]
    left, right = p[1:-1, :-2], p[1:-1, 2:]
    lit = body & (up | left) & ~(down | right)
    shade = body & (down | right) & ~(up | left)
    out = c.copy()
    f = out[..., :3].astype(float)
    f[lit] = f[lit] + (255 - f[lit]) * hi
    f[shade] = f[shade] * (1 - lo)
    out[..., :3] = np.clip(f.round(), 0, 255).astype(np.uint8)
    return out


def crop_alpha(c: np.ndarray) -> np.ndarray:
    ys, xs = np.nonzero(c[..., 3])
    return c[ys.min(): ys.max() + 1, xs.min(): xs.max() + 1]


def fit_canvas(c: np.ndarray, size: int, margin: int = 1) -> np.ndarray:
    """Bottom-anchored, horizontally centered. Shrinks by nearest only if it must."""
    c = crop_alpha(c)
    h, w = c.shape[:2]
    room = size - margin
    if h > room or w > size - 2 * margin:
        s = min(room / h, (size - 2 * margin) / w)
        im = Image.fromarray(c).resize((max(1, int(w * s)), max(1, int(h * s))), Image.NEAREST)
        c = np.array(im)
        h, w = c.shape[:2]
    out = np.zeros((size, size, 4), np.uint8)
    x0 = (size - w) // 2
    out[size - h:, x0:x0 + w] = c
    return out


# ---------- godot ----------
_UID_CHARS = "abcdefghijklmnopqrstuvwxy012345678"  # Godot ResourceUID base-34


def new_uid() -> str:
    n = random.SystemRandom().getrandbits(63)
    s = ""
    while n:
        s = _UID_CHARS[n % 34] + s
        n //= 34
    return "uid://" + s


IMPORT_TMPL = """[remap]

importer="texture"
type="CompressedTexture2D"
uid="{uid}"
path="res://.godot/imported/{name}-{md5}.ctex"
metadata={{
"vram_texture": false
}}

[deps]

source_file="{res}"
dest_files=["res://.godot/imported/{name}-{md5}.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/uastc_level=0
compress/rdo_quality_loss=0.0
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
"""


def write_import(png: Path) -> Path:
    png = png.resolve()
    res = "res://" + png.relative_to(ROOT).as_posix()
    imp = png.with_name(png.name + ".import")
    if imp.exists():
        return imp  # keep existing uid stable
    md5 = hashlib.md5(res.encode()).hexdigest()
    imp.write_text(IMPORT_TMPL.format(uid=new_uid(), name=png.name, md5=md5, res=res))
    return imp


def upscale(src: Path, dst: Path, k: int) -> None:
    im = Image.open(src).convert("RGBA")
    im.resize((im.width * k, im.height * k), Image.NEAREST).save(dst, optimize=True)


def snap(src: Path, dst: Path, canvas: int, colors: int, desat: float, darken: float,
         pitch: float | None = None, rim: bool = True) -> dict:
    a = np.array(Image.open(src).convert("RGBA"))
    p, ox, oy = detect_pitch(a)
    if pitch:
        p = pitch
    cells = sample_grid(a, p, ox, oy)
    cells = hard_alpha(cells)
    cells = drop_specks(cells)
    cells = near_black_to_outline(cells)
    cells = palette_snap(cells, colors, desat, darken)
    cells = near_black_to_outline(cells)
    cells = fit_canvas(cells, canvas, margin=1)
    cells = add_outline(cells)
    if rim:
        cells = rim_light(cells)
    Image.fromarray(cells).save(dst, optimize=True)
    return {"pitch": round(float(p), 2), "grid": cells.shape[:2],
            "colors": int(len(np.unique(cells[cells[..., 3] == 255][:, :3], axis=0)))}


def main() -> None:
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("snap")
    s.add_argument("src")
    s.add_argument("dst")
    s.add_argument("--canvas", type=int, default=48)
    s.add_argument("--colors", type=int, default=24)
    s.add_argument("--desat", type=float, default=0.15)
    s.add_argument("--darken", type=float, default=0.05)
    s.add_argument("--pitch", type=float)
    s.add_argument("--no-rim", action="store_true")
    u = sub.add_parser("upscale")
    u.add_argument("src")
    u.add_argument("dst")
    u.add_argument("--k", type=int, default=4)
    i = sub.add_parser("import")
    i.add_argument("png", nargs="+")
    a = ap.parse_args()
    if a.cmd == "snap":
        print(snap(Path(a.src), Path(a.dst), a.canvas, a.colors, a.desat, a.darken, a.pitch, not a.no_rim))
    elif a.cmd == "upscale":
        upscale(Path(a.src), Path(a.dst), a.k)
    else:
        for p in a.png:
            print(write_import(Path(p)))


if __name__ == "__main__":
    main()
