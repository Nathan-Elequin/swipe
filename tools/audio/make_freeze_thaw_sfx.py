#!/usr/bin/env python3
"""Procedural Freeze + Thaw SFX for the Petrify→Freeze overhaul.

status_freeze.wav — icy crystalline lock (distinct from stone grind / glass shatter)
status_thaw.wav   — ice cracking open (distinct from Glass Cannon shard spray)

CC0 1.0 original synth. Needs numpy. 16-bit mono 44.1 kHz WAV.
Run from repo root: python3 tools/audio/make_freeze_thaw_sfx.py
"""
from __future__ import annotations

import wave
from pathlib import Path

import numpy as np

RATE = 44100
OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "audio"


def _finish(x: np.ndarray, peak_db: float = -6.0) -> np.ndarray:
	x = x - np.mean(x)
	m = float(np.max(np.abs(x)) or 1.0)
	x = x / m * (10 ** (peak_db / 20.0))
	return x.astype(np.float64)


def _write(path: Path, snd: np.ndarray) -> None:
	pcm = (np.clip(snd, -1.0, 1.0) * 32767.0).astype("<i2")
	with wave.open(str(path), "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(RATE)
		w.writeframes(pcm.tobytes())
	print(f"wrote {path} ({len(snd) / RATE:.2f} s)")


def make_freeze() -> np.ndarray:
	"""Crystalline frost lock: rising ice chime + soft crackle latch."""
	dur = 0.55
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(20261225)

	# Rising crystalline partials (ice lock).
	chime = np.zeros(n)
	for i, (f0, amp) in enumerate([(920.0, 0.55), (1380.0, 0.38), (1840.0, 0.22), (2760.0, 0.12)]):
		f = f0 * (1.0 + 0.18 * u)
		phase = 2 * np.pi * np.cumsum(f) / RATE
		env = np.exp(-u * (2.4 + i * 0.7)) * (0.25 + 0.75 * (1.0 - np.exp(-u * 18.0)))
		chime += np.sin(phase) * amp * env
		# Soft odd harmonic for "ice" brightness without glass tinkle spray.
		chime += np.sin(phase * 2.0) * amp * 0.18 * env

	# Soft frost crackle underlay (filtered noise, short).
	noise = rng.uniform(-1.0, 1.0, n)
	# One-pole lowpass that opens then closes.
	cutoff = 900.0 + 2200.0 * np.exp(-((u - 0.18) ** 2) / 0.04)
	alpha = 1.0 - np.exp(-2 * np.pi * cutoff / RATE)
	crackle = np.zeros(n)
	y = 0.0
	for i in range(n):
		y += alpha[i] * (noise[i] - y)
		crackle[i] = y
	crackle *= np.exp(-u * 5.5) * (1.0 - np.exp(-u * 40.0)) * 0.35

	# Final latch tick (soft, not mining impact).
	tick_n = int(0.04 * RATE)
	tick = np.zeros(n)
	tick_t = np.arange(tick_n) / RATE
	tick_body = np.sin(2 * np.pi * 540.0 * tick_t) * np.exp(-tick_t * 55.0)
	tick_body += 0.4 * np.sin(2 * np.pi * 1080.0 * tick_t) * np.exp(-tick_t * 70.0)
	start = int(0.28 * RATE)
	tick[start : start + tick_n] = tick_body

	snd = chime + crackle + tick * 0.55
	# Fade tail.
	snd[-int(0.05 * RATE) :] *= np.linspace(1.0, 0.0, int(0.05 * RATE))
	return _finish(snd, -7.0)


def make_thaw() -> np.ndarray:
	"""Ice slab cracking open in place — not glass shard spray."""
	dur = 0.62
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(20261226)

	# Three staggered crack impacts (low→mid), like a frosty slab splitting.
	snd = np.zeros(n)
	for onset, f0, amp in [(0.00, 180.0, 0.9), (0.09, 260.0, 0.7), (0.18, 340.0, 0.55)]:
		i0 = int(onset * RATE)
		span = int(0.22 * RATE)
		tt = np.arange(span) / RATE
		burst = rng.uniform(-1.0, 1.0, span) * np.exp(-tt * 28.0)
		# Resonant body (ice mass), not bright glass ping.
		body = np.sin(2 * np.pi * f0 * tt) * np.exp(-tt * 14.0)
		body += 0.35 * np.sin(2 * np.pi * f0 * 1.7 * tt) * np.exp(-tt * 18.0)
		# Mild high hiss for frost flecks, rolled off.
		hiss = burst.copy()
		y = 0.0
		alpha = 1.0 - np.exp(-2 * np.pi * 1800.0 / RATE)
		for i in range(span):
			y += alpha * (hiss[i] - y)
			hiss[i] = y
		chunk = body * amp + hiss * 0.22 * amp
		end = min(n, i0 + span)
		snd[i0:end] += chunk[: end - i0]

	# Falling icy crumbs (descending short tones).
	for k, (onset, f0) in enumerate([(0.28, 720.0), (0.34, 540.0), (0.40, 410.0), (0.46, 300.0)]):
		i0 = int(onset * RATE)
		span = int(0.10 * RATE)
		tt = np.arange(span) / RATE
		crumb = np.sin(2 * np.pi * (f0 - 80.0 * tt / 0.10) * tt) * np.exp(-tt * 30.0)
		crumb *= 0.22 - k * 0.03
		end = min(n, i0 + span)
		snd[i0:end] += crumb[: end - i0]

	# Soft air release under the break (not a glass spray whoosh).
	air = rng.uniform(-1.0, 1.0, n) * np.exp(-((u - 0.22) ** 2) / 0.018) * 0.12
	y = 0.0
	alpha = 1.0 - np.exp(-2 * np.pi * 900.0 / RATE)
	for i in range(n):
		y += alpha * (air[i] - y)
		air[i] = y
	snd += air

	snd[-int(0.06 * RATE) :] *= np.linspace(1.0, 0.0, int(0.06 * RATE))
	return _finish(snd, -6.5)


def main() -> None:
	OUT_DIR.mkdir(parents=True, exist_ok=True)
	freeze = make_freeze()
	thaw = make_thaw()
	_write(OUT_DIR / "status_freeze.wav", freeze)
	_write(OUT_DIR / "status_thaw.wav", thaw)
	# Compat stems still referenced by older map rows / tools.
	_write(OUT_DIR / "status_petrify.wav", freeze)
	# Anchor grow crack: freeze lock with a light thaw crumb on the end.
	n = max(len(freeze), len(thaw))
	mix = np.zeros(n)
	mix[: len(freeze)] += freeze * 0.85
	mix[: len(thaw)] += thaw * 0.12
	_write(OUT_DIR / "anchor_freeze_crack.wav", _finish(mix, -7.0))
	print("FREEZE_THAW_SFX_OK")


if __name__ == "__main__":
	main()
