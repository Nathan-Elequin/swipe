#!/usr/bin/env python3
"""Procedural Pass-2 combat VFX/SFX suite cues.

status_thorns.ogg      — briar spike / recoil thorns
status_lifelink.ogg    — crimson drain / tether pulse
status_infinite.ogg    — shimmering loop-copy chime
item_use_ouroboros_band.ogg — serpent band mark (not Hex)
chaos_transform.ogg    — warp whoosh + warble body
status_decay.ogg       — eerie crumbling rot (Zombie)
item_spin_marble.ogg   — resonant stone-growth ping

CC0 1.0 original synth. Needs numpy + ffmpeg. 48 kHz mono → OGG Vorbis.
Run from repo root: python3 tools/audio/make_pass2_sfx.py
"""
from __future__ import annotations

import subprocess
import wave
from pathlib import Path

import numpy as np

RATE = 48000
OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "audio"


def _finish(x: np.ndarray, peak_db: float = -6.0) -> np.ndarray:
	x = x - np.mean(x)
	m = float(np.max(np.abs(x)) or 1.0)
	x = x / m * (10 ** (peak_db / 20.0))
	return x.astype(np.float64)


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
		[
			"ffmpeg", "-nostdin", "-y", "-v", "error",
			"-i", str(wav),
			"-c:a", "libvorbis", "-q:a", "4",
			str(ogg),
		],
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


def _fade_edges(snd: np.ndarray, ms: float = 8.0) -> np.ndarray:
	fade = max(1, int(ms * 0.001 * RATE))
	snd = snd.copy()
	snd[:fade] *= np.linspace(0.0, 1.0, fade)
	snd[-fade:] *= np.linspace(1.0, 0.0, fade)
	return snd


def make_thorns() -> np.ndarray:
	"""Crisp briar spike burst + woody recoil."""
	dur = 0.32
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(202612261)

	# Sharp spike: fast rising then falling saw-ish transient.
	f = 880.0 - 520.0 * u
	spike = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-u * 16.0)
	spike += 0.55 * np.sin(2 * np.pi * np.cumsum(f * 2.3) / RATE) * np.exp(-u * 22.0)

	# Brittle crackle (band-limited noise).
	noise = rng.uniform(-1.0, 1.0, n)
	crack = _one_pole_lp(noise, 4200.0) - _one_pole_lp(noise, 1400.0)
	crack *= np.exp(-((u - 0.08) ** 2) / 0.012) * 0.85

	# Woody body thump (recoil).
	thump_f = 140.0 - 40.0 * u
	thump = np.sin(2 * np.pi * np.cumsum(thump_f) / RATE) * np.exp(-u * 9.0) * 0.7

	snd = spike * 0.9 + crack + thump
	return _finish(_fade_edges(snd), -7.0)


def make_lifelink() -> np.ndarray:
	"""Crimson drain pulse — low suck + soft heart thump."""
	dur = 0.42
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(202612262)

	# Descending suck tone.
	f = 360.0 - 220.0 * u
	suck = np.sin(2 * np.pi * np.cumsum(f) / RATE) * (0.35 + 0.65 * (1.0 - u))
	suck *= np.exp(-((u - 0.35) ** 2) / 0.18)

	# Soft heartbeat double-tap.
	pulse = np.zeros(n)
	for center, amp in ((0.12, 0.9), (0.28, 0.55)):
		pulse += amp * np.exp(-((u - center) ** 2) / 0.004) * np.sin(2 * np.pi * 90.0 * t)

	# Thin airy hiss for drain feel.
	noise = rng.uniform(-1.0, 1.0, n)
	hiss = _one_pole_lp(noise, 2200.0) - _one_pole_lp(noise, 700.0)
	hiss *= 0.35 * np.exp(-u * 3.5)

	snd = suck * 0.85 + pulse * 0.55 + hiss
	return _finish(_fade_edges(snd, 12.0), -8.0)


def make_infinite() -> np.ndarray:
	"""Shimmering loop-copy chime — bright, short, magical."""
	dur = 0.36
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(202612263)

	partials = []
	for i, (f0, amp) in enumerate(((740.0, 1.0), (1110.0, 0.55), (1480.0, 0.35), (2220.0, 0.22))):
		ph = 2 * np.pi * f0 * t + i * 0.4
		env = np.exp(-u * (6.0 + i * 2.5))
		# Slight vibrato shimmer.
		vib = 1.0 + 0.012 * np.sin(2 * np.pi * (7.0 + i) * t)
		partials.append(amp * np.sin(ph * vib) * env)
	chime = sum(partials)

	# Soft sparkle noise bloom at the attack.
	noise = rng.uniform(-1.0, 1.0, n)
	spark = _one_pole_lp(noise, 5000.0) - _one_pole_lp(noise, 1800.0)
	spark *= np.exp(-u * 14.0) * 0.4

	snd = chime * 0.9 + spark
	return _finish(_fade_edges(snd, 10.0), -8.0)


def make_ouroboros() -> np.ndarray:
	"""Serpent band mark — coiled whoosh + soft scale click (not Hex)."""
	dur = 0.40
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(202612264)

	# Coiling whoosh (noise through rising/falling band).
	noise = rng.uniform(-1.0, 1.0, n)
	whoosh = _one_pole_lp(noise, 1800.0)
	whoosh *= (np.sin(np.pi * u) ** 1.4) * (0.55 + 0.45 * np.sin(np.pi * u) ** 2)

	# Soft metallic scale tick.
	tick_f = 620.0 - 180.0 * u
	tick = np.sin(2 * np.pi * np.cumsum(tick_f) / RATE) * np.exp(-((u - 0.18) ** 2) / 0.01)
	tick += 0.4 * np.sin(2 * np.pi * np.cumsum(tick_f * 1.8) / RATE) * np.exp(-((u - 0.22) ** 2) / 0.012)

	# Low serpentine hum.
	hum = np.sin(2 * np.pi * 110.0 * t) * np.sin(np.pi * u) * 0.35

	snd = whoosh * 0.75 + tick * 0.7 + hum
	return _finish(_fade_edges(snd, 12.0), -7.5)


def make_transform() -> np.ndarray:
	"""Chaos transform family — warp whoosh + wobbly body (fills empty files[])."""
	dur = 0.38
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(202612265)

	noise = rng.uniform(-1.0, 1.0, n)
	whoosh = _one_pole_lp(noise, 1600.0)
	whoosh *= np.exp(-u * 4.5) * (0.55 + 0.45 * (1.0 - u))

	# Wobbly pizzicato-like trill body.
	f = 420.0 + 180.0 * np.sin(2 * np.pi * 9.0 * t) + 90.0 * u
	trill = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-u * 5.5)
	trill += 0.45 * np.sin(2 * np.pi * np.cumsum(f * 1.5) / RATE) * np.exp(-u * 7.0)

	# Soft landing bong.
	bong = np.sin(2 * np.pi * 220.0 * t) * np.exp(-u * 8.0) * 0.45

	snd = whoosh * 0.7 + trill * 0.85 + bong
	return _finish(_fade_edges(snd, 10.0), -7.0)


def make_decay() -> np.ndarray:
	"""Eerie crumbling / rot — dry grit + falling tone (not Poison)."""
	dur = 0.40
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(202612266)

	# Falling hollow tone.
	f = 210.0 - 120.0 * u
	tone = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-u * 4.5)
	tone += 0.35 * np.sin(2 * np.pi * np.cumsum(f * 0.5) / RATE) * np.exp(-u * 3.5)

	# Dry crumbly grit (filtered noise bursts).
	noise = rng.uniform(-1.0, 1.0, n)
	grit = _one_pole_lp(noise, 1800.0) - _one_pole_lp(noise, 400.0)
	envelope = 0.55 + 0.45 * np.sin(2 * np.pi * 14.0 * t) ** 2
	grit *= envelope * np.exp(-u * 2.8) * 0.75

	# Soft bone click.
	click = np.exp(-((u - 0.08) ** 2) / 0.0015) * np.sin(2 * np.pi * 980.0 * t) * 0.5

	snd = tone * 0.7 + grit + click
	return _finish(_fade_edges(snd, 14.0), -8.0)


def make_marble() -> np.ndarray:
	"""Resonant stone-growth ping for Marble Spin squash."""
	dur = 0.30
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(202612267)

	# Stone body resonance.
	f = 380.0 + 60.0 * u
	body = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-u * 7.0)
	body += 0.5 * np.sin(2 * np.pi * np.cumsum(f * 1.67) / RATE) * np.exp(-u * 10.0)
	body += 0.25 * np.sin(2 * np.pi * np.cumsum(f * 2.4) / RATE) * np.exp(-u * 14.0)

	# Soft click attack.
	noise = rng.uniform(-1.0, 1.0, n)
	click = _one_pole_lp(noise, 3500.0) * np.exp(-u * 28.0) * 0.55

	snd = body * 0.95 + click
	return _finish(_fade_edges(snd, 8.0), -7.5)


def _emit(stem: str, maker) -> None:
	wav = OUT_DIR / f"{stem}.wav"
	ogg = OUT_DIR / f"{stem}.ogg"
	snd = maker()
	_write_wav(wav, snd)
	_wav_to_ogg(wav, ogg)


def main() -> None:
	OUT_DIR.mkdir(parents=True, exist_ok=True)
	_emit("status_thorns", make_thorns)
	_emit("status_lifelink", make_lifelink)
	_emit("status_infinite", make_infinite)
	_emit("item_use_ouroboros_band", make_ouroboros)
	_emit("chaos_transform", make_transform)
	_emit("status_decay", make_decay)
	_emit("item_spin_marble", make_marble)
	print("pass2 sfx done")


if __name__ == "__main__":
	main()
