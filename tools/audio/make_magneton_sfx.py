#!/usr/bin/env python3
"""Procedural Magneton (Magnanimous) telegraph sounds.

mon_magneton_pull_loop  soft ambient bed: two slow magnetic "pulls" per loop,
                        silent at both ends so the loop point cannot click.
                        One pull lasts PULL_S, the same beat as the wheel's
                        blocked-arrow tug (MAGNET_TUG_PERIOD in boss_wheel.gd).
mon_magneton_resist     one tug: the hum strains upward, then twangs back.
                        The twang lands where the wheel slingshots
                        (MAGNET_TUG_STRAIN of the beat).

CC0 1.0 original synth. Needs numpy + ffmpeg. 48 kHz mono -> OGG Vorbis.
Run from repo root: python3 tools/audio/make_magneton_sfx.py
"""
from __future__ import annotations

import subprocess
import wave
from pathlib import Path

import numpy as np

RATE = 48000
OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "audio"
PULL_S = 0.95
STRAIN_FRAC = 0.5


def _finish(x: np.ndarray, peak_db: float = -6.0) -> np.ndarray:
	x = x - np.mean(x)
	m = float(np.max(np.abs(x)) or 1.0)
	return (x / m * (10 ** (peak_db / 20.0))).astype(np.float64)


def _write_wav(path: Path, snd: np.ndarray) -> None:
	pcm = (np.clip(snd, -1.0, 1.0) * 32767.0).astype("<i2")
	with wave.open(str(path), "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(RATE)
		w.writeframes(pcm.tobytes())
	print(f"wrote {path} ({len(snd) / RATE:.2f} s)")


def _wav_to_ogg(wav: Path, ogg: Path) -> None:
	subprocess.run(
		["ffmpeg", "-nostdin", "-y", "-v", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "4", str(ogg)],
		check=True,
	)
	print(f"encoded {ogg}")


def _one_pole_lp(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
	alpha = 1.0 - np.exp(-2.0 * np.pi * cutoff_hz / RATE)
	y = np.zeros_like(x)
	acc = 0.0
	for i in range(len(x)):
		acc += alpha * (x[i] - acc)
		y[i] = acc
	return y


def _tone(freq: np.ndarray) -> np.ndarray:
	return np.sin(2 * np.pi * np.cumsum(freq) / RATE)


def _one_pull(seed: int, pitch: float) -> np.ndarray:
	"""A single soft pull: the hum swells and bends up, then lets go."""
	n = int(PULL_S * RATE)
	u = np.arange(n) / n
	rng = np.random.default_rng(seed)
	# Slow swell that peaks late (a pull, not a hit), and is zero at both ends.
	env = np.sin(np.pi * u) ** 2 * (0.35 + 0.65 * u)
	env *= np.clip((1.0 - u) / 0.12, 0.0, 1.0)
	bend = 1.0 + 0.10 * u ** 1.5
	f0 = 92.0 * pitch * bend
	hum = _tone(f0) + 0.42 * _tone(f0 * 2.0) + 0.20 * _tone(f0 * 3.0)
	# Faint flutter so it reads as a field, not an organ note.
	flutter = 1.0 + 0.16 * np.sin(2 * np.pi * 13.0 * u * PULL_S)
	air = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 700.0) * 0.30
	return (hum * flutter + air) * env


def make_pull_loop() -> np.ndarray:
	a = _one_pull(2026122601, 1.0)
	b = _one_pull(2026122602, 0.94)
	return _finish(np.concatenate([a, b]), -9.0)


def make_resist() -> np.ndarray:
	strain_s = PULL_S * STRAIN_FRAC
	n1 = int(strain_s * RATE)
	u1 = np.arange(n1) / n1
	rng = np.random.default_rng(2026122603)
	# Strain: hum climbs and shudders harder the further the wheel is twisted.
	f1 = 118.0 + 88.0 * u1 ** 1.3
	shudder = 1.0 + (0.15 + 0.45 * u1) * np.sin(2 * np.pi * (18.0 + 14.0 * u1) * u1 * strain_s)
	strain = (_tone(f1) + 0.5 * _tone(f1 * 2.0) + 0.25 * _tone(f1 * 3.01)) * shudder
	strain += _one_pole_lp(rng.uniform(-1.0, 1.0, n1), 1800.0) * 0.25 * u1
	strain *= np.clip(u1 / 0.08, 0.0, 1.0) * (0.25 + 0.75 * u1)
	# Slingshot: springy twang that drops fast and rings out.
	n2 = int(0.34 * RATE)
	u2 = np.arange(n2) / n2
	f2 = 96.0 + 300.0 * np.exp(-u2 * 9.0)
	twang = (_tone(f2) + 0.45 * _tone(f2 * 2.02)) * np.exp(-u2 * 6.5)
	wobble = 1.0 + 0.35 * np.sin(2 * np.pi * 21.0 * u2 * 0.34) * np.exp(-u2 * 4.0)
	thunk = _tone(np.full(n2, 70.0)) * np.exp(-u2 * 16.0) * 0.8
	snap = twang * wobble + thunk
	snap[: int(0.004 * RATE)] *= np.linspace(0.0, 1.0, int(0.004 * RATE))
	out = np.concatenate([strain * 0.75, snap])
	fade = int(0.012 * RATE)
	out[-fade:] *= np.linspace(1.0, 0.0, fade)
	return _finish(out, -6.5)


def _emit(stem: str, maker) -> None:
	wav = OUT_DIR / f"{stem}.tmp.wav"
	_write_wav(wav, maker())
	_wav_to_ogg(wav, OUT_DIR / f"{stem}.ogg")
	wav.unlink()


def main() -> None:
	OUT_DIR.mkdir(parents=True, exist_ok=True)
	_emit("mon_magneton_pull_loop", make_pull_loop)
	_emit("mon_magneton_resist", make_resist)
	print("magneton sfx done")


if __name__ == "__main__":
	main()
