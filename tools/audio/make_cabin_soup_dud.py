#!/usr/bin/env python3
"""Makes assets/audio/cabin_soup_dud.wav: funny deflating-bag / sad-pffft for token/curse soup tosses.

Original sound, made from scratch here (no samples): CC0 1.0.
Run from the repo root:  python3 tools/audio/make_cabin_soup_dud.py
Needs numpy. Writes a 16-bit mono 44.1 kHz WAV.
"""
import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "cabin_soup_dud.wav"


def env_adsr(n: int, a: float = 0.01, d: float = 0.08, s: float = 0.35, r: float = 0.25) -> np.ndarray:
	t = np.arange(n) / RATE
	out = np.ones(n)
	a_n = int(a * RATE)
	d_n = int(d * RATE)
	r_n = int(r * RATE)
	for i in range(n):
		if i < a_n:
			out[i] = i / max(1, a_n)
		elif i < a_n + d_n:
			u = (i - a_n) / max(1, d_n)
			out[i] = 1.0 + (s - 1.0) * u
		elif i > n - r_n:
			out[i] = s * (n - i) / max(1, r_n)
		else:
			out[i] = s
	return out


def main() -> None:
	dur = 0.55
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(42)
	noise = rng.standard_normal(n)
	cutoff = 1800.0 * np.exp(-u * 3.8) + 120.0
	alpha = 1.0 - np.exp(-2 * np.pi * cutoff / RATE)
	filt = np.zeros(n)
	y = 0.0
	for i in range(n):
		y += alpha[i] * (noise[i] - y)
		filt[i] = y
	freq = 220.0 * (1.0 - 0.72 * u ** 0.7)
	phase = 2 * np.pi * np.cumsum(freq) / RATE
	tone = np.sin(phase) * 0.35 + 0.18 * np.sin(2 * phase)
	pfft = np.exp(-t * 18.0) * filt * 1.4
	body = (filt * 0.55 + tone * (0.55 + 0.45 * (1 - u))) * env_adsr(n, 0.008, 0.12, 0.4, 0.28)
	whine_f = 160.0 - 70.0 * u
	whine = np.sin(2 * np.pi * np.cumsum(whine_f) / RATE) * 0.12 * (u ** 1.2) * np.exp(-(1 - u) * 0.2)
	snd = pfft * 0.55 + body + whine
	snd = snd / (np.max(np.abs(snd)) + 1e-9) * 10 ** (-7.0 / 20.0)
	pcm = (snd * 32767.0).astype("<i2")
	with wave.open(str(OUT), "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(RATE)
		w.writeframes(pcm.tobytes())
	print(f"wrote {OUT} ({len(snd) / RATE:.2f} s)")


if __name__ == "__main__":
	main()
