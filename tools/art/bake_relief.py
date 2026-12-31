#!/usr/bin/env python3
"""Bake stone-relief monster icons from existing wheel sprite alpha.

Derived from real sprites (no hand-drawn pixels). Output: 48x48 RGBA icons,
binary alpha, meant to be drawn at 1x on the 297 native seal plate? NO --
the seal plate is 297 native shown at 2x, so icons are baked at SCREEN scale
(1 icon px = 1 screen px) and drawn on a 594 layer, OR baked at half and
drawn at 2x. This script bakes at screen scale (48px box).

Relief rule (light from top-left):
  mask      = sprite alpha >= 128, cropped to content, fitted into 44px (nearest)
  edge      = mask pixels with a 4-neighbour outside the mask
  shadow    = edge pixels whose top or left neighbour is outside  -> dark cut
  highlight = edge pixels whose bottom or right neighbour is outside -> lit lip
  interior edge pixels (neither) -> mid cut
  inside    = transparent (seal stone shows through)  [outline-only carve]
"""
import sys, os
import numpy as np
from PIL import Image

BOX = 48
FIT = 44
SHADOW = (0x14, 0x11, 0x0E, 255)
MID = (0x3A, 0x31, 0x28, 255)
LIGHT = (0xF0, 0xE4, 0xC6, 255)
RIM_LIGHT = (0xC8, 0xB8, 0x98, 255)
RIM_DARK = (0x2A, 0x24, 0x1E, 255)


def _load(path):
    a = np.array(Image.open(path).convert('RGBA'))
    m = a[..., 3] >= 128
    # Sprites painted on an opaque card (Mimic): treat near-black card pixels as background.
    if m.mean() > 0.9:
        dark = a[..., :3].astype(int).sum(2) < 60
        m = m & ~dark
    return a, m


def fit_mask(path, want_rgb=False):
    a, m = _load(path)
    ys, xs = np.where(m)
    m = m[ys.min():ys.max()+1, xs.min():xs.max()+1]
    rgb = a[ys.min():ys.max()+1, xs.min():xs.max()+1, :3].astype(int)
    h, w = m.shape
    s = FIT / max(h, w)
    nw, nh = max(1, round(w * s)), max(1, round(h * s))
    # area coverage: keep a cell if >= 40% of its source pixels are opaque,
    # so thin parts (ears, horns, swarm) survive the shrink.
    cov = Image.fromarray((m * 255).astype(np.uint8)).resize((nw, nh), Image.BOX)
    m2 = np.array(cov) >= 102
    # colour per cell (box average) for interior carved detail lines
    rc = np.stack([np.array(Image.fromarray(rgb[..., k].astype(np.uint8)).resize((nw, nh), Image.BOX)) for k in range(3)], -1).astype(int)
    out = np.zeros((BOX, BOX), bool)
    outc = np.zeros((BOX, BOX, 3), int)
    y0 = (BOX - nh)//2; x0 = (BOX - nw)//2
    out[y0:y0+nh, x0:x0+nw] = m2
    outc[y0:y0+nh, x0:x0+nw] = rc
    return (out, outc) if want_rgb else out


def interior_lines(m, rgb, thr=110):
    """Inner detail: pixels inside the mask whose colour jumps against the
    neighbour below or right (carved groove), kept 1px away from the outer edge."""
    h, w = m.shape
    P = np.pad(m, 1, constant_values=False)
    inner = m.copy()
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            inner &= P[1+dy:h+1+dy, 1+dx:w+1+dx]
    R = np.pad(rgb, ((1, 1), (1, 1), (0, 0)), mode='edge')
    dn = R[2:h+2, 1:w+1]; rt = R[1:h+1, 2:w+2]
    jump = (np.abs(rgb - dn).sum(2) > thr) | (np.abs(rgb - rt).sum(2) > thr)
    return inner & jump


def relief(m, rgb=None, detail=False):
    h, w = m.shape
    P = np.pad(m, 1, constant_values=False)
    up = P[0:h, 1:w+1]; dn = P[2:h+2, 1:w+1]
    lf = P[1:h+1, 0:w]; rt = P[1:h+1, 2:w+2]
    edge = m & ~(up & dn & lf & rt)
    shadow = edge & ~(up & lf)
    high = edge & ~shadow & ~(dn & rt)
    mid = edge & ~shadow & ~high
    out = np.zeros((h, w, 4), np.uint8)
    out[mid] = MID
    out[high] = LIGHT
    out[shadow] = SHADOW
    if '--thick' in FLAGS:
        # 2 native px carve: second row inside the top-left cut stays dark,
        # second row inside the bottom-right lip stays light (matches the 2x seal pixels)
        ins_dn = np.zeros_like(m); ins_dn[1:, :] = shadow[:-1, :]
        ins_rt = np.zeros_like(m); ins_rt[:, 1:] = shadow[:, :-1]
        inner_sh = m & ~edge & (ins_dn | ins_rt)
        out[inner_sh] = SHADOW
        hl_up = np.zeros_like(m); hl_up[:-1, :] = high[1:, :]
        hl_lf = np.zeros_like(m); hl_lf[:, :-1] = high[:, 1:]
        inner_hl = m & ~edge & ~inner_sh & (hl_up | hl_lf)
        out[inner_hl] = LIGHT
    if '--rim' in FLAGS:
        # 1px stone rim just outside the cut, lit on the top-left lip, shaded on the bottom-right
        outside = ~m
        rim_lit = outside & (np.pad(m,(0,0)) ) 
        below = np.zeros_like(m); below[:-1,:] = m[1:,:]
        right = np.zeros_like(m); right[:,:-1] = m[:,1:]
        above = np.zeros_like(m); above[1:,:] = m[:-1,:]
        left = np.zeros_like(m); left[:,1:] = m[:,:-1]
        out[outside & (below | right)] = RIM_LIGHT
        out[outside & ~(below | right) & (above | left)] = RIM_DARK
    if detail and rgb is not None:
        lines = interior_lines(m, rgb) & ~edge
        out[lines] = SHADOW
        # lit lip just below/right of each interior groove
        lp = np.zeros_like(lines)
        lp[1:, :] |= lines[:-1, :]
        lp[:, 1:] |= lines[:, :-1]
        out[lp & m & ~edge & ~lines] = LIGHT
    return out


## Card ids that reuse another monster's wheel sprite (catalog notes).
SPRITE_ALIASES = {
	"three_seeker": "triclops",  # Uses the Triclops sprite.
}


def sprite_path(repo, mid):
    stem = SPRITE_ALIASES.get(mid, mid)
    for cand in [f'assets/dungeon/anim/wheel/{stem}_wheel_base.png',
                 f'assets/dungeon/anim/wheel/{stem}_wheel_idle_f0.png',
                 f'assets/dungeon/anim/wheel/{stem}_wheel_breathe_f0.png',
                 f'assets/dungeon/extra/{stem}.png']:
        p = os.path.join(repo, cand)
        if os.path.exists(p):
            return p
    raise FileNotFoundError(mid)


FLAGS = set()

if __name__ == '__main__':
    FLAGS.update(x for x in sys.argv if x.startswith('--'))
    repo, outdir = sys.argv[1], sys.argv[2]
    os.makedirs(outdir, exist_ok=True)
    for mid in [x for x in sys.argv[3:] if not x.startswith('--')]:
        src = sprite_path(repo, mid)
        detail = '--detail' in sys.argv
        m, rgb = fit_mask(src, want_rgb=True)
        Image.fromarray(relief(m, rgb, detail)).save(os.path.join(outdir, f'relief_{mid}.png'))
        print(mid, '<-', os.path.relpath(src, repo))
