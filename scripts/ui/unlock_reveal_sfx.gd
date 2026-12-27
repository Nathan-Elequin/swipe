extends Node
## Sounds for the Unlock Reveal screen only. The short ones are made here from sine waves
## and noise (nothing to download, nothing to license); the Will bar's ticks reuse the
## game's own `will.tick` / `will.checkpoint` / `will.impact` cues through `game_sfx`.
## The game's audio system is not changed: these play on its SFX and UI buses, so the
## volume sliders and mute still apply.
##
## Every cue asked for is written to `heard`, played or not, so a test can listen.

const RATE := 22050
## cue name: [bus, volume in dB]
const CUES := {
	"hover": ["UI", -17.0],
	"click": ["UI", -9.0],
	"summon": ["SFX", -8.0],
	"swirl": ["SFX", -7.0],
	"sparkle": ["SFX", -6.0],
	"impact": ["SFX", -4.0],
	"step": ["SFX", -6.0],
	"count": ["UI", -9.0],
	"settle": ["SFX", -12.0],
}
## Cues that belong to the game's sound map; played through `game_sfx.play_event`.
const GAME_CUES := {
	"bar_tick": &"will.tick",
	"bar_checkpoint": &"will.checkpoint",
	"bar_land": &"will.impact",
}
const VOICES := 6

static var _bank: Dictionary = {}

## The game's AudioFx node, when there is one.
var game_sfx: Node = null
## Every cue asked for since the screen opened, in order.
var heard: Array = []
var _players: Array = []
var _next: int = 0
var _last_hover_ms: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func count(cue: String) -> int:
	return heard.count(cue)


func forget() -> void:
	heard.clear()


## `pitch` bends the sound: the Will bar's ticks and the counters rise as they go.
func cue(id: String, pitch: float = 1.0) -> void:
	if id == "hover":
		var now: int = Time.get_ticks_msec()
		if now - _last_hover_ms < 90:
			return
		_last_hover_ms = now
	heard.append(id)
	if GAME_CUES.has(id):
		if game_sfx != null and is_instance_valid(game_sfx) and game_sfx.has_method("play_event"):
			game_sfx.play_event(GAME_CUES[id], {"pitch_mul": pitch})
		return
	if not CUES.has(id) or _players.is_empty() or DisplayServer.get_name() == "headless":
		return
	var stream: AudioStream = stream_of(id)
	if stream == null:
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	var bus: String = str(CUES[id][0])
	p.bus = bus if AudioServer.get_bus_index(bus) >= 0 else "Master"
	p.stream = stream
	p.volume_db = float(CUES[id][1])
	p.pitch_scale = clampf(pitch, 0.5, 2.0)
	p.play()


## The made sound for a cue (built once, then kept). Null for a name that is not ours.
static func stream_of(id: String) -> AudioStream:
	if _bank.has(id):
		return _bank[id]
	var samples := PackedFloat32Array()
	match id:
		"hover":
			samples = _hover()
		"click":
			samples = _click()
		"summon":
			samples = _summon()
		"swirl":
			samples = _swirl()
		"sparkle":
			samples = _sparkle()
		"impact":
			samples = _impact()
		"step":
			samples = _step()
		"count":
			samples = _count()
		"settle":
			samples = _settle()
		_:
			return null
	var wav: AudioStreamWAV = _wav(samples)
	_bank[id] = wav
	return wav


static func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var s16: int = int(round(clampf(samples[i], -1.0, 1.0) * 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	return wav


static func _blank(dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(RATE * dur))
	return out


## The same hiss every time: a test hears what a player hears.
static func _noise(n: int, seed_n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	var state: int = seed_n
	for i in n:
		state = (state * 1103515245 + 12345) & 0x7fffffff
		out[i] = float(state) / float(0x3fffffff) - 1.0
	return out


## One struck note laid into `out` from `at` seconds: a sine that dies away.
static func _ping(out: PackedFloat32Array, at: float, hz: float, amp: float, decay: float, dur: float) -> void:
	var from: int = int(at * RATE)
	var n: int = mini(int(dur * RATE), out.size() - from)
	for i in n:
		var t: float = float(i) / RATE
		out[from + i] += amp * sin(TAU * hz * t) * exp(-decay * t) * minf(1.0, t / 0.003)


static func _hover() -> PackedFloat32Array:
	var out := _blank(0.06)
	_ping(out, 0.0, 1320.0, 0.45, 60.0, 0.06)
	_ping(out, 0.0, 1980.0, 0.18, 80.0, 0.06)
	return out


## A card tapped: a dry knock and a small paper snap.
static func _click() -> PackedFloat32Array:
	var out := _blank(0.09)
	var hiss := _noise(out.size(), 7)
	for i in out.size():
		var t: float = float(i) / RATE
		out[i] = 0.5 * hiss[i] * exp(-140.0 * t)
	_ping(out, 0.0, 620.0, 0.6, 55.0, 0.09)
	_ping(out, 0.0, 1240.0, 0.25, 70.0, 0.09)
	return out


## The chest opening: a low creak of the lid and three notes climbing out of it.
static func _summon() -> PackedFloat32Array:
	var out := _blank(0.5)
	for i in int(0.22 * RATE):
		var t: float = float(i) / RATE
		var hz: float = lerpf(140.0, 210.0, t / 0.22)
		var saw: float = fmod(t * hz, 1.0) * 2.0 - 1.0
		out[i] += 0.22 * saw * sin(PI * t / 0.22)
	for k in 3:
		_ping(out, 0.12 + 0.07 * k, [523.25, 659.25, 783.99][k], 0.34, 9.0, 0.3)
	return out


## The item's build-up: a hiss that swirls faster and brighter while a note slides up.
static func _swirl() -> PackedFloat32Array:
	var dur := 0.62
	var out := _blank(dur)
	var hiss := _noise(out.size(), 31)
	var low := 0.0
	var phase := 0.0
	var wobble := 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var k: float = t / dur
		## A one-pole filter opening up makes the hiss brighten.
		var open: float = lerpf(0.03, 0.55, k * k)
		low += (hiss[i] - low) * open
		wobble += TAU * lerpf(5.0, 22.0, k) / RATE
		phase += TAU * lerpf(260.0, 1180.0, k * k) / RATE
		var swell: float = k * k * minf(1.0, (dur - t) / 0.03)
		out[i] = swell * (0.55 * low * (0.55 + 0.45 * sin(wobble)) + 0.3 * sin(phase) + 0.12 * sin(phase * 1.5))
	return out


## The item turning over: a spray of small high bells over one bright chord.
static func _sparkle() -> PackedFloat32Array:
	var out := _blank(0.7)
	for hz in [1046.5, 1318.5, 1568.0]:
		_ping(out, 0.0, hz, 0.2, 7.0, 0.7)
	var bells := [2793.8, 3520.0, 2349.3, 4186.0, 3136.0, 4698.6, 3951.1, 5274.0]
	for k in bells.size():
		_ping(out, 0.012 + 0.036 * k, float(bells[k]), 0.2 - 0.012 * k, 26.0, 0.3)
	var hiss := _noise(int(0.08 * RATE), 53)
	for i in hiss.size():
		out[i] += 0.22 * hiss[i] * exp(-70.0 * float(i) / RATE)
	return out


## The monster turning over: a heavy low hit, a crack, and a dull iron ring after it.
static func _impact() -> PackedFloat32Array:
	var out := _blank(0.6)
	var hiss := _noise(out.size(), 97)
	var phase := 0.0
	var low := 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		phase += TAU * (48.0 + 90.0 * exp(-22.0 * t)) / RATE
		low += (hiss[i] - low) * 0.25
		out[i] = 0.85 * sin(phase) * exp(-7.5 * t) + 0.5 * low * exp(-38.0 * t)
	_ping(out, 0.0, 196.0, 0.22, 9.0, 0.6)
	_ping(out, 0.0, 277.2, 0.14, 12.0, 0.6)
	return out


## The monster stepping forward: one soft, heavy footfall.
static func _step() -> PackedFloat32Array:
	var out := _blank(0.2)
	var hiss := _noise(out.size(), 11)
	var phase := 0.0
	var low := 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		phase += TAU * (62.0 + 40.0 * exp(-30.0 * t)) / RATE
		low += (hiss[i] - low) * 0.12
		out[i] = 0.7 * sin(phase) * exp(-16.0 * t) + 0.3 * low * exp(-45.0 * t)
	return out


## A counter going up by one.
static func _count() -> PackedFloat32Array:
	var out := _blank(0.12)
	_ping(out, 0.0, 1568.0, 0.5, 34.0, 0.12)
	_ping(out, 0.0, 3136.0, 0.16, 48.0, 0.12)
	return out


## A card put away: a short breath of air falling in pitch.
static func _settle() -> PackedFloat32Array:
	var dur := 0.24
	var out := _blank(dur)
	var hiss := _noise(out.size(), 71)
	var low := 0.0
	for i in out.size():
		var t: float = float(i) / RATE
		var k: float = t / dur
		low += (hiss[i] - low) * lerpf(0.5, 0.06, k)
		out[i] = 0.6 * low * sin(PI * k)
	return out
