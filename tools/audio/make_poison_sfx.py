#!/usr/bin/env python3
"""Procedural Poison apply / tick / clear SFX for the Poison VFX+SFX suite.

status_poison_apply.ogg — wet venomous splat + short hiss (apply to monster or player)
status_poison_tick.ogg  — acidic sizzle / corrosive bite (monster + player tick)
status_poison_clear.ogg — soft airy neutralize / dissipate puff

Keeps status_poison.ogg untouched as the legacy fallback / alias stem.

CC0 1.0 original synth. Needs numpy + ffmpeg. 48 kHz mono → OGG Vorbis.
Run from repo root: python3 tools/audio/make_poison_sfx.py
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


def make_apply() -> np.ndarray:
	"""Wet venomous splat + short hiss."""
	dur = 0.38
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(20261226)

	# Wet body: falling sine splat.
	f = 420.0 - 260.0 * u
	splat = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-u * 9.0)
	splat += 0.45 * np.sin(2 * np.pi * np.cumsum(f * 1.7) / RATE) * np.exp(-u * 12.0)

	# Bubble blips (reuse poison_bubbles feel, shorter).
	bubbles = np.zeros(n)
	for _ in range(5):
		o = int(rng.uniform(0.02, 0.22) * RATE)
		bd = rng.uniform(0.025, 0.05)
		m = int(RATE * bd)
		tt = np.arange(m) / RATE
		f0 = rng.uniform(280, 620)
		b = np.sin(2 * np.pi * np.cumsum(f0 * (1 + 2.2 * tt / bd)) / RATE)
		b *= np.exp(-tt / (bd * 0.45))
		end = min(n, o + m)
		bubbles[o:end] += b[: end - o] * rng.uniform(0.35, 0.7)

	# Short venom hiss (bandpassed noise).
	noise = rng.uniform(-1.0, 1.0, n)
	hiss = _one_pole_lp(noise, 2800.0) - _one_pole_lp(noise, 900.0)
	hiss *= np.exp(-((u - 0.12) ** 2) / 0.02) * 0.55

	snd = splat * 0.85 + bubbles * 0.7 + hiss
	fade = int(0.04 * RATE)
	snd[-fade:] *= np.linspace(1.0, 0.0, fade)
	return _finish(snd, -7.0)


def make_tick() -> np.ndarray:
	"""Acidic sizzle / corrosive bite — shorter, sharper than apply."""
	dur = 0.28
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(20261227)

	# Corrosive bite: quick mid hit + rising fizz.
	bite_f = 260.0 + 180.0 * u
	bite = np.sin(2 * np.pi * np.cumsum(bite_f) / RATE) * np.exp(-u * 14.0)
	bite += 0.5 * np.sin(2 * np.pi * np.cumsum(bite_f * 2.1) / RATE) * np.exp(-u * 18.0)

	noise = rng.uniform(-1.0, 1.0, n)
	# Opening bandpass: sizzle climbs then dies.
	cutoff = 1200.0 + 2400.0 * np.exp(-((u - 0.15) ** 2) / 0.05)
	sizzle = np.zeros(n)
	acc = 0.0
	for i in range(n):
		a = 1.0 - np.exp(-2.0 * np.pi * cutoff[i] / RATE)
		acc += a * (noise[i] - acc)
		sizzle[i] = acc
	sizzle *= (0.2 + 0.8 * (1.0 - np.exp(-u * 30.0))) * np.exp(-u * 4.5) * 0.7

	# Tiny click attack.
	click_n = int(0.012 * RATE)
	click = rng.uniform(-1.0, 1.0, click_n) * np.exp(-np.arange(click_n) / (RATE * 0.003))
	snd = bite * 0.75 + sizzle
	snd[:click_n] += click * 0.55
	fade = int(0.035 * RATE)
	snd[-fade:] *= np.linspace(1.0, 0.0, fade)
	return _finish(snd, -6.5)


def make_clear() -> np.ndarray:
	"""Soft airy neutralize / dissipate puff."""
	dur = 0.42
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(20261228)

	noise = rng.uniform(-1.0, 1.0, n)
	# Soft air whoosh, lowpassed, falling energy.
	air = _one_pole_lp(noise, 1400.0)
	air *= (1.0 - np.exp(-u * 25.0)) * np.exp(-u * 3.2) * 0.55

	# Gentle rising then fading tone (neutralize chime, not heal sparkle).
	f = 520.0 + 180.0 * u
	tone = np.sin(2 * np.pi * np.cumsum(f) / RATE)
	tone += 0.25 * np.sin(2 * np.pi * np.cumsum(f * 1.5) / RATE)
	tone *= np.exp(-((u - 0.18) ** 2) / 0.06) * 0.35

	# Soft puff front.
	pop_n = int(0.05 * RATE)
	pop_t = np.arange(pop_n) / RATE
	pop = np.sin(2 * np.pi * (300.0 - 160.0 * pop_t / 0.05) * pop_t) * np.exp(-pop_t * 40.0)

	snd = air + tone
	snd[:pop_n] += pop * 0.45
	fade = int(0.06 * RATE)
	snd[-fade:] *= np.linspace(1.0, 0.0, fade)
	return _finish(snd, -8.0)


def _write_import_ogg(stem: str) -> None:
	"""Minimal Godot 4 ogg import stub (Godot rewrites hashes on first import)."""
	path = OUT_DIR / f"{stem}.ogg.import"
	uid = "uid://poison" + stem.replace("_", "")[:12]
	text = f"""[remap]

importer="oggvorbisstr"
type="AudioStreamOggVorbis"
uid="{uid}"
path="res://.godot/imported/{stem}.ogg-pending.oggvorbisstr"

[deps]

source_file="res://assets/audio/{stem}.ogg"
dest_files=["res://.godot/imported/{stem}.ogg-pending.oggvorbisstr"]

[params]

loop=false
loop_offset=0
bpm=0
beat_count=0
bar_beats=4
"""
	path.write_text(text)
	print(f"wrote {path}")


def main() -> None:
	OUT_DIR.mkdir(parents=True, exist_ok=True)
	recipes = {
		"status_poison_apply": make_apply(),
		"status_poison_tick": make_tick(),
		"status_poison_clear": make_clear(),
	}
	for stem, snd in recipes.items():
		wav = OUT_DIR / f"{stem}.wav"
		ogg = OUT_DIR / f"{stem}.ogg"
		_write_wav(wav, snd)
		_wav_to_ogg(wav, ogg)
		_write_import_ogg(stem)
		# Keep wav for rebuild parity with freeze/thaw; game prefers .ogg.
	print("POISON_SFX_OK")


if __name__ == "__main__":
	main()
