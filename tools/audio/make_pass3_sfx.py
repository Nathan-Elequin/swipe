#!/usr/bin/env python3
"""Procedural Pass-3 enemy-item hit/effect cues.

Distinct audible layers for the 20 remaining enemy-targeting items.
item.use.* may already fire on announce; these cover stab/hit/shatter/snuff/
horn/pact beats so none of the 20 feel silent or generic.

CC0 1.0 original synth. Needs numpy + ffmpeg. 48 kHz mono → OGG Vorbis.
Run from repo root: python3 tools/audio/make_pass3_sfx.py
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


def _stab(seed: int, pitch: float = 1.0, heavy: bool = False) -> np.ndarray:
	dur = 0.18 if not heavy else 0.26
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(seed)
	f = (920.0 if not heavy else 640.0) * pitch - 380.0 * u
	blade = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-u * 18.0)
	blade += 0.45 * np.sin(2 * np.pi * np.cumsum(f * 2.1) / RATE) * np.exp(-u * 24.0)
	noise = rng.uniform(-1.0, 1.0, n)
	scratch = (_one_pole_lp(noise, 5000.0) - _one_pole_lp(noise, 1600.0)) * np.exp(-u * 22.0) * 0.7
	thump = np.sin(2 * np.pi * np.cumsum((120.0 if heavy else 160.0) - 40.0 * u) / RATE) * np.exp(-u * 10.0) * (0.85 if heavy else 0.55)
	return _finish(_fade_edges(blade * 0.9 + scratch + thump), -7.0)


def make_sai_stab() -> np.ndarray:
	"""Quick double stab: two short metal pokes."""
	a = _stab(2026122611, 1.05, False)
	b = _stab(2026122612, 0.98, False)
	gap = np.zeros(int(0.06 * RATE))
	return _finish(np.concatenate([a * 0.9, gap, b]), -6.5)


def make_sai_stab_heavy() -> np.ndarray:
	"""Punchier Attack-4 sai stab."""
	a = _stab(2026122613, 0.92, True)
	b = _stab(2026122614, 0.88, True)
	gap = np.zeros(int(0.05 * RATE))
	return _finish(np.concatenate([a, gap, b * 1.05]), -6.0)


def make_chain_whip() -> np.ndarray:
	dur = 0.34
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122620)
	whoosh = (_one_pole_lp(rng.uniform(-1.0, 1.0, n), 2800.0) - _one_pole_lp(rng.uniform(-1.0, 1.0, n), 600.0))
	whoosh *= np.exp(-((u - 0.35) ** 2) / 0.05) * 0.9
	clank_f = 480.0 - 160.0 * u
	clank = np.sin(2 * np.pi * np.cumsum(clank_f) / RATE) * np.exp(-((u - 0.55) ** 2) / 0.01) * 0.95
	clank += 0.55 * np.sin(2 * np.pi * np.cumsum(clank_f * 2.4) / RATE) * np.exp(-((u - 0.55) ** 2) / 0.008)
	return _finish(_fade_edges(whoosh + clank), -7.0)


def make_chain_latch() -> np.ndarray:
	dur = 0.22
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122621)
	click = np.exp(-((u - 0.08) ** 2) / 0.0008) * np.sin(2 * np.pi * 1400.0 * t)
	body = np.sin(2 * np.pi * np.cumsum(320.0 - 80.0 * u) / RATE) * np.exp(-u * 9.0) * 0.7
	rattle = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 4200.0) * np.exp(-((u - 0.12) ** 2) / 0.01) * 0.45
	return _finish(_fade_edges(click * 0.85 + body + rattle), -7.5)


def make_bloody_punch() -> np.ndarray:
	dur = 0.36
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122630)
	thump = np.sin(2 * np.pi * np.cumsum(90.0 - 25.0 * u) / RATE) * np.exp(-u * 7.0)
	wet = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 900.0) * np.exp(-((u - 0.12) ** 2) / 0.02) * 0.85
	slap = np.sin(2 * np.pi * 220.0 * t) * np.exp(-((u - 0.1) ** 2) / 0.004) * 0.7
	return _finish(_fade_edges(thump * 0.95 + wet + slap), -6.5)


def make_spiked_bash() -> np.ndarray:
	dur = 0.30
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122640)
	metal = np.sin(2 * np.pi * np.cumsum(540.0 - 220.0 * u) / RATE) * np.exp(-u * 12.0)
	metal += 0.55 * np.sin(2 * np.pi * np.cumsum(980.0 - 300.0 * u) / RATE) * np.exp(-u * 16.0)
	spike = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 5500.0) * np.exp(-u * 28.0) * 0.7
	body = np.sin(2 * np.pi * np.cumsum(130.0 - 30.0 * u) / RATE) * np.exp(-u * 8.0) * 0.75
	return _finish(_fade_edges(metal + spike + body), -6.5)


def make_crowbar_pry() -> np.ndarray:
	dur = 0.34
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122650)
	creak = np.sin(2 * np.pi * np.cumsum(180.0 + 40.0 * np.sin(u * 18.0)) / RATE) * (0.4 + 0.6 * u) * np.exp(-((u - 0.45) ** 2) / 0.12)
	clang = np.sin(2 * np.pi * np.cumsum(620.0 - 200.0 * u) / RATE) * np.exp(-((u - 0.62) ** 2) / 0.008)
	clang += 0.4 * _one_pole_lp(rng.uniform(-1.0, 1.0, n), 3800.0) * np.exp(-((u - 0.62) ** 2) / 0.006)
	return _finish(_fade_edges(creak * 0.85 + clang), -7.0)


def make_fangs_bite() -> np.ndarray:
	dur = 0.28
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122660)
	crunch = np.sin(2 * np.pi * np.cumsum(280.0 - 90.0 * u) / RATE) * np.exp(-u * 10.0)
	crunch += 0.55 * np.sin(2 * np.pi * np.cumsum(760.0 - 240.0 * u) / RATE) * np.exp(-u * 16.0)
	snap = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 3200.0) * np.exp(-((u - 0.08) ** 2) / 0.003) * 0.8
	return _finish(_fade_edges(crunch + snap), -6.5)


def make_fangs_drain() -> np.ndarray:
	dur = 0.42
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122661)
	suck = np.sin(2 * np.pi * np.cumsum(340.0 - 200.0 * u) / RATE) * (0.3 + 0.7 * (1.0 - u))
	suck *= np.exp(-((u - 0.4) ** 2) / 0.2)
	drip = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 700.0) * np.exp(-u * 3.5) * 0.45
	heart = np.exp(-((u - 0.18) ** 2) / 0.004) * np.sin(2 * np.pi * 95.0 * t) * 0.55
	return _finish(_fade_edges(suck * 0.9 + drip + heart), -7.5)


def make_arrow_thud() -> np.ndarray:
	dur = 0.28
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122670)
	whoosh = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 2200.0) * np.exp(-((u - 0.25) ** 2) / 0.04) * 0.55
	thud = np.sin(2 * np.pi * np.cumsum(140.0 - 50.0 * u) / RATE) * np.exp(-((u - 0.55) ** 2) / 0.01)
	thud += 0.45 * np.sin(2 * np.pi * np.cumsum(420.0 - 120.0 * u) / RATE) * np.exp(-((u - 0.55) ** 2) / 0.008)
	return _finish(_fade_edges(whoosh + thud), -6.5)


def make_arrow_self_drip() -> np.ndarray:
	dur = 0.22
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122671)
	drip = np.sin(2 * np.pi * np.cumsum(520.0 - 260.0 * u) / RATE) * np.exp(-u * 10.0) * 0.7
	wet = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 1100.0) * np.exp(-((u - 0.15) ** 2) / 0.015) * 0.55
	return _finish(_fade_edges(drip + wet), -9.0)


def make_shrapnel_twang() -> np.ndarray:
	dur = 0.32
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122680)
	twang = np.sin(2 * np.pi * np.cumsum(880.0 - 420.0 * u) / RATE) * np.exp(-u * 9.0)
	twang += 0.4 * np.sin(2 * np.pi * np.cumsum(1320.0 - 500.0 * u) / RATE) * np.exp(-u * 14.0)
	scrap = (_one_pole_lp(rng.uniform(-1.0, 1.0, n), 4800.0) - _one_pole_lp(rng.uniform(-1.0, 1.0, n), 1400.0))
	scrap *= np.exp(-((u - 0.4) ** 2) / 0.06) * 0.7
	return _finish(_fade_edges(twang * 0.85 + scrap), -7.0)


def _glass_shatter(seed: int, pitch: float) -> np.ndarray:
	dur = 0.36
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(seed)
	noise = rng.uniform(-1.0, 1.0, n)
	bright = _one_pole_lp(noise, 7000.0 * pitch) - _one_pole_lp(noise, 1800.0 * pitch)
	bright *= np.exp(-u * 8.0) * 0.95
	rings = np.zeros(n)
	for i, (hz, amp, c) in enumerate(((2100.0, 0.7, 0.08), (3200.0, 0.45, 0.14), (4600.0, 0.3, 0.2))):
		rings += amp * np.exp(-((u - c) ** 2) / 0.002) * np.sin(2 * np.pi * hz * pitch * t)
	body = np.sin(2 * np.pi * np.cumsum(260.0 * pitch - 80.0 * u) / RATE) * np.exp(-u * 7.0) * 0.45
	return _finish(_fade_edges(bright + rings + body), -6.0)


def make_glass_big() -> np.ndarray:
	return _glass_shatter(2026122690, 1.0)


def make_glass_med() -> np.ndarray:
	return _glass_shatter(2026122691, 1.18)


def make_glass_small() -> np.ndarray:
	return _glass_shatter(2026122692, 1.4)


def make_lantern_sweep() -> np.ndarray:
	dur = 0.40
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122700)
	warm = np.sin(2 * np.pi * np.cumsum(220.0 + 40.0 * np.sin(u * 6.0)) / RATE) * (0.35 + 0.65 * np.sin(np.pi * u))
	warm += 0.35 * np.sin(2 * np.pi * np.cumsum(440.0 + 30.0 * np.sin(u * 5.0)) / RATE)
	flicker = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 900.0) * 0.25 * (0.5 + 0.5 * np.sin(2 * np.pi * 11.0 * t))
	return _finish(_fade_edges(warm * 0.85 + flicker, 12.0), -8.0)


def make_lantern_snuff() -> np.ndarray:
	dur = 0.24
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122701)
	puff = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 1600.0) * np.exp(-u * 10.0) * 0.8
	tone = np.sin(2 * np.pi * np.cumsum(180.0 - 90.0 * u) / RATE) * np.exp(-u * 8.0) * 0.55
	return _finish(_fade_edges(puff + tone), -8.5)


def make_padlock_drop() -> np.ndarray:
	dur = 0.30
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122710)
	whoosh = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 1800.0) * np.exp(-((u - 0.3) ** 2) / 0.05) * 0.5
	thud = np.sin(2 * np.pi * np.cumsum(110.0 - 30.0 * u) / RATE) * np.exp(-((u - 0.55) ** 2) / 0.01)
	thud += 0.4 * np.sin(2 * np.pi * np.cumsum(280.0 - 60.0 * u) / RATE) * np.exp(-((u - 0.55) ** 2) / 0.008)
	return _finish(_fade_edges(whoosh + thud), -6.5)


def make_padlock_snap() -> np.ndarray:
	dur = 0.20
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122711)
	click = np.exp(-((u - 0.07) ** 2) / 0.0006) * np.sin(2 * np.pi * 1600.0 * t)
	snap = np.exp(-((u - 0.12) ** 2) / 0.001) * np.sin(2 * np.pi * 980.0 * t) * 0.85
	rattle = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 3500.0) * np.exp(-((u - 0.15) ** 2) / 0.008) * 0.4
	return _finish(_fade_edges(click + snap + rattle), -7.0)


def make_warhorn() -> np.ndarray:
	dur = 0.55
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	f = 180.0 + 40.0 * u
	brass = np.sin(2 * np.pi * np.cumsum(f) / RATE)
	brass += 0.55 * np.sin(2 * np.pi * np.cumsum(f * 2.0) / RATE)
	brass += 0.25 * np.sin(2 * np.pi * np.cumsum(f * 3.0) / RATE)
	env = np.sin(np.pi * np.clip(u * 1.15, 0.0, 1.0)) ** 1.2
	vibrato = 1.0 + 0.015 * np.sin(2 * np.pi * 5.5 * t)
	return _finish(_fade_edges(brass * env * vibrato, 14.0), -6.0)


def make_blood_pact() -> np.ndarray:
	dur = 0.44
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122730)
	drone = np.sin(2 * np.pi * np.cumsum(90.0 - 20.0 * u) / RATE) * (0.4 + 0.6 * np.sin(np.pi * u))
	drone += 0.35 * np.sin(2 * np.pi * np.cumsum(180.0 - 40.0 * u) / RATE)
	suck = np.sin(2 * np.pi * np.cumsum(300.0 - 160.0 * u) / RATE) * np.exp(-((u - 0.45) ** 2) / 0.1) * 0.7
	hiss = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 1600.0) * 0.2 * (1.0 - u)
	return _finish(_fade_edges(drone * 0.85 + suck + hiss, 12.0), -7.5)


def make_ale_splash() -> np.ndarray:
	dur = 0.36
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122740)
	tip = np.sin(2 * np.pi * np.cumsum(240.0 - 80.0 * u) / RATE) * np.exp(-((u - 0.2) ** 2) / 0.03) * 0.55
	splash = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 2400.0) * np.exp(-((u - 0.4) ** 2) / 0.03) * 0.85
	chime = np.sin(2 * np.pi * 880.0 * t) * np.exp(-((u - 0.55) ** 2) / 0.01) * 0.45
	chime += 0.3 * np.sin(2 * np.pi * 1320.0 * t) * np.exp(-((u - 0.58) ** 2) / 0.012)
	return _finish(_fade_edges(tip + splash + chime), -7.5)


def make_grimoire_snap() -> np.ndarray:
	dur = 0.24
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	rng = np.random.default_rng(2026122750)
	page = _one_pole_lp(rng.uniform(-1.0, 1.0, n), 2800.0) * np.exp(-((u - 0.1) ** 2) / 0.008) * 0.7
	snap = np.sin(2 * np.pi * np.cumsum(420.0 - 100.0 * u) / RATE) * np.exp(-((u - 0.15) ** 2) / 0.006)
	glow = np.sin(2 * np.pi * 660.0 * t) * np.exp(-u * 6.0) * 0.35
	return _finish(_fade_edges(page + snap + glow), -7.5)


def make_grimoire_echo() -> np.ndarray:
	dur = 0.42
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	f = 520.0 - 220.0 * u
	blast = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-u * 5.5)
	blast += 0.5 * np.sin(2 * np.pi * np.cumsum(f * 1.5) / RATE) * np.exp(-u * 7.0)
	blast += 0.3 * np.sin(2 * np.pi * np.cumsum(f * 0.5) / RATE) * np.exp(-u * 4.0)
	return _finish(_fade_edges(blast, 12.0), -6.5)


def make_item_use_warhorn() -> np.ndarray:
	return make_warhorn()


def make_item_use_rubber() -> np.ndarray:
	"""Short rubber stretch for announce (bounce cue already procedural)."""
	dur = 0.28
	n = int(dur * RATE)
	t = np.arange(n) / RATE
	u = t / dur
	bend = 1.0 + 1.2 * np.exp(-u * 14.0)
	boing = np.sin(2 * np.pi * 210.0 * bend * t) * np.exp(-u * 8.0)
	boing += 0.4 * np.sin(2 * np.pi * 105.0 * bend * t) * np.exp(-u * 7.0)
	return _finish(_fade_edges(boing), -7.0)


def make_item_use_shrapnel_bow() -> np.ndarray:
	return make_shrapnel_twang()


def make_item_use_tithe() -> np.ndarray:
	return make_lantern_sweep()


def _emit(stem: str, maker) -> None:
	wav = OUT_DIR / f"{stem}.wav"
	ogg = OUT_DIR / f"{stem}.ogg"
	snd = maker()
	_write_wav(wav, snd)
	_wav_to_ogg(wav, ogg)
	# Drop intermediate wav — repo ships ogg (+ Godot .import later).
	wav.unlink(missing_ok=True)


def main() -> None:
	OUT_DIR.mkdir(parents=True, exist_ok=True)
	jobs = [
		("item_hit_sai_stab", make_sai_stab),
		("item_hit_sai_stab_heavy", make_sai_stab_heavy),
		("item_hit_iron_chain", make_chain_whip),
		("item_fx_iron_chain_latch", make_chain_latch),
		("item_hit_bloody_wraps", make_bloody_punch),
		("item_hit_spiked_shield", make_spiked_bash),
		("item_hit_crowbar_pry", make_crowbar_pry),
		("item_hit_fangs_bite", make_fangs_bite),
		("item_fx_fangs_drain", make_fangs_drain),
		("item_hit_arrow_head", make_arrow_thud),
		("item_fx_arrow_head_self", make_arrow_self_drip),
		("item_hit_shrapnel_bow", make_shrapnel_twang),
		("item_hit_glass_big", make_glass_big),
		("item_hit_glass_med", make_glass_med),
		("item_hit_glass_small", make_glass_small),
		("item_fx_tithe_lantern_sweep", make_lantern_sweep),
		("item_fx_tithe_lantern_snuff", make_lantern_snuff),
		("item_fx_padlock_drop", make_padlock_drop),
		("item_fx_padlock_snap", make_padlock_snap),
		("item_fx_warhorn_blast", make_warhorn),
		("item_fx_blood_pact", make_blood_pact),
		("item_fx_ale_flagon", make_ale_splash),
		("item_fx_grimoire_snap", make_grimoire_snap),
		("item_fx_grimoire_echo", make_grimoire_echo),
		("item_use_warhorn", make_item_use_warhorn),
		("item_use_rubber_vest", make_item_use_rubber),
		("item_use_shrapnel_crossbow", make_item_use_shrapnel_bow),
		("item_use_shrapnel_longbow", make_item_use_shrapnel_bow),
		("item_use_tithe_lantern", make_item_use_tithe),
		# Point glass family use cues at dedicated shatter stems (were arrow_head).
		("item_use_glass_cannon", make_glass_big),
		("item_use_big_shard", make_glass_big),
		("item_use_medium_shard", make_glass_med),
		("item_use_small_shard", make_glass_small),
	]
	for stem, maker in jobs:
		_emit(stem, maker)
	print("pass3 sfx done (%d stems)" % len(jobs))


if __name__ == "__main__":
	main()
