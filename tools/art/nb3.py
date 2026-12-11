#!/usr/bin/env python3
"""Nano Banana 3 (Gemini image) one-shot generator for Spinheritance art.

Stdlib + PIL only. Reads the key from GEMINI_API_KEY and never prints it.

  python tools/art/nb3.py --prompt "..." --ref a.png --ref b.png --out out.png
  python tools/art/nb3.py --prompt-file p.txt --out out.png --n 2

Transparent PNG refs are flattened onto #808080 and sent as JPG, because
transparent refs sometimes fail to attach (Jam's NB3 test, Dec 2026).
A usage line (calls, latency, tokens, real cost from usageMetadata) is appended to
tools/art/nb3_usage.log so batches can be costed afterwards.
"""
from __future__ import annotations

import argparse
import base64
import io
import json
import os
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

from PIL import Image

MODEL = os.environ.get("NB3_MODEL", "gemini-nano-banana-3")
URL = "https://generativelanguage.googleapis.com/v1beta/models/{m}:generateContent"
LOG = Path(__file__).with_name("nb3_usage.log")
# Standard list prices per 1M tokens (AI Studio pricing page, Dec 2026). Batch is half.
USD_IN, USD_THINK, USD_IMG = 1.50, 7.50, 30.00


def cost_usd(u: dict) -> float:
    """Real per-call cost from usageMetadata. Thinking is billed and is often
    the biggest extra (1-4k tokens per call in the B.R.I.C.K. pilot)."""
    return (u.get("promptTokenCount", 0) * USD_IN
            + u.get("thoughtsTokenCount", 0) * USD_THINK
            + u.get("candidatesTokenCount", 0) * USD_IMG) / 1e6

TRANSPARENT_HINT = (
    " Output a single isolated subject on a fully transparent background "
    "(clean cutout, no floor, no shadow, no frame, no text)."
)


def ref_part(path: str, max_side: int = 768) -> dict:
    im = Image.open(path)
    if im.mode in ("RGBA", "LA", "P"):
        im = im.convert("RGBA")
        # small pixel sprites: nearest upscale so the model sees real pixels
        if max(im.size) < 256:
            k = max(1, 512 // max(im.size))
            im = im.resize((im.width * k, im.height * k), Image.NEAREST)
        bg = Image.new("RGBA", im.size, (128, 128, 128, 255))
        bg.alpha_composite(im)
        im = bg.convert("RGB")
    else:
        im = im.convert("RGB")
    if max(im.size) > max_side:
        s = max_side / max(im.size)
        im = im.resize((int(im.width * s), int(im.height * s)), Image.NEAREST)
    buf = io.BytesIO()
    im.save(buf, "JPEG", quality=92)
    return {"inline_data": {"mime_type": "image/jpeg", "data": base64.b64encode(buf.getvalue()).decode()}}


def generate(prompt: str, refs: list[str], transparent: bool = True, timeout: int = 240) -> tuple[list[bytes], dict]:
    key = os.environ.get("GEMINI_API_KEY")
    if not key:
        sys.exit("GEMINI_API_KEY is not set")
    text = prompt + (TRANSPARENT_HINT if transparent else "")
    parts = [ref_part(r) for r in refs] + [{"text": text}]
    body = {
        "contents": [{"role": "user", "parts": parts}],
        "generationConfig": {"responseModalities": ["IMAGE", "TEXT"]},
    }
    req = urllib.request.Request(
        URL.format(m=MODEL),
        data=json.dumps(body).encode(),
        headers={"Content-Type": "application/json", "x-goog-api-key": key},
    )
    t0 = time.time()
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            data = json.load(r)
    except urllib.error.HTTPError as e:
        msg = e.read().decode(errors="replace")[:600]
        sys.exit(f"NB3 HTTP {e.code}: {msg}")
    dt = time.time() - t0
    imgs: list[bytes] = []
    notes: list[str] = []
    for c in data.get("candidates", []):
        for p in (c.get("content") or {}).get("parts", []):
            blob = p.get("inline_data") or p.get("inlineData")
            if blob:
                imgs.append(base64.b64decode(blob["data"]))
            elif "text" in p:
                notes.append(p["text"])
    usage = data.get("usageMetadata", {})
    meta = {"latency_s": round(dt, 1), "images": len(imgs), "usage": usage,
            "usd": round(cost_usd(usage), 4), "text": " ".join(notes)[:300]}
    with LOG.open("a") as f:
        f.write(json.dumps({"t": time.strftime("%Y-%m-%d %H:%M:%S"), "model": MODEL, "refs": len(refs), **meta}) + "\n")
    return imgs, meta


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--prompt")
    ap.add_argument("--prompt-file")
    ap.add_argument("--ref", action="append", default=[])
    ap.add_argument("--out", required=True)
    ap.add_argument("--n", type=int, default=1, help="separate calls")
    ap.add_argument("--opaque", action="store_true", help="do not ask for transparent bg")
    a = ap.parse_args()
    prompt = a.prompt or Path(a.prompt_file).read_text()
    out = Path(a.out)
    total = 0
    for i in range(a.n):
        imgs, meta = generate(prompt, a.ref, transparent=not a.opaque)
        total += 1
        for j, b in enumerate(imgs):
            p = out if (a.n == 1 and j == 0) else out.with_name(f"{out.stem}_{i}{'_'+str(j) if j else ''}{out.suffix}")
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_bytes(b)
            im = Image.open(p)
            print(f"saved {p} {im.size} {im.mode}")
        u = meta["usage"]
        print(f"call {total}: {meta['latency_s']}s, {meta['images']} img, tokens in/think/out "
              f"{u.get('promptTokenCount')}/{u.get('thoughtsTokenCount')}/{u.get('candidatesTokenCount')}, ${meta['usd']:.4f}")
        if meta["text"]:
            print("  model text:", meta["text"])


if __name__ == "__main__":
    main()
