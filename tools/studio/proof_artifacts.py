#!/usr/bin/env python3
"""Proof-of-work artifact generators for Spinheritance Studio.

Commands:
  python3 tools/studio/proof_artifacts.py anim-chart --preset rock|sprout_run|nib_idle [--out path]
  python3 tools/studio/proof_artifacts.py pixel-diff --before a.png --after b.png --out diff.png
  python3 tools/studio/proof_artifacts.py self-check

Uses Pillow; matplotlib optional (falls back to pure Pillow charts).
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REPORTS = Path(__file__).resolve().parent / "reports"

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError as exc:  # pragma: no cover
    print("PROOF_ARTIFACTS_FAIL need Pillow:", exc)
    sys.exit(1)

try:
    import matplotlib

    matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    HAS_MPL = True
except Exception:
    HAS_MPL = False

# Rocking chair wear deltas from scripts/home_cabin.gd ROCK_WEAR_DELTA
PRESETS = {
    "rock": {
        "label": "Hero rock wear anchor deltas",
        "frames": [
            ROOT / "assets/dungeon/home/hero_rock_f0.png",
            ROOT / "assets/dungeon/home/hero_rock_f1.png",
            ROOT / "assets/dungeon/home/hero_rock_f2.png",
            ROOT / "assets/dungeon/home/hero_rock_f3.png",
        ],
        "deltas": [(-7, 0), (0, 0), (9, 3), (0, 0)],
        "anchor": (58, 12),
    },
    "sprout_run": {
        "label": "Sprout side run",
        "frames": [
            ROOT / "assets/dungeon/title/sprout_run_f0.png",
            ROOT / "assets/dungeon/title/sprout_run_f1.png",
            ROOT / "assets/dungeon/title/sprout_run_f2.png",
            ROOT / "assets/dungeon/title/sprout_run_f3.png",
        ],
        "deltas": [(0, 0), (1, -1), (0, 0), (-1, 1)],
        "anchor": (32, 48),
    },
    "nib_idle": {
        "label": "Nib idle / talk frames",
        "frames": [
            ROOT / "assets/dungeon/home/nib/nib_idle_f0.png",
            ROOT / "assets/dungeon/home/nib/nib_idle_f1.png",
            ROOT / "assets/dungeon/home/nib/nib_bust_f0.png",
            ROOT / "assets/dungeon/home/nib/nib_bust_f1.png",
            ROOT / "assets/dungeon/home/nib/nib_bust_f2.png",
            ROOT / "assets/dungeon/home/nib/nib_bust_blink.png",
        ],
        "deltas": [(0, 0), (0, 1), (0, 0), (0, -1), (0, 0), (0, 0)],
        "anchor": (24, 40),
    },
}


def _font(size: int = 14):
    try:
        return ImageFont.truetype("DejaVuSans.ttf", size)
    except Exception:
        return ImageFont.load_default()


def anim_chart(preset: str, out: Path) -> dict:
    if preset not in PRESETS:
        raise SystemExit(f"unknown preset {preset}; choose {list(PRESETS)}")
    spec = PRESETS[preset]
    frames = []
    for p in spec["frames"]:
        if not p.exists():
            raise SystemExit(f"missing frame {p}")
        frames.append(Image.open(p).convert("RGBA"))

    thumb_h = 96
    thumbs = []
    for im in frames:
        scale = thumb_h / max(im.height, 1)
        thumbs.append(im.resize((max(1, int(im.width * scale)), thumb_h), Image.NEAREST))

    pad = 16
    strip_w = sum(t.width for t in thumbs) + pad * (len(thumbs) + 1)
    chart_h = 220
    header = 48
    canvas = Image.new("RGB", (max(strip_w, 640), header + thumb_h + pad + chart_h + pad), (26, 22, 18))
    draw = ImageDraw.Draw(canvas)
    font = _font(16)
    draw.text((pad, 12), f"Animation Timing & Anchor-Delta — {spec['label']}", fill=(255, 216, 74), font=font)

    x = pad
    y = header
    for i, t in enumerate(thumbs):
        canvas.paste(t, (x, y), t)
        draw.text((x, y + thumb_h + 2), f"f{i}", fill=(200, 190, 170), font=_font(12))
        x += t.width + pad

    # Trajectory plot region
    plot = Image.new("RGB", (canvas.width - 2 * pad, chart_h - 40), (40, 34, 28))
    pd = ImageDraw.Draw(plot)
    ax, ay = spec["anchor"]
    pts = []
    for i, (dx, dy) in enumerate(spec["deltas"]):
        pts.append((ax + dx, ay + dy))
    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    min_x, max_x = min(xs) - 4, max(xs) + 4
    min_y, max_y = min(ys) - 4, max(ys) + 4
    w, h = plot.size

    def sx(v):
        return int((v - min_x) / max(max_x - min_x, 1) * (w - 20) + 10)

    def sy(v):
        return int((v - min_y) / max(max_y - min_y, 1) * (h - 20) + 10)

    for i in range(len(pts) - 1):
        pd.line([(sx(pts[i][0]), sy(pts[i][1])), (sx(pts[i + 1][0]), sy(pts[i + 1][1]))], fill=(126, 200, 255), width=2)
    for i, (px, py) in enumerate(pts):
        r = 4
        pd.ellipse([sx(px) - r, sy(py) - r, sx(px) + r, sy(py) + r], fill=(255, 216, 74))
        pd.text((sx(px) + 6, sy(py) - 6), f"f{i} Δ{spec['deltas'][i]}", fill=(230, 220, 200))

    canvas.paste(plot, (pad, header + thumb_h + 28))
    out.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(out)

    if HAS_MPL:
        # Optional second chart with matplotlib for the same data
        fig, axp = plt.subplots(figsize=(8, 3))
        axp.plot([p[0] for p in pts], [p[1] for p in pts], "o-", color="#7ec8ff")
        axp.set_title(f"{spec['label']} anchor trajectory")
        axp.set_xlabel("x")
        axp.set_ylabel("y")
        axp.invert_yaxis()
        mpl_out = out.with_name(out.stem + "_mpl.png")
        fig.tight_layout()
        fig.savefig(mpl_out, dpi=120)
        plt.close(fig)

    summary = {
        "ok": True,
        "preset": preset,
        "frames": len(frames),
        "deltas": spec["deltas"],
        "out": str(out.relative_to(ROOT)),
        "matplotlib": HAS_MPL,
    }
    (out.with_suffix(".json")).write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print(f"ANIM_CHART_OK preset={preset} out={out}")
    return summary


def pixel_diff(before: Path, after: Path, out: Path) -> dict:
    a = Image.open(before).convert("RGBA")
    b = Image.open(after).convert("RGBA")
    if a.size != b.size:
        # Pad to shared canvas for comparison
        w, h = max(a.width, b.width), max(a.height, b.height)
        ca = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        cb = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        ca.paste(a, (0, 0))
        cb.paste(b, (0, 0))
        a, b = ca, cb
    w, h = a.size
    heat = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    px_a = a.load()
    px_b = b.load()
    px_h = heat.load()
    changed = 0
    max_delta = 0
    minx, miny, maxx, maxy = w, h, -1, -1
    for y in range(h):
        for x in range(w):
            ca = px_a[x, y]
            cb = px_b[x, y]
            d = max(abs(ca[i] - cb[i]) for i in range(4))
            if d > 0:
                changed += 1
                max_delta = max(max_delta, d)
                minx, miny = min(minx, x), min(miny, y)
                maxx, maxy = max(maxx, x), max(maxy, y)
                # Heat: red intensity by channel delta
                px_h[x, y] = (255, max(0, 255 - d), 40, 255)
            else:
                # Dim after pixel for context
                px_h[x, y] = (cb[0] // 4, cb[1] // 4, cb[2] // 4, 255)
    total = w * h
    pct = (changed / total * 100.0) if total else 0.0
    bbox = None if maxx < 0 else [minx, miny, maxx, maxy]

    # 3-panel
    gap = 12
    label_h = 28
    panel_w, panel_h = w, h
    canvas = Image.new("RGB", (panel_w * 3 + gap * 4, panel_h + label_h + gap * 2), (20, 18, 16))
    draw = ImageDraw.Draw(canvas)
    font = _font(14)
    panels = [("Before", a.convert("RGB")), ("After", b.convert("RGB")), ("Diff heat", heat.convert("RGB"))]
    x = gap
    for title, im in panels:
        draw.text((x, 8), title, fill=(255, 216, 74), font=font)
        canvas.paste(im, (x, label_h))
        x += panel_w + gap
    out.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(out)
    summary = {
        "ok": True,
        "changed_pixels": changed,
        "total_pixels": total,
        "changed_pct": round(pct, 4),
        "max_channel_delta": max_delta,
        "bbox": bbox,
        "before": str(before),
        "after": str(after),
        "out": str(out),
    }
    (out.with_suffix(".json")).write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print(
        f"PIXEL_DIFF_OK changed={changed}/{total} ({pct:.4f}%) max_delta={max_delta} bbox={bbox} out={out}"
    )
    return summary


def self_check() -> int:
    REPORTS.mkdir(parents=True, exist_ok=True)
    anim_chart("rock", REPORTS / "anim_chart_rock.png")
    anim_chart("sprout_run", REPORTS / "anim_chart_sprout_run.png")
    anim_chart("nib_idle", REPORTS / "anim_chart_nib_idle.png")
    # Identical pair → zero diff proof
    before = ROOT / "assets/dungeon/home/hero_rock_f1.png"
    pixel_diff(before, before, REPORTS / "pixel_diff_identity.png")
    # Intentional change: rock f0 vs f2
    pixel_diff(
        ROOT / "assets/dungeon/home/hero_rock_f0.png",
        ROOT / "assets/dungeon/home/hero_rock_f2.png",
        REPORTS / "pixel_diff_rock_f0_vs_f2.png",
    )
    print("PROOF_ARTIFACTS_SELF_CHECK_OK")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_anim = sub.add_parser("anim-chart")
    p_anim.add_argument("--preset", required=True, choices=list(PRESETS))
    p_anim.add_argument("--out", type=Path, default=None)

    p_diff = sub.add_parser("pixel-diff")
    p_diff.add_argument("--before", type=Path, required=True)
    p_diff.add_argument("--after", type=Path, required=True)
    p_diff.add_argument("--out", type=Path, required=True)

    sub.add_parser("self-check")

    args = parser.parse_args()
    if args.cmd == "anim-chart":
        out = args.out or (REPORTS / f"anim_chart_{args.preset}.png")
        anim_chart(args.preset, out)
        return 0
    if args.cmd == "pixel-diff":
        pixel_diff(args.before, args.after, args.out)
        return 0
    if args.cmd == "self-check":
        return self_check()
    return 1


if __name__ == "__main__":
    sys.exit(main())
