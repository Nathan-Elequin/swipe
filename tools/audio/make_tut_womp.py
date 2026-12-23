#!/usr/bin/env python3
"""Makes assets/audio/tut_womp.wav: the two-note "womp womp" sad horn Nib gets in the
tutorial when he says "Uh oh. I made a huge mistake."

Original sound, made from scratch here (no samples): CC0 1.0.
Run from the repo root:  python3 tools/audio/make_tut_womp.py
Needs numpy. Writes a 16-bit mono 44.1 kHz WAV.
"""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "tut_womp.wav"


def note(dur: float, f0: float, f1: float, vib: float) -> np.ndarray:
    """One muted-horn "womp": a bright start that closes down, sliding flat."""
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    u = t / dur
    # Pitch slides down, most of it late in the note, with a slow wobble at the end.
    freq = f0 + (f1 - f0) * u ** 1.6
    freq = freq * (1.0 + vib * np.sin(2 * np.pi * 5.5 * t) * u)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    # Brassy tone: the first 14 harmonics, each one quieter than the last.
    raw = np.zeros(n)
    for k in range(1, 15):
        raw += np.sin(k * phase) / k ** 0.9
    # The "wah" closing: a low-pass that starts open and shuts ("wo-mp").
    cutoff = 300.0 + 1500.0 * np.exp(-u * 4.2)
    alpha = 1.0 - np.exp(-2 * np.pi * cutoff / RATE)
    out = np.zeros(n)
    y1 = 0.0
    y2 = 0.0
    for i in range(n):
        y1 += alpha[i] * (raw[i] - y1)
        y2 += alpha[i] * (y1 - y2)
        out[i] = y2
    env = np.minimum(1.0, t / 0.018) * np.minimum(1.0, (dur - t) / 0.07)
    env *= 0.55 + 0.45 * np.exp(-u * 2.2)
    return out * env


def main() -> None:
    gap = np.zeros(int(0.07 * RATE))
    first = note(0.30, 233.1, 220.0, 0.0)       # Bb3, sagging
    second = note(0.62, 196.0, 155.6, 0.012)    # G3 sliding down to Eb3
    snd = np.concatenate([first, gap, second, np.zeros(int(0.04 * RATE))])
    snd = snd / np.max(np.abs(snd)) * 10 ** (-6.0 / 20.0)  # peak at -6 dBFS
    pcm = (snd * 32767.0).astype("<i2")
    with wave.open(str(OUT), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    print(f"wrote {OUT} ({len(snd) / RATE:.2f} s)")


if __name__ == "__main__":
    main()
