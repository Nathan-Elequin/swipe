extends Node
## Event-driven audio: 16-voice pool, A/B music, map-driven cues. Existing play() stays valid.

const SAVE_PATH := "user://audio.json"
const GAME_SPEED := preload("res://scripts/game_speed.gd")
const KEY_BINDS := preload("res://scripts/keys/key_binds.gd")
const MAP_PATH := "res://data/sfx-map.json"
const LEGACY_UI_IDS := ["hover", "click", "click2", "select", "question", "error", "switch", "confirm", "confirm_big"]
const LOOP_FILES := ["music_combat", "music_deadly", "music_cabin", "cabin_fire_loop", "cabin_cat_purr_loop", "music", "music_intro", "music_ending", "music_station_inn", "music_station_rag", "music_station_harp", "music_verdant_hollow_loop", "music_cinder_forge_a", "music_cinder_forge_b", "music_cinder_forge_c", "music_crystal_cavern_a", "music_crystal_cavern_b", "music_crystal_cavern_c", "music_ashen_crypt_a", "music_ashen_crypt_b", "music_ashen_crypt_c", "music_shadow_abyss_a", "music_shadow_abyss_b", "music_shadow_abyss_c"]
const FORGE_BED := "cinder_forge"
const FORGE_MUTE_DB := -80.0
const FORGE_COMBAT_FADE_S := 0.33
const FORGE_BOSS_FADE_S := 1.2
const FORGE_A_BOSS_LIN := 0.5
## Applied on the Music bus under the user slider (0.8 = 20% quieter).
const MUSIC_PRE_SLIDER_LIN := 0.8
const AUDIO_LOG_CAP := 80
## Godot 4.7 AudioStreamPlayer PlaybackType: Default=0, Stream=1, Sample=2.
## GDScript in 4.7.2 does not always expose PLAYBACK_TYPE_* members; use the int.
## Web defaults to Sample, which ignores OGG loop_offset (godot#100955) and is a
## poor fit for long music beds / intro→loop / layered A+B+C seeks. Music only.
const MUSIC_PLAYBACK_TYPE_STREAM := 1

var music: AudioStreamPlayer
var master_lin: float = 1.0
var music_lin: float = 0.85
var ambience_lin: float = 0.8
var sfx_lin: float = 1.0
var ui_lin: float = 0.9
var music_state: StringName = &"boot"
var cutscene_autoplay: bool = true
## Slice 3: lethal confirm removed. Field kept so old Settings saves still load.
var death_ask: bool = false
## Slice 5 stuck helper: "" = auto (Full in tutorial, Minimal after), or full/minimal/off.
## See scripts/stuck_helper.gd.
var help_level: String = ""
## Fight speed the player picked in Settings (1, 1.5 or 2). See scripts/game_speed.gd.
var game_speed: float = 1.0
## How many times the "hold to speed up" hint has been shown (it stops after a few).
var ff_hint_shown: int = 0
## Comfort: draw the hover box for items and monsters larger. See HOVER_TEXT_LARGE_SCALE.
var hover_text_large: bool = false
## Show which key does what, on the things themselves (scripts/keys/).
var key_labels: bool = true
## Words under item pictures in the hand: "auto" (first few outings), "on" or "off".
## See scripts/item_words.gd.
var item_words: String = "auto"
## Press every Spin yourself: the wheel waits after each fight instead of Spinning by itself.
var manual_spin: bool = false
## The fight keys the player chose (Settings, Keys page). Empty means the defaults.
var fight_keys: Dictionary = {}
const HOVER_TEXT_LARGE_SCALE := 1.2
## One switch for all sound. The five sliders keep their places underneath.
var muted: bool = false
## Text size for the whole game: 0 Normal, 1 Large, 2 Larger (scripts/comfort.gd).
var text_size: int = 0
## How fast spoken lines type out: 0 Slow, 1 Normal, 2 Fast, 3 Instant.
var talk_speed: int = 1
## Whole-screen shakes. Reduce motion turns them off too.
var screen_shake: bool = true
const COMFORT := preload("res://scripts/comfort.gd")
const TEXT_SIZE := preload("res://scripts/ui/text_size.gd")
var _text_size_node = null

var _map: Dictionary = {}
var _cues: Dictionary = {}
var _cue_streams: Dictionary = {}
var _streams: Dictionary = {}
var _last_file: Dictionary = {}
## Round-robin cursor per multi-file cue (anti-repeat without pure randomness).
var _rr_index: Dictionary = {}
## How many times this cue fired recently — widens pitch on repeats.
var _cue_repeat: Dictionary = {}
var _last_fired_ms: Dictionary = {}
## On-Spin chain pitch ladder: rising semitone per combat/UI cue while open.
## Slice 7 / PR #1046 feel jitter + domino-beat rising pitch share this API.
var _spin_chain_step: int = -1
var _pool: Array[AudioStreamPlayer] = []
var _voice_meta: Array[Dictionary] = []
var _tick: AudioStreamPlayer
var _speech: AudioStreamPlayer
var _sting: AudioStreamPlayer
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _forge_b: AudioStreamPlayer
var _forge_c: AudioStreamPlayer
var _forge_b_tw: Tween
var _forge_c_tw: Tween
var _forge_a_tw: Tween
var _forge_drums: bool = false
var _forge_heat: bool = false
var _music_front: int = 0
var _loop_players: Dictionary = {}
## Per loop cue: the fade in flight, the level it is fading to, and whether it should be
## sounding. A late fade-out must never stop a loop that has since been started again.
var _loop_fades: Dictionary = {}
var _loop_leaving: Dictionary = {}
var _loop_want: Dictionary = {}
var _loop_target_db: Dictionary = {}
var _beds: Dictionary = {}
var _bed_pos: Dictionary = {}
var _current_bed: StringName = &""
## Biome dungeon bed (e.g. verdant_hollow). Combat music routes here while set.
var _dungeon_bed: StringName = &""
var _last_hover_ms: int = 0
var session_log
var _last_tick_ms: int = 0
var _unlocked: bool = false
var _duck_tw: Tween
var _xfade_tw: Tween
var _music_stop_tws: Array = []
var _lpf_tw: Tween
var _pause_duck: float = 0.0
var _between_duck: float = 0.0
var _speech_duck: float = 0.0
var _cue_duck: float = 0.0
var _speech_last_file: String = ""
var _speech_chars: int = 0
var _speech_kind: StringName = &""
var _speech_end_timer: SceneTreeTimer
var _victory_timer: SceneTreeTimer
var _prefix_bus: Dictionary = {}
var _defaults: Dictionary = {}
var _deadly_pitch: Dictionary = {}
var _wheel_ticks: Dictionary = {}
var _speech_rules: Dictionary = {}
var _music_cfg: Dictionary = {}
var audio_log: Array = []
var _watch_s: float = 0.0
var _last_logged_playing: bool = false
var _music_hold: Dictionary = {}
var _music_seq: int = 0
## Set by music_biome_dungeon; blocks cabin/station music_to until an intentional
## music_cabin / title / stop / victory handoff clears it.
var _dungeon_music_lock: bool = false


func setup() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process_input(true)
	set_process(true)
	_ensure_layout()
	_load_map()
	_load_save()
	_build_players()
	_bind_legacy()
	_load_beds()
	apply_levels()
	_apply_text_size()
	_hook_music_finished()
	_hook_web_audio()
	log_audio("setup", "boot")


func _ensure_layout() -> void:
	for n in ["Music", "Stings", "Ambience", "SFX", "UI"]:
		_ensure_bus(str(n))
	_ensure_master_limiter()
	_ensure_music_duck()
	_ensure_ambience_lpf()
	_ensure_sfx_compressor()


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	var idx: int = AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func _bus_has_effect(bus_name: String, script_class: String) -> bool:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return false
	for i in AudioServer.get_bus_effect_count(idx):
		var fx := AudioServer.get_bus_effect(idx, i)
		if fx != null and fx.get_class() == script_class:
			return true
	return false


func _ensure_master_limiter() -> void:
	if _bus_has_effect("Master", "AudioEffectHardLimiter"):
		return
	var idx: int = AudioServer.get_bus_index("Master")
	if idx < 0:
		return
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -1.0
	lim.pre_gain_db = 0.0
	lim.release = 0.1
	AudioServer.add_bus_effect(idx, lim, 0)


func _ensure_music_duck() -> void:
	if _bus_has_effect("Music", "AudioEffectAmplify"):
		return
	var idx: int = AudioServer.get_bus_index("Music")
	if idx < 0:
		return
	var amp := AudioEffectAmplify.new()
	amp.resource_name = "Duck"
	amp.volume_db = 0.0
	AudioServer.add_bus_effect(idx, amp, 0)


func _ensure_ambience_lpf() -> void:
	if _bus_has_effect("Ambience", "AudioEffectLowPassFilter"):
		return
	var idx: int = AudioServer.get_bus_index("Ambience")
	if idx < 0:
		return
	var lpf := AudioEffectLowPassFilter.new()
	lpf.cutoff_hz = 20000.0
	AudioServer.add_bus_effect(idx, lpf, 0)


func _ensure_sfx_compressor() -> void:
	if _bus_has_effect("SFX", "AudioEffectCompressor"):
		return
	var idx: int = AudioServer.get_bus_index("SFX")
	if idx < 0:
		return
	var comp := AudioEffectCompressor.new()
	comp.threshold = -14.0
	comp.ratio = 3.0
	comp.attack_us = 5000.0
	comp.release_ms = 120.0
	comp.gain = 0.0
	AudioServer.add_bus_effect(idx, comp, 0)


func _load_map() -> void:
	if not FileAccess.file_exists(MAP_PATH):
		push_warning("AudioFx: missing %s" % MAP_PATH)
		return
	var f := FileAccess.open(MAP_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("AudioFx: sfx-map.json is not a dictionary")
		return
	_map = parsed
	_cues = _map.get("cues", {})
	_prefix_bus = _map.get("prefix_bus", {})
	_defaults = _map.get("defaults", {"bus": "SFX", "db": -8, "pitch": [0.97, 1.03], "cooldown_ms": 0, "max_voices": 4, "priority": 1})
	_deadly_pitch = _map.get("deadly_sting_pitch", {})
	_wheel_ticks = _map.get("wheel_ticks", {})
	_speech_rules = _map.get("speech", {})
	_music_cfg = _map.get("music", {})
	var prefix: String = str(_map.get("path_prefix", "res://assets/audio/"))
	for cue_id in _cues.keys():
		var cue: Dictionary = _cues[cue_id]
		if typeof(cue) != TYPE_DICTIONARY:
			continue
		var arr: Array[AudioStream] = []
		for name in cue.get("files", []):
			var stem: String = str(name)
			var stream := _load_named(prefix, stem)
			if stream == null:
				push_warning("AudioFx: missing file for cue %s (%s)" % [str(cue_id), stem])
				continue
			_maybe_loop(stream, stem, bool(cue.get("loop", false)))
			arr.append(stream)
		## Whole res:// paths, for a sound kept outside the shared audio folder (the
		## redesigned monsters' own cut-in sounds). A path that does not load is skipped
		## quietly: the caller checks has_cue_streams and uses its older cue instead.
		for raw in cue.get("paths", []):
			var path_stream := _load_stream(str(raw))
			if path_stream == null:
				continue
			_maybe_loop(path_stream, str(raw).get_file().get_basename(), bool(cue.get("loop", false)))
			arr.append(path_stream)
		## Procedural steel-pan ping bank (Caribbean pentatonic) when mapped with synth.
		if arr.is_empty() and str(cue.get("synth", "")) == "steel_pan":
			arr = _steel_pan_streams()
		if arr.is_empty() and str(cue.get("synth", "")) == "homunculus_fuse":
			arr = _homunculus_fuse_streams()
		if arr.is_empty() and str(cue.get("synth", "")) == "rubber_bounce":
			arr = _rubber_bounce_streams()
		if arr.is_empty() and str(cue.get("synth", "")) == "comic_bleep":
			arr = _comic_bleep_streams()
		if arr.is_empty() and str(cue.get("synth", "")) == "coin_clink":
			arr = _coin_clink_streams()
		if arr.is_empty() and str(cue.get("synth", "")) == "blood_vault_deposit":
			arr = _blood_vault_deposit_streams()
		if arr.is_empty() and str(cue.get("synth", "")) == "blood_vault_slam":
			arr = _blood_vault_slam_streams()
		_cue_streams[str(cue_id)] = arr


## True when the cue is in the map and at least one of its sounds loaded.
func has_cue_streams(cue_id: StringName) -> bool:
	var streams: Variant = _cue_streams.get(String(cue_id), [])
	return typeof(streams) == TYPE_ARRAY and not (streams as Array).is_empty()


func _load_named(prefix: String, stem: String) -> AudioStream:
	var ogg: String = prefix + stem + ".ogg"
	var wav: String = prefix + stem + ".wav"
	if ResourceLoader.exists(ogg):
		return _load_stream(ogg)
	if ResourceLoader.exists(wav):
		return _load_stream(wav)
	return null


## Pleasant major / pentatonic steel-pan pitches (C5 D5 E5 G5 A5 + C6).
const STEEL_PAN_HZ := [523.25, 587.33, 659.25, 783.99, 880.00, 1046.50]


func _steel_pan_streams() -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for hz in STEEL_PAN_HZ:
		var stream: AudioStream = _make_steel_pan_ping(float(hz))
		if stream != null:
			out.append(stream)
	return out


## Metallic Caribbean ping: inharmonic partials + fast exponential decay (CC0 procedural).
func _make_steel_pan_ping(hz: float, dur: float = 0.42) -> AudioStream:
	var rate: int = 22050
	var n: int = int(rate * dur)
	if n <= 0:
		return null
	var data := PackedByteArray()
	data.resize(n * 2)
	var partials: Array = [
		{"m": 1.0, "a": 1.0, "d": 9.0},
		{"m": 2.76, "a": 0.48, "d": 14.0},
		{"m": 5.4, "a": 0.22, "d": 20.0},
		{"m": 8.9, "a": 0.10, "d": 28.0},
	]
	for i in n:
		var t: float = float(i) / float(rate)
		var sample: float = 0.0
		for p in partials:
			var m: float = float(p["m"])
			var a: float = float(p["a"])
			var d: float = float(p["d"])
			sample += a * sin(TAU * hz * m * t) * exp(-d * t)
		## Soft attack so the strike is not a click.
		var attack: float = clampf(t / 0.004, 0.0, 1.0)
		sample *= attack * 0.55
		sample = clampf(sample, -1.0, 1.0)
		var s16: int = int(round(sample * 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _maybe_loop(stream: AudioStream, stem: String, cue_loop: bool) -> void:
	if stream is AudioStreamOggVorbis and (cue_loop or stem in LOOP_FILES):
		(stream as AudioStreamOggVorbis).loop = true


func _build_players() -> void:
	var pool_n: int = int(_map.get("voice_pool", {}).get("sfx_players", 16))
	for _n in range(pool_n):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(p)
		_pool.append(p)
		_voice_meta.append({"cue_id": "", "priority": 0, "started_ms": 0})
	_tick = AudioStreamPlayer.new()
	_tick.bus = "UI"
	_tick.max_polyphony = int(_map.get("voice_pool", {}).get("tick_player_polyphony", 3))
	_tick.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_tick)
	_speech = AudioStreamPlayer.new()
	_speech.bus = "UI"
	_speech.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_speech)
	_sting = AudioStreamPlayer.new()
	_sting.bus = "Stings"
	_sting.max_polyphony = 2
	_sting.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_sting)
	_music_a = AudioStreamPlayer.new()
	_music_a.name = "MusicA"
	_music_a.bus = "Music"
	_music_a.process_mode = Node.PROCESS_MODE_ALWAYS
	_force_music_stream_playback(_music_a)
	add_child(_music_a)
	_music_b = AudioStreamPlayer.new()
	_music_b.name = "MusicB"
	_music_b.bus = "Music"
	_music_b.process_mode = Node.PROCESS_MODE_ALWAYS
	_force_music_stream_playback(_music_b)
	add_child(_music_b)
	_forge_b = AudioStreamPlayer.new()
	_forge_b.name = "MusicForgeB"
	_forge_b.bus = "Music"
	_forge_b.process_mode = Node.PROCESS_MODE_ALWAYS
	_force_music_stream_playback(_forge_b)
	add_child(_forge_b)
	_forge_c = AudioStreamPlayer.new()
	_forge_c.name = "MusicForgeC"
	_forge_c.bus = "Music"
	_forge_c.process_mode = Node.PROCESS_MODE_ALWAYS
	_force_music_stream_playback(_forge_c)
	add_child(_forge_c)
	music = _music_a
	## amb.will_hall: the Will Hall's quiet room tone (cabin slice 1).
	for cue_id in ["amb.fire", "amb.cat_purr", "amb.radio_static", "amb.will_hall", "amb.magneton_pull"]:
		var lp := AudioStreamPlayer.new()
		lp.bus = "Ambience"
		lp.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(lp)
		_loop_players[cue_id] = lp


## Force Stream playback on Music-bus players so web uses the same loop_offset /
## seek path as desktop. Do not call for SFX / UI / Stings / Ambience pools.
func _force_music_stream_playback(p: AudioStreamPlayer) -> void:
	if p == null:
		return
	p.set_playback_type(MUSIC_PLAYBACK_TYPE_STREAM)


## Snapshot for selftests: music players must be Stream; SFX pool stays Default.
func music_playback_types() -> Dictionary:
	var sfx0: int = -1
	if not _pool.is_empty() and _pool[0] != null:
		sfx0 = int(_pool[0].playback_type)
	return {
		"MusicA": int(_music_a.playback_type) if _music_a != null else -1,
		"MusicB": int(_music_b.playback_type) if _music_b != null else -1,
		"MusicForgeB": int(_forge_b.playback_type) if _forge_b != null else -1,
		"MusicForgeC": int(_forge_c.playback_type) if _forge_c != null else -1,
		"Sfx0": sfx0,
	}


## Bed loop flags after _load_beds (map + OGG). For web-loop selftests.
func bed_loop_snapshot(bed_id: String) -> Dictionary:
	if not _beds.has(bed_id):
		return {}
	var spec: Dictionary = _beds[bed_id]
	var out: Dictionary = {
		"loop": bool(spec.get("loop", false)),
		"loop_offset": float(spec.get("loop_offset", 0.0)),
		"file": str(spec.get("file", "")),
	}
	var stream: Variant = spec.get("stream", null)
	if stream is AudioStreamOggVorbis:
		var ogg := stream as AudioStreamOggVorbis
		out["stream_loop"] = ogg.loop
		out["stream_loop_offset"] = ogg.loop_offset
	return out


func _bind_legacy() -> void:
	_bind("click", "res://assets/audio/click.wav")
	_bind("click2", "res://assets/audio/click2.wav")
	_bind("hover", "res://assets/audio/hover.wav")
	_bind("select", "res://assets/audio/select.wav")
	_bind("confirm", "res://assets/audio/confirm.wav")
	_bind("confirm_big", "res://assets/audio/confirm_big.wav")
	_bind("error", "res://assets/audio/error.wav")
	_bind("error_big", "res://assets/audio/error_big.wav")
	_bind("drop", "res://assets/audio/drop.wav")
	_bind("open", "res://assets/audio/open.wav")
	_bind("whoosh", "res://assets/audio/whoosh.wav")
	_bind("land", "res://assets/audio/land.wav")
	_bind("switch", "res://assets/audio/switch.wav")
	_bind("scratch", "res://assets/audio/scratch.wav")
	_bind("pluck", "res://assets/audio/pluck.wav")
	_bind("bong", "res://assets/audio/bong.wav")
	_bind("question", "res://assets/audio/question.wav")
	_bind("glass", "res://assets/audio/glass.wav")
	_bind("bleed", "res://assets/audio/bleed.wav")
	_bind("hit", "res://assets/audio/hit.ogg")
	_bind("chop", "res://assets/audio/chop.ogg")
	_bind("block", "res://assets/audio/block.ogg")
	_bind("block_heavy", "res://assets/audio/block_heavy.ogg")
	_bind("draw", "res://assets/audio/draw.ogg")
	_bind("cloth", "res://assets/audio/cloth.ogg")
	_bind("door_open", "res://assets/audio/door_open.ogg")
	_bind("door_close", "res://assets/audio/door_close.ogg")
	_bind("door_slam", "res://assets/audio/door_slam.ogg")
	_bind("metal_latch", "res://assets/audio/metal_latch.ogg")
	_bind("creak", "res://assets/audio/creak.ogg")
	_bind("book", "res://assets/audio/book.ogg")


func _load_beds() -> void:
	var beds: Dictionary = _music_cfg.get("beds", {})
	var prefix: String = str(_map.get("path_prefix", "res://assets/audio/"))
	for bed_id in beds.keys():
		if str(bed_id).begins_with("_"):
			continue
		var spec: Dictionary = beds[bed_id]
		var stream := _load_named(prefix, str(spec.get("file", "")))
		if stream == null:
			push_warning("AudioFx: missing music bed %s" % str(bed_id))
			continue
		var do_loop: bool = bool(spec.get("loop", true))
		_maybe_loop(stream, str(spec.get("file", "")), do_loop)
		if stream is AudioStreamOggVorbis and not do_loop:
			(stream as AudioStreamOggVorbis).loop = false
		# Belt-and-suspenders: map loop_offset wins over a reimport that zeros it.
		if stream is AudioStreamOggVorbis and spec.has("loop_offset"):
			(stream as AudioStreamOggVorbis).loop_offset = float(spec.get("loop_offset", 0.0))
		_beds[str(bed_id)] = {
			"stream": stream,
			"gain_db": float(spec.get("gain_db", 0.0)),
			"resume": bool(spec.get("resume_position", false)),
			"file": str(spec.get("file", "")),
			"next": str(spec.get("next", "")),
			"loop": do_loop,
		}
		if spec.has("loop_offset"):
			_beds[str(bed_id)]["loop_offset"] = float(spec.get("loop_offset", 0.0))
	# Boot stream is always the cave drip. Dungeon Quest (`title_theme`) starts
	# only when the framed title / playtest hub is actually shown.
	var boot_id: String = "title" if _beds.has("title") else ""
	if boot_id != "" and _beds.has(boot_id):
		_music_a.stream = _beds[boot_id]["stream"]
		_music_a.volume_db = float(_beds[boot_id]["gain_db"])
		music = _music_a
		_current_bed = StringName(boot_id)


func _bind(id: String, path: String) -> void:
	var s: AudioStream = _load_stream(path)
	if s != null:
		_streams[id] = s


func _load_stream(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path) as AudioStream
	return null


func set_session_log(log) -> void:
	session_log = log


func play(id: String, db: float = -6.0, pitch: float = 1.0) -> void:
	if session_log:
		session_log.push("audio", "start %s" % id)
	if not _streams.has(id) or _pool.is_empty():
		return
	var p := _acquire_voice(&"legacy", 1, 8)
	if p == null:
		return
	p.stream = _streams[id]
	p.bus = _legacy_bus(id)
	p.volume_db = db
	p.pitch_scale = clampf(pitch, 0.7, 1.4)
	p.play()


func _legacy_bus(id: String) -> String:
	if id in LEGACY_UI_IDS:
		return "UI"
	for prefix in _prefix_bus.keys():
		if id.begins_with(str(prefix)):
			return str(_prefix_bus[prefix])
	return "SFX"


func hover() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _last_hover_ms < 90:
		return
	_last_hover_ms = now
	play("hover", -18.0, 1.05)


func play_event(cue_id: StringName, ctx: Dictionary = {}) -> void:
	if session_log:
		session_log.push("audio", "start %s" % String(cue_id))
	_play_event_inner(cue_id, ctx, 0)


func _sfx_watch_prefix(id: String) -> bool:
	return id.begins_with("mon.ability.") or id.begins_with("item.use.")


func _sfx_watch_print(id: String, kind: String = "play") -> void:
	## Editor / debug only — prove ability & item activate oneshots in Output.
	if not _sfx_watch_prefix(id):
		return
	if not (OS.is_debug_build() or Engine.is_editor_hint()):
		return
	if kind == "play":
		print("[sfx] play %s" % id)
	else:
		print("[sfx] miss %s (%s)" % [id, kind])


func _play_event_inner(cue_id: StringName, ctx: Dictionary, depth: int) -> void:
	if depth > 4:
		return
	var id: String = String(cue_id)
	if id == "" or not _cues.has(id):
		if id != "":
			_sfx_watch_print(id, "no_cue")
		return
	var delay_ms: float = float(ctx.get("delay_ms", 0))
	if delay_ms > 0.0:
		var delayed: Dictionary = ctx.duplicate()
		delayed["delay_ms"] = 0
		_after_ms(delay_ms, func() -> void: _play_event_inner(cue_id, delayed, depth))
		return
	var cue: Dictionary = _cues[id]
	var now: int = Time.get_ticks_msec()
	var cooldown: int = int(cue.get("cooldown_ms", _defaults.get("cooldown_ms", 0)))
	if cooldown > 0 and now - int(_last_fired_ms.get(id, -999999)) < cooldown:
		return
	_last_fired_ms[id] = now
	var files: Array = _cue_streams.get(id, [])
	if not files.is_empty():
		_play_cue_voice(id, cue, ctx, files)
	elif _sfx_watch_prefix(id):
		_sfx_watch_print(id, "empty_streams")
	var layers: Array = cue.get("layers", [])
	for layer in layers:
		if typeof(layer) != TYPE_DICTIONARY:
			continue
		var layer_ctx: Dictionary = ctx.duplicate()
		layer_ctx["db_offset"] = float(ctx.get("db_offset", 0.0)) + float(layer.get("db_offset", 0.0))
		layer_ctx["delay_ms"] = float(layer.get("delay_ms", 0))
		_play_event_inner(StringName(str(layer.get("cue", ""))), layer_ctx, depth + 1)
	var repeat: Variant = cue.get("repeat", null)
	if typeof(repeat) == TYPE_DICTIONARY and not bool(ctx.get("_from_repeat", false)):
		var count: int = int(repeat.get("count", 0))
		var interval: float = float(repeat.get("interval_ms", 0))
		for n in range(1, count):
			var rctx: Dictionary = ctx.duplicate()
			rctx["delay_ms"] = interval * float(n)
			rctx["_from_repeat"] = true
			_play_event_inner(cue_id, rctx, depth + 1)
	if not bool(ctx.get("_from_repeat", false)):
		## clear_parade passes skip_duck so soft-A sting.clear stays audible under
		## victory music without the cue's duck_music dipping the bed.
		if not bool(ctx.get("skip_duck", false)):
			_apply_cue_duck(cue)
		_apply_cue_music(id, str(cue.get("music", "")))
		var loop_id: String = str(cue.get("loop_start", ""))
		if loop_id != "":
			loop_start(StringName(loop_id), 1.5)


func _play_cue_voice(id: String, cue: Dictionary, ctx: Dictionary, files: Array) -> void:
	if bool(cue.get("loop", false)) and _loop_players.has(id):
		loop_start(StringName(id), 0.15)
		return
	var stream: AudioStream = _pick_stream(id, files)
	if stream == null:
		_sfx_watch_print(id, "null_stream")
		return
	var bus: String = str(ctx.get("bus", cue.get("bus", _defaults.get("bus", "SFX"))))
	var db: float = float(cue.get("db", _defaults.get("db", -8))) + float(ctx.get("db_offset", 0.0))
	var feel: bool = _allows_feel_jitter(id, bus, cue)
	if feel and not bool(ctx.get("skip_db_jitter", false)):
		## ±1.2 dB soft variety; stay under the Master hard limiter ceiling.
		db = minf(db + randf_range(-1.2, 1.2), -1.5)
	var repeats: int = int(_cue_repeat.get(id, 0))
	var pitch: float = _cue_pitch(cue, repeats if feel else 0) * float(ctx.get("pitch_mul", 1.0))
	if feel and _spin_chain_step >= 0 and not bool(ctx.get("skip_chain_pitch", false)):
		## Rising semitone on chained On-Spin triggers (2^(n/12)). Domino-beat / Slice 7.
		pitch *= pow(2.0, float(mini(_spin_chain_step, 12)) / 12.0)
		_spin_chain_step += 1
	pitch = clampf(pitch, 0.5, 2.0)
	var prio: int = int(cue.get("priority", _defaults.get("priority", 1)))
	var max_v: int = int(cue.get("max_voices", _defaults.get("max_voices", 4)))
	var player: AudioStreamPlayer
	if bus == "Stings":
		player = _sting
	else:
		player = _acquire_voice(StringName(id), prio, max_v)
	if player == null:
		_sfx_watch_print(id, "no_voice")
		return
	player.stream = stream
	player.bus = bus
	player.volume_db = db
	player.pitch_scale = pitch
	player.play()
	if feel:
		_cue_repeat[id] = mini(repeats + 1, 8)
	_sfx_watch_print(id, "play")


## Percussive / UI / combat only — never music beds, voices, or melodic board chimes.
func _allows_feel_jitter(id: String, bus: String, cue: Dictionary) -> bool:
	if bool(cue.get("loop", false)):
		return false
	if bus in ["Music", "Ambience", "Stings"]:
		return false
	if id.begins_with("music.") or id.begins_with("amb.") or id.begins_with("speech."):
		return false
	if id.begins_with("board.light_chime") or id.begins_with("board.complete_chime"):
		return false
	if id.begins_with("sting."):
		return false
	return bus == "SFX" or bus == "UI"


## Open an On-Spin chain so successive combat/UI cues climb a semitone each.
func spin_chain_begin() -> void:
	_spin_chain_step = 0


func spin_chain_end() -> void:
	_spin_chain_step = -1


func spin_chain_open() -> bool:
	return _spin_chain_step >= 0


func _pick_stream(id: String, files: Array) -> AudioStream:
	if files.is_empty():
		return null
	if files.size() == 1:
		return files[0]
	## Round-robin with last-file skip so the same file never plays twice in a row
	## when there are 2+ variants.
	var n: int = files.size()
	var start: int = int(_rr_index.get(id, 0)) % n
	var chosen: AudioStream = files[start]
	var last: AudioStream = _last_file.get(id, null)
	if chosen == last and n > 1:
		start = (start + 1) % n
		chosen = files[start]
	_rr_index[id] = (start + 1) % n
	_last_file[id] = chosen
	return chosen


func _cue_pitch(cue: Dictionary, repeats: int = 0) -> float:
	var p: Variant = cue.get("pitch", _defaults.get("pitch", [0.97, 1.03]))
	if typeof(p) == TYPE_ARRAY and p.size() >= 2:
		var lo: float = float(p[0])
		var hi: float = float(p[1])
		## Wider pitch variance when the same combat/UI cue repeats in a burst.
		if repeats > 0:
			var widen: float = minf(0.04 * float(repeats), 0.12)
			lo = maxf(0.5, lo - widen)
			hi = minf(2.0, hi + widen)
		return randf_range(lo, hi)
	return 1.0


func _acquire_voice(cue_id: StringName, priority: int, max_voices: int) -> AudioStreamPlayer:
	var now: int = Time.get_ticks_msec()
	var same: Array[int] = []
	var free: Array[int] = []
	var stealable: Array[int] = []
	for i in _pool.size():
		var p: AudioStreamPlayer = _pool[i]
		var meta: Dictionary = _voice_meta[i]
		if not p.playing:
			free.append(i)
		elif str(meta.get("cue_id", "")) == String(cue_id):
			same.append(i)
		elif int(meta.get("priority", 0)) <= priority:
			stealable.append(i)
	var pick: int = -1
	if same.size() >= max_voices:
		pick = _oldest_index(same)
	elif not free.is_empty():
		pick = free[0]
	elif not stealable.is_empty():
		pick = _oldest_index(stealable)
	if pick < 0:
		return null
	_voice_meta[pick] = {"cue_id": String(cue_id), "priority": priority, "started_ms": now}
	return _pool[pick]


func _oldest_index(idxs: Array[int]) -> int:
	var best: int = idxs[0]
	var oldest: int = int(_voice_meta[best].get("started_ms", 0))
	for i in idxs:
		var t: int = int(_voice_meta[i].get("started_ms", 0))
		if t < oldest:
			oldest = t
			best = i
	return best


func resolve(event: StringName, ctx: Dictionary) -> StringName:
	var ev: String = String(event)
	var lookup: Dictionary = _map.get("lookup", {})
	var chain: Array = _map.get("fallback_chain", [])
	for key in chain:
		var dim: String = str(key)
		var table: Dictionary = lookup.get(dim, {})
		if dim == "default":
			if table.has(ev):
				return StringName(str(table[ev]))
			continue
		if not ctx.has(dim):
			continue
		var ctx_val: String = str(ctx[dim])
		var entry: Variant = _lookup_entry(table, dim, ctx_val)
		if typeof(entry) == TYPE_DICTIONARY:
			var hit: String = _entry_event(entry, ev, ctx)
			if hit != "":
				return StringName(hit)
		if table.has(ev) and typeof(table[ev]) == TYPE_DICTIONARY:
			var by_val: Dictionary = table[ev]
			if by_val.has(ctx_val):
				return StringName(str(by_val[ctx_val]))
	return StringName(ev)


func _lookup_entry(table: Dictionary, dim: String, ctx_val: String) -> Variant:
	if table.has(ctx_val) and typeof(table[ctx_val]) == TYPE_DICTIONARY:
		return table[ctx_val]
	if dim == "ops_kind":
		for k in table.keys():
			var ks: String = str(k)
			if ks.ends_with("*"):
				var prefix: String = ks.substr(0, ks.length() - 1)
				if ctx_val.begins_with(prefix) and typeof(table[k]) == TYPE_DICTIONARY:
					return table[k]
	return null


func _entry_event(entry: Dictionary, ev: String, ctx: Dictionary) -> String:
	if ev == "hit" and entry.has("hit_heavy") and float(ctx.get("dmg", 0)) >= float(entry.get("heavy_threshold", 999)):
		return str(entry["hit_heavy"])
	if ev == "gain" and entry.has("gain_big") and float(ctx.get("n", ctx.get("amount", 0))) >= float(entry.get("big_threshold", 999)):
		return str(entry["gain_big"])
	if entry.has(ev) and typeof(entry[ev]) == TYPE_STRING:
		return str(entry[ev])
	return ""


func tier_of(monster: Dictionary) -> int:
	var t: int = int(monster.get("pack_tier", 0))
	if t < 1:
		t = int(monster.get("tier", 0))
	return maxi(1, t)


func deadly_pitch(monster_id: String) -> float:
	if _deadly_pitch.has(monster_id):
		return float(_deadly_pitch[monster_id])
	return 1.0


func play_tick(speed01: float) -> void:
	var now: int = Time.get_ticks_msec()
	var min_ms: int = int(_wheel_ticks.get("min_interval_ms", 35))
	if now - _last_tick_ms < min_ms:
		return
	_last_tick_ms = now
	var cue_id: String = str(_wheel_ticks.get("cue", "wheel.tick"))
	var files: Array = _cue_streams.get(cue_id, [])
	if files.is_empty() or _tick == null:
		return
	var t: float = clampf(speed01, 0.0, 1.0)
	var pr: Array = _wheel_ticks.get("pitch_from_speed", [0.92, 1.12])
	var dr: Array = _wheel_ticks.get("db_from_speed", [-18, -12])
	_tick.stream = _pick_stream(cue_id, files)
	_tick.bus = "UI"
	_tick.pitch_scale = clampf(lerpf(float(pr[0]), float(pr[1]), t) * randf_range(0.96, 1.04), 0.5, 2.0)
	_tick.volume_db = lerpf(float(dr[0]), float(dr[1]), t)
	_tick.play()


func speak(kind: StringName, text: String, ctx: Dictionary = {}) -> void:
	_speech_kind = kind
	_speech_chars = 0
	var rules: Dictionary = _speech_rules.get(String(kind), {})
	if rules.is_empty():
		return
	_set_speech_duck(float(rules.get("duck_music_db", -3.0)))
	var burst: Array = rules.get("burst_if_no_typewriter", [3, 5])
	var lo: int = int(burst[0])
	var hi: int = int(burst[1]) if burst.size() > 1 else lo
	var n: int = clampi(lo + int(floor(float(text.length()) / 18.0)), lo, hi)
	var iv: Array = rules.get("burst_interval_ms", [70, 110])
	for i in range(n):
		var wait: float = 0.0 if i == 0 else randf_range(float(iv[0]), float(iv[1])) * float(i)
		var last: bool = i == n - 1
		_after_ms(wait, func() -> void: _blip(kind, text, ctx, last))
	_after_ms(float(n) * 140.0 + 200.0, func() -> void: _set_speech_duck(0.0))


func speak_progress(kind: StringName, visible_chars: int, text: String = "", ctx: Dictionary = {}) -> void:
	var rules: Dictionary = _speech_rules.get(String(kind), {})
	if rules.is_empty():
		return
	var step: int = int(rules.get("chars_per_blip", 3))
	if visible_chars < _speech_chars + step:
		return
	_speech_chars = visible_chars
	_set_speech_duck(float(rules.get("duck_music_db", -3.0)))
	var last: bool = text != "" and visible_chars >= text.length()
	_blip(kind, text, ctx, last)
	if last:
		_after_ms(250.0, func() -> void: _set_speech_duck(0.0))


func _blip(kind: StringName, text: String, ctx: Dictionary, last: bool) -> void:
	var rules: Dictionary = _speech_rules.get(String(kind), {})
	var cue_id: String = str(rules.get("cue", "speech.nib"))
	var files: Array = _cue_streams.get(cue_id, [])
	if files.is_empty() or _speech == null:
		return
	var stream: AudioStream = _pick_stream(cue_id, files)
	if stream == _speech.stream and files.size() > 1:
		stream = _pick_stream(cue_id, files)
	var cue: Dictionary = _cues.get(cue_id, {})
	var db: float = float(cue.get("db", -14))
	var pitch: float = _cue_pitch(cue)
	if String(kind) == "nib":
		pitch *= 1.0
	else:
		var by_t: Dictionary = rules.get("pitch_by_tier", {})
		var t: String = str(int(ctx.get("tier", 2)))
		pitch *= float(by_t.get(t, 1.0))
		if str(ctx.get("monster_id", "")) == "cowardly_king":
			pitch *= 1.3
	if last and text.ends_with("?"):
		pitch *= 1.15
	if last and text.ends_with("!"):
		db += 2.0
	_speech.stream = stream
	_speech.bus = "UI"
	_speech.volume_db = db
	_speech.pitch_scale = clampf(pitch, 0.5, 2.0)
	_speech.play()


func _set_speech_duck(db: float) -> void:
	_speech_duck = db
	_mix_duck(0.05)


func loop_start(cue_id: StringName, fade_s: float, db_override: float = INF) -> void:
	var id: String = String(cue_id)
	var player: AudioStreamPlayer = _loop_players.get(id, null)
	if player == null:
		return
	var files: Array = _cue_streams.get(id, [])
	if files.is_empty():
		return
	var cue: Dictionary = _cues.get(id, {})
	var stream: AudioStream = files[0]
	_maybe_loop(stream, "", true)
	player.stream = stream
	player.bus = str(cue.get("bus", "Ambience"))
	player.pitch_scale = 1.0
	var target: float = float(cue.get("db", -10))
	if db_override != INF:
		target = db_override
	_loop_want[id] = true
	_loop_target_db[id] = target
	if not player.playing:
		player.volume_db = -40.0
		player.play()
	_loop_leaving[id] = false
	_loop_fade(id, player, target + _loop_pause_db(id), fade_s, false)


func loop_stop(cue_id: StringName, fade_s: float = 0.4) -> void:
	stop_cue_voices(cue_id)
	var id: String = String(cue_id)
	_loop_want[id] = false
	var player: AudioStreamPlayer = _loop_players.get(id, null)
	if player == null or not player.playing:
		return
	_loop_leaving[id] = true
	_loop_fade(id, player, -40.0, fade_s, true)


## True from loop_start until loop_stop, whatever the fade is doing.
func loop_wanted(cue_id: StringName) -> bool:
	return bool(_loop_want.get(String(cue_id), false))


## One fade per loop at a time. A fade-out that is still running when the loop is asked
## for again (walking out of a room and straight back in) must not reach its stop().
func _loop_fade(id: String, player: AudioStreamPlayer, to_db: float, fade_s: float, then_stop: bool) -> void:
	var old: Variant = _loop_fades.get(id, null)
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(player, "volume_db", to_db, maxf(fade_s, 0.01))
	if then_stop:
		tw.tween_callback(player.stop)
	_loop_fades[id] = tw


## Extra dip for a loop while the pause menu is open (the cue's pause_duck_db).
func _loop_pause_db(id: String) -> float:
	if _pause_duck >= 0.0:
		return 0.0
	var cue: Variant = _cues.get(id, {})
	if typeof(cue) != TYPE_DICTIONARY:
		return 0.0
	return minf(0.0, float((cue as Dictionary).get("pause_duck_db", 0.0)))


func _loops_on_pause(fade_s: float) -> void:
	for raw in _loop_players.keys():
		var id: String = str(raw)
		if not bool(_loop_want.get(id, false)):
			continue
		var cue: Variant = _cues.get(id, {})
		if typeof(cue) != TYPE_DICTIONARY or not (cue as Dictionary).has("pause_duck_db"):
			continue
		var player: AudioStreamPlayer = _loop_players[raw]
		if player == null or not player.playing:
			continue
		_loop_fade(id, player, float(_loop_target_db.get(id, -10.0)) + _loop_pause_db(id), fade_s, false)


## True while a loop is playing and not on its way out (self-tests and room ambience).
func loop_is_on(cue_id: StringName) -> bool:
	var player: AudioStreamPlayer = _loop_players.get(String(cue_id), null)
	return player != null and player.playing and not bool(_loop_leaving.get(String(cue_id), false))


func loop_stop_all(fade_s: float) -> void:
	for id in _loop_players.keys():
		loop_stop(StringName(str(id)), fade_s)


func stop_cue_voices(cue_id: StringName) -> void:
	if session_log:
		session_log.push("audio", "stop %s" % String(cue_id))
	var id: String = String(cue_id)
	for i in _pool.size():
		if str(_voice_meta[i].get("cue_id", "")) != id:
			continue
		_pool[i].stop()
		_voice_meta[i] = {"cue_id": "", "priority": 0, "started_ms": 0}


func music_to(bed: StringName, fade_s: float) -> void:
	var id: String = String(bed)
	if id in ["combat", "title", "title_theme", "deadly", "intro", "verdant_hollow", "verdant_hollow_intro", "verdant_hollow_victory", "cinder_forge", "cinder_forge_victory", "crystal_cavern", "ashen_crypt", "shadow_abyss", "shadow_abyss_victory"] or id.ends_with("_victory"):
		loop_stop(&"amb.radio_static", 0.25)
	# Leaving the dungeon for cabin / title / radio stations drops the biome bed.
	# Refuse cabin/station while the delve lock is on — cabin `_play_station`
	# and radio can fire after map→biome has already taken the Music bus.
	# Intentional `music_cabin()` clears the lock first.
	if (id == "cabin" or id.begins_with("station_")) and _dungeon_music_lock and music != null and music.playing:
		log_audio("skip", "music_to_cabin_during_dungeon", {"bed": id, "keep": String(_current_bed)})
		return
	if id == "cabin" or id == "title" or id == "title_theme" or id == "intro" or id == "ending" or id.begins_with("station_"):
		_dungeon_music_lock = false
		_dungeon_bed = &""
		_stop_forge_layers(0.4)
	if not _beds.has(id):
		log_audio("skip", "missing_bed", {"bed": id})
		return
	if _current_bed == bed and music != null and music.playing:
		return
	log_audio("start", "music_to", {"bed": id, "fade": fade_s})
	var out_gain: float = 0.0
	if _current_bed != &"" and _beds.has(String(_current_bed)):
		var old_spec: Dictionary = _beds[String(_current_bed)]
		out_gain = float(old_spec.get("gain_db", 0.0))
		if bool(old_spec.get("resume", false)) and music != null:
			_bed_pos[String(_current_bed)] = music.get_playback_position()
	var incoming: AudioStreamPlayer = _music_b if _music_front == 0 else _music_a
	var outgoing: AudioStreamPlayer = _music_a if _music_front == 0 else _music_b
	var spec: Dictionary = _beds[id]
	incoming.stream = spec["stream"]
	incoming.bus = "Music"
	var gain: float = float(spec["gain_db"])
	var start_pos: float = 0.0
	if bool(spec.get("resume", false)):
		start_pos = float(_bed_pos.get(id, 0.0))
	_music_front = 1 - _music_front
	music = incoming
	_current_bed = bed
	_kill_music_stop_tweens()
	if _xfade_tw != null:
		_xfade_tw.kill()
	# fade_s <= 0: hard cut (intro → loop handoff).
	if fade_s <= 0.0:
		incoming.volume_db = gain
		incoming.play(start_pos)
		if outgoing != incoming:
			outgoing.stop()
		_bind_forge_layers(id, start_pos)
		return
	incoming.volume_db = -80.0
	incoming.play(start_pos)
	_bind_forge_layers(id, start_pos)
	var dur: float = maxf(fade_s, 0.01)
	_xfade_tw = create_tween()
	_xfade_tw.set_ignore_time_scale(true)
	_xfade_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_xfade_tw.set_parallel(true)
	_xfade_tw.tween_method(_set_in_lin.bind(incoming, gain), 0.0, 1.0, dur)
	_xfade_tw.tween_method(_set_out_lin.bind(outgoing, out_gain), 0.0, 1.0, dur)
	_xfade_tw.chain().tween_callback(func() -> void:
		if outgoing != incoming:
			outgoing.stop()
	)


func _set_in_lin(t: float, player: AudioStreamPlayer, gain: float) -> void:
	var lin: float = sin(t * PI * 0.5)
	player.volume_db = gain + linear_to_db(maxf(lin, 0.0001))


func _set_out_lin(t: float, player: AudioStreamPlayer, start_db: float) -> void:
	var lin: float = cos(t * PI * 0.5)
	player.volume_db = start_db + linear_to_db(maxf(lin, 0.0001)) - linear_to_db(1.0)


func music_title() -> void:
	## Cave drip bed (`title` / music.ogg). Draft, tutorial, delve setup,
	## victory-after-sting, and other in-run hub returns. Not Dungeon Quest.
	_dungeon_music_lock = false
	_clear_dungeon_bed()
	music_state = &"draft"
	_between_duck = 0.0
	_mix_duck(0.3)
	var fades: Dictionary = _music_cfg.get("crossfade_s", {})
	music_to(&"title", float(fades.get("to_title", 1.2)))


func music_title_menu() -> void:
	## Framed title / main menu / credits: Dungeon Quest (`title_theme`).
	## Returning here replays the intro (no resume_position on the bed).
	_dungeon_music_lock = false
	_clear_dungeon_bed()
	music_state = &"title"
	_between_duck = 0.0
	_mix_duck(0.3)
	var fades: Dictionary = _music_cfg.get("crossfade_s", {})
	music_to(&"title_theme", float(fades.get("to_title", 1.2)))
	var off: float = 26.281
	if _beds.has("title_theme"):
		var spec: Dictionary = _beds["title_theme"]
		if spec.has("loop_offset"):
			off = float(spec["loop_offset"])
		var stream: Variant = spec.get("stream", null)
		if stream is AudioStreamOggVorbis:
			off = float((stream as AudioStreamOggVorbis).loop_offset)
	print("[music] title_theme start loop_offset=%s" % str(off))


## Title strip: play a short biome theme snippet, then return to the title menu bed.
var _snippet_token: int = 0


func preview_biome_snippet(bed: StringName, seconds: float = 4.0) -> void:
	var id := String(bed)
	if id == "":
		return
	## Map short slugs (verdant) to full bed ids when needed.
	var beds_map: Dictionary = _music_cfg.get("biome_beds", {})
	if beds_map.has(id):
		id = str(beds_map[id])
	if not _beds.has(id) and _beds.has(id + "_intro"):
		id = id + "_intro"
	if not _beds.has(id):
		return
	_snippet_token += 1
	var token: int = _snippet_token
	_dungeon_music_lock = false
	music_to(StringName(id), 0.35)
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	tree.create_timer(maxf(0.5, seconds), true, false, true).timeout.connect(func() -> void:
		if token != _snippet_token:
			return
		music_title_menu()
	)


func music_deadly() -> void:
	if _is_forge_adaptive():
		# Layered biome (Forge / Crystal Cavern): heat only. Never swap A off the bed.
		_forge_set_heat(true, FORGE_COMBAT_FADE_S)
		return
	music_state = &"deadly"
	_between_duck = 0.0
	_mix_duck(0.3)
	var fades: Dictionary = _music_cfg.get("crossfade_s", {})
	music_to(&"deadly", float(fades.get("to_deadly", 0.5)))


func music_cabin() -> void:
	## Intentional cabin bed (Leave, road finish, limp home). Clears the delve
	## lock so music_to(cabin) is allowed. Accidental station plays use music_to
	## while the lock is still on and are refused.
	_dungeon_music_lock = false
	_clear_dungeon_bed()
	music_state = &"cabin"
	_between_duck = 0.0
	_mix_duck(0.3)
	var fades: Dictionary = _music_cfg.get("crossfade_s", {})
	music_to(&"cabin", float(fades.get("to_cabin", 1.5)))


## Active music bed id (cabin / title / between_dungeons / biome…). For selftests.
func current_bed() -> StringName:
	return _current_bed


func _clear_dungeon_bed() -> void:
	_dungeon_bed = &""


## True while map→biome music owns the bus (selftests / debug).
func dungeon_music_locked() -> bool:
	return _dungeon_music_lock


## Map biome id (b1 / verdant_hollow) → dungeon bed key, or "" if none.
func dungeon_bed_for_biome(biome_id: String) -> StringName:
	var map: Dictionary = _music_cfg.get("biome_beds", {})
	var key: String = str(map.get(str(biome_id).strip_edges(), "")).strip_edges()
	if key == "" or not _beds.has(key):
		return &""
	return StringName(key)


## Enter a biome dungeon: play intro once (if registered) then loop. Cabin return clears this.
## Optional fade_s override (portal splash uses ~1.5s). Negative → map default.
func music_biome_dungeon(biome_id: String, fade_s: float = -1.0) -> void:
	var bed: StringName = dungeon_bed_for_biome(biome_id)
	_dungeon_bed = bed
	if bed == &"":
		return
	_dungeon_music_lock = true
	music_state = &"dungeon"
	_between_duck = 0.0
	_cue_duck = 0.0
	_mix_duck(0.3)
	var fades: Dictionary = _music_cfg.get("crossfade_s", {})
	var use_fade: float = fade_s if fade_s >= 0.0 else float(fades.get("default", 0.8))
	var intro_id: String = "%s_intro" % String(bed)
	if _beds.has(intro_id):
		# Already mid-dungeon on this bed or its intro — do not restart the intro.
		if _current_bed == bed or _current_bed == StringName(intro_id):
			if music != null and music.playing:
				return
		_bed_pos.erase(String(bed))
		music_to(StringName(intro_id), use_fade)
		return
	music_to(bed, use_fade)


func _combat_or_dungeon_bed() -> StringName:
	if _dungeon_bed != &"" and _beds.has(String(_dungeon_bed)):
		return _dungeon_bed
	return &"combat"


func _on_dungeon_or_intro_bed() -> bool:
	if _dungeon_bed == &"":
		return false
	if _current_bed == _dungeon_bed:
		return true
	var intro_id: String = "%s_intro" % String(_dungeon_bed)
	return _current_bed == StringName(intro_id)


func _layered_bed_id() -> String:
	for candidate in [String(_dungeon_bed), String(_current_bed)]:
		if _is_layered_bed(candidate):
			return candidate
	return ""


func _is_layered_bed(bed_id: String) -> bool:
	return bed_id != "" and _beds.has(bed_id) and _beds.has(bed_id + "_b") and _beds.has(bed_id + "_c")


func _is_forge_adaptive() -> bool:
	return _layered_bed_id() != ""


func _forge_layer_gain(bed_id: String) -> float:
	if _beds.has(bed_id):
		return float(_beds[bed_id].get("gain_db", -4.0))
	return -4.0


func _bind_forge_layers(bed_id: String, start_pos: float) -> void:
	if not _is_layered_bed(bed_id):
		_stop_forge_layers(0.4)
		return
	_start_forge_layers(start_pos, bed_id)


func _start_forge_layers(start_pos: float, bed_id: String = "") -> void:
	var bed: String = bed_id if bed_id != "" else _layered_bed_id()
	if bed == "" or not _is_layered_bed(bed):
		return
	for pair in [[bed + "_b", _forge_b], [bed + "_c", _forge_c]]:
		var key: String = str(pair[0])
		var player: AudioStreamPlayer = pair[1]
		if player == null or not _beds.has(key):
			continue
		var spec: Dictionary = _beds[key]
		var stream: AudioStream = spec.get("stream", null)
		if stream == null:
			continue
		_maybe_loop(stream, str(spec.get("file", "")), true)
		player.stream = stream
		player.bus = "Music"
		var want_on: bool = (player == _forge_b and _forge_drums) or (player == _forge_c and _forge_heat)
		player.volume_db = _forge_layer_gain(key) if want_on else FORGE_MUTE_DB
		player.play(start_pos)


func _stop_forge_layers(fade_s: float) -> void:
	_forge_drums = false
	_forge_heat = false
	_forge_set_bed_lin(1.0, fade_s)
	_fade_forge_player(_forge_b, FORGE_MUTE_DB, fade_s, true)
	_fade_forge_player(_forge_c, FORGE_MUTE_DB, fade_s, true)


func _forge_seek_to_bed() -> void:
	if music == null or not music.playing:
		return
	var pos: float = music.get_playback_position()
	for p in [_forge_b, _forge_c]:
		if p == null:
			continue
		if not p.playing:
			if p.stream != null:
				p.play(pos)
		else:
			if absf(p.get_playback_position() - pos) > 0.08:
				p.seek(pos)


func _fade_forge_player(player: AudioStreamPlayer, target_db: float, fade_s: float, stop_after: bool = false) -> void:
	if player == null:
		return
	if player == _forge_b and _forge_b_tw != null:
		_forge_b_tw.kill()
	if player == _forge_c and _forge_c_tw != null:
		_forge_c_tw.kill()
	if not player.playing and player.stream != null and target_db > FORGE_MUTE_DB + 1.0:
		_forge_seek_to_bed()
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(player, "volume_db", target_db, maxf(fade_s, 0.01))
	if stop_after:
		tw.tween_callback(player.stop)
	if player == _forge_b:
		_forge_b_tw = tw
	else:
		_forge_c_tw = tw


func _forge_set_drums(on: bool, fade_s: float) -> void:
	_forge_drums = on
	_forge_seek_to_bed()
	var bed: String = _layered_bed_id()
	var db: float = _forge_layer_gain(bed + "_b") if on and bed != "" else FORGE_MUTE_DB
	_fade_forge_player(_forge_b, db, fade_s, false)


func forge_boss_spin() -> void:
	if not _is_forge_adaptive():
		return
	_forge_set_drums(true, FORGE_COMBAT_FADE_S)
	_forge_set_heat(true, FORGE_COMBAT_FADE_S)


func _forge_set_heat(on: bool, fade_s: float) -> void:
	_forge_heat = on
	_forge_seek_to_bed()
	var bed: String = _layered_bed_id()
	var db: float = _forge_layer_gain(bed + "_c") if on and bed != "" else FORGE_MUTE_DB
	_fade_forge_player(_forge_c, db, fade_s, false)
	_forge_set_bed_lin(FORGE_A_BOSS_LIN if on else 1.0, fade_s)


func _forge_bed_db(lin: float) -> float:
	var bed: String = _layered_bed_id()
	var base: float = _forge_layer_gain(bed if bed != "" else FORGE_BED)
	return base + linear_to_db(clampf(lin, 0.0001, 1.0))


func _forge_set_bed_lin(lin: float, fade_s: float) -> void:
	if music == null:
		return
	if _forge_a_tw != null:
		_forge_a_tw.kill()
	var tw := create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(music, "volume_db", _forge_bed_db(lin), maxf(fade_s, 0.01))
	_forge_a_tw = tw


func _forge_exit_combat() -> void:
	if not _forge_drums and not _forge_heat:
		_forge_set_bed_lin(1.0, FORGE_COMBAT_FADE_S)
		return
	var boss: bool = _forge_heat
	_forge_drums = false
	_forge_heat = false
	_forge_set_bed_lin(1.0, FORGE_BOSS_FADE_S if boss else FORGE_COMBAT_FADE_S)
	if boss:
		_fade_forge_player(_forge_c, FORGE_MUTE_DB, FORGE_BOSS_FADE_S, false)
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_interval(FORGE_BOSS_FADE_S)
		tw.tween_callback(func() -> void:
			_fade_forge_player(_forge_b, FORGE_MUTE_DB, FORGE_BOSS_FADE_S, false)
		)
	else:
		_fade_forge_player(_forge_b, FORGE_MUTE_DB, FORGE_COMBAT_FADE_S, false)
		_fade_forge_player(_forge_c, FORGE_MUTE_DB, FORGE_COMBAT_FADE_S, false)


func music_after_dungeon_clear() -> void:
	# Biome victory → rest/transition: soft music_to into between_dungeons after the
	# clear outro. Do not keep Forge A, and do not jump to title.
	# OUTRO RULE (2026-11-13): any biome with <biome>_victory uses outro_style
	# "crossfade" (default) or "splice". Biomes without a victory bed go straight
	# to between_dungeons. Do not start between_dungeons on rest appear before the
	# clear outro finishes.
	var was_bed: StringName = _current_bed
	var was_dungeon: StringName = _dungeon_bed
	music_state = &"rest"
	_between_duck = 0.0
	_cue_duck = 0.0
	_mix_duck(0.3)
	_music_seq += 1
	_clear_dungeon_bed()
	var biome_key: String = String(was_dungeon) if was_dungeon != &"" else String(was_bed)
	if biome_key.ends_with("_intro"):
		biome_key = biome_key.substr(0, biome_key.length() - "_intro".length())
	var victory_id: String = "%s_victory" % biome_key
	if biome_key != "" and _beds.has(victory_id) and music != null and music.playing:
		_schedule_biome_victory_outro(biome_key, victory_id)
		return
	_music_to_between_dungeons("dungeon_clear")


func _bar_wait_to_line(pos: float, bar: float, phase_s: float) -> float:
	# Seconds until the next bar line on a grid with period `bar` and phase offset
	# `phase_s` (true downbeat = k*bar + phase_s). Used when the scheduler reads
	# loop playback position; phase_s 0 keeps the old t=0 grid.
	var mod: float = fmod(pos - phase_s, bar)
	if mod < 0.0:
		mod += bar
	var wait: float = bar - mod
	if wait < 0.05:
		wait += bar
	return wait


func _schedule_biome_victory_outro(biome_key: String, victory_id: String) -> void:
	var beds_cfg: Dictionary = _music_cfg.get("beds", {})
	var biome_spec: Dictionary = beds_cfg.get(biome_key, {})
	var victory_spec: Dictionary = beds_cfg.get(victory_id, {})
	var bar: float = float(biome_spec.get("bar_period_s", 0.0))
	if bar <= 0.0:
		bar = 2.4
	var bar_phase_s: float = float(biome_spec.get("bar_phase_s", 0.0))
	var style: String = str(victory_spec.get("outro_style", "crossfade")).strip_edges().to_lower()
	if style == "":
		style = "crossfade"
	var pos: float = music.get_playback_position()
	var seq: int = _music_seq
	if style == "splice":
		# Lead before bar line T: absolute outro_lead_s wins; else lead_in_frac×bar
		# (Forge default 0.5). Loop out: loop_out_start "bar" + loop_out_frac×bar
		# (Crypt: hold through lead, then 1.0×bar ramp from T); else Forge
		# splice_out_s cut ending at T (default 0.04).
		var lead_s: float = 0.0
		if victory_spec.has("outro_lead_s"):
			lead_s = float(victory_spec.get("outro_lead_s", 0.0))
		else:
			var lead_frac: float = float(victory_spec.get("lead_in_frac", 0.5))
			if lead_frac <= 0.0:
				lead_frac = 0.5
			lead_s = bar * lead_frac
		if lead_s < 0.0:
			lead_s = 0.0
		var out_dur: float = 0.0
		var hold_s: float = 0.0
		var loop_out_start: String = str(victory_spec.get("loop_out_start", "")).strip_edges().to_lower()
		if victory_spec.has("loop_out_frac") or loop_out_start == "bar":
			var loop_out_frac: float = float(victory_spec.get("loop_out_frac", 1.0))
			if loop_out_frac <= 0.0:
				loop_out_frac = 1.0
			out_dur = bar * loop_out_frac
			# Hold loop at full gain through the lead; ramp starts at T.
			hold_s = lead_s
		else:
			out_dur = float(victory_spec.get("splice_out_s", 0.04))
			if out_dur <= 0.0:
				out_dur = 0.04
			# Forge: ramp starts at T−out_dur, silent at T.
			hold_s = maxf(lead_s - out_dur, 0.0)
		var wait_to_t: float = _bar_wait_to_line(pos, bar, bar_phase_s)
		var wait_to_lead: float = wait_to_t - lead_s
		if wait_to_lead < 0.05:
			wait_to_t += bar
			wait_to_lead += bar
		print("[music] victory_outro biome=%s style=splice wait_s=%.3f bar_period_s=%.3f" % [biome_key, wait_to_lead, bar])
		log_audio("start", "victory_outro_scheduled", {
			"biome": biome_key,
			"victory": victory_id,
			"style": "splice",
			"wait": wait_to_lead,
			"wait_to_t": wait_to_t,
			"bar": bar,
			"bar_phase_s": bar_phase_s,
			"pos": pos,
			"lead_s": lead_s,
			"hold_s": hold_s,
			"out_dur": out_dur,
			"loop_out_start": loop_out_start,
		})
		_after_ms(wait_to_lead * 1000.0, func() -> void:
			if _music_seq == seq and music_state == &"rest":
				_splice_to_biome_victory(StringName(victory_id), hold_s, out_dur)
		)
		return
	var out_frac: float = float(victory_spec.get("out_frac", 0.8))
	var in_frac: float = float(victory_spec.get("in_frac", 0.5))
	if out_frac <= 0.0:
		out_frac = 0.8
	if in_frac <= 0.0:
		in_frac = 0.5
	var wait: float = _bar_wait_to_line(pos, bar, bar_phase_s)
	print("[music] victory_outro biome=%s style=crossfade wait_s=%.3f bar_period_s=%.3f" % [biome_key, wait, bar])
	log_audio("start", "victory_outro_scheduled", {
		"biome": biome_key,
		"victory": victory_id,
		"style": "crossfade",
		"wait": wait,
		"bar": bar,
		"bar_phase_s": bar_phase_s,
		"pos": pos,
		"out_frac": out_frac,
		"in_frac": in_frac,
	})
	_after_ms(wait * 1000.0, func() -> void:
		if _music_seq == seq and music_state == &"rest":
			_crossfade_to_biome_victory(StringName(victory_id), bar, out_frac, in_frac)
	)


func _victory_collect_out_layers(outgoing: AudioStreamPlayer) -> Array:
	var out_players: Array = []
	var out_start_db: Array = []
	if outgoing != null and outgoing.playing:
		out_players.append(outgoing)
		out_start_db.append(outgoing.volume_db)
	for p in [_forge_b, _forge_c]:
		if p != null and p.playing and p.volume_db > FORGE_MUTE_DB + 1.0:
			out_players.append(p)
			out_start_db.append(p.volume_db)
	return [out_players, out_start_db]


func _victory_kill_layer_tweens() -> void:
	_kill_music_stop_tweens()
	if _xfade_tw != null:
		_xfade_tw.kill()
		_xfade_tw = null
	if _forge_a_tw != null:
		_forge_a_tw.kill()
		_forge_a_tw = null
	if _forge_b_tw != null:
		_forge_b_tw.kill()
		_forge_b_tw = null
	if _forge_c_tw != null:
		_forge_c_tw.kill()
		_forge_c_tw = null


func _victory_stop_out_layers(out_players: Array, incoming: AudioStreamPlayer) -> void:
	for player in out_players:
		if player != null and player != incoming:
			player.stop()
	for p in [_forge_b, _forge_c]:
		if p != null and p != incoming and p.playing:
			p.stop()
	_forge_drums = false
	_forge_heat = false


func _crossfade_to_biome_victory(victory_bed: StringName, bar: float, out_frac: float, in_frac: float) -> void:
	# Linear dual-crossfade at the bar line. Do not use equal-power music_to, and do
	# not hard-stop forge layers with _stop_forge_layers at the cut — ramp them from
	# their current actual volumes, then stop after the out ramp completes.
	var id: String = String(victory_bed)
	if not _beds.has(id):
		log_audio("skip", "missing_victory_bed", {"bed": id})
		_music_to_between_dungeons("missing_victory")
		return
	loop_stop(&"amb.radio_static", 0.25)
	var outgoing: AudioStreamPlayer = music
	var incoming: AudioStreamPlayer = _music_b if _music_front == 0 else _music_a
	if outgoing == null or incoming == null:
		_music_to_between_dungeons("victory_no_player")
		return
	var collected: Array = _victory_collect_out_layers(outgoing)
	var out_players: Array = collected[0]
	var out_start_db: Array = collected[1]
	var spec: Dictionary = _beds[id]
	var gain: float = float(spec.get("gain_db", 0.0))
	_victory_kill_layer_tweens()
	_music_front = 1 - _music_front
	music = incoming
	_current_bed = victory_bed
	incoming.stream = spec["stream"]
	incoming.bus = "Music"
	incoming.volume_db = -80.0
	incoming.play(0.0)
	var out_dur: float = maxf(bar * out_frac, 0.01)
	var in_dur: float = maxf(bar * in_frac, 0.01)
	_xfade_tw = create_tween()
	_xfade_tw.set_ignore_time_scale(true)
	_xfade_tw.set_parallel(true)
	_xfade_tw.tween_method(_set_victory_in_lin.bind(incoming, gain), 0.0, 1.0, in_dur)
	for i in range(out_players.size()):
		var player: AudioStreamPlayer = out_players[i]
		var start_db: float = float(out_start_db[i])
		_xfade_tw.tween_method(_set_victory_out_lin.bind(player, start_db), 0.0, 1.0, out_dur)
	_xfade_tw.chain().tween_callback(func() -> void:
		_victory_stop_out_layers(out_players, incoming)
	)
	log_audio("start", "victory_outro_cut", {
		"bed": id,
		"style": "crossfade",
		"out_dur": out_dur,
		"in_dur": in_dur,
		"layers": out_players.size(),
		"gain_db": gain,
	})


func _splice_to_biome_victory(victory_bed: StringName, hold_s: float, out_dur: float) -> void:
	# Splice: start victory at full gain at the lead-in (baked fade-in in the clip).
	# Hold loop layers for hold_s, then linear ramp to silent over out_dur.
	# Forge: hold = lead − 0.04, out_dur = 0.04 (silent at bar line T).
	# Crypt: hold = lead, out_dur = 1.0×bar (ramp starts at T). No engine fade-in.
	var id: String = String(victory_bed)
	if not _beds.has(id):
		log_audio("skip", "missing_victory_bed", {"bed": id})
		_music_to_between_dungeons("missing_victory")
		return
	loop_stop(&"amb.radio_static", 0.25)
	var outgoing: AudioStreamPlayer = music
	var incoming: AudioStreamPlayer = _music_b if _music_front == 0 else _music_a
	if outgoing == null or incoming == null:
		_music_to_between_dungeons("victory_no_player")
		return
	var collected: Array = _victory_collect_out_layers(outgoing)
	var out_players: Array = collected[0]
	var out_start_db: Array = collected[1]
	var spec: Dictionary = _beds[id]
	var gain: float = float(spec.get("gain_db", 0.0))
	_victory_kill_layer_tweens()
	_music_front = 1 - _music_front
	music = incoming
	_current_bed = victory_bed
	incoming.stream = spec["stream"]
	incoming.bus = "Music"
	incoming.volume_db = gain
	incoming.play(0.0)
	var hold: float = maxf(hold_s, 0.0)
	var seq: int = _music_seq
	log_audio("start", "victory_outro_splice_in", {
		"bed": id,
		"style": "splice",
		"gain_db": gain,
		"hold_s": hold,
		"out_dur": out_dur,
		"layers": out_players.size(),
	})
	_after_ms(hold * 1000.0, func() -> void:
		if _music_seq != seq or music_state != &"rest":
			return
		# Re-read current volumes in case something nudged them during the hold.
		for i in range(out_players.size()):
			var p: AudioStreamPlayer = out_players[i]
			if p != null and p.playing:
				out_start_db[i] = p.volume_db
		_xfade_tw = create_tween()
		_xfade_tw.set_ignore_time_scale(true)
		_xfade_tw.set_parallel(true)
		var ramp_s: float = maxf(out_dur, 0.01)
		for i in range(out_players.size()):
			var player: AudioStreamPlayer = out_players[i]
			var start_db: float = float(out_start_db[i])
			_xfade_tw.tween_method(_set_victory_out_lin.bind(player, start_db), 0.0, 1.0, ramp_s)
		_xfade_tw.chain().tween_callback(func() -> void:
			_victory_stop_out_layers(out_players, incoming)
		)
		log_audio("start", "victory_outro_splice_out", {
			"bed": id,
			"out_dur": ramp_s,
			"layers": out_players.size(),
		})
	)


func _set_victory_in_lin(t: float, player: AudioStreamPlayer, gain: float) -> void:
	# Linear amplitude 0 → 1 (not equal-power).
	player.volume_db = gain + linear_to_db(maxf(t, 0.0001))


func _set_victory_out_lin(t: float, player: AudioStreamPlayer, start_db: float) -> void:
	# Linear amplitude 1 → 0 from each layer's current actual volume.
	player.volume_db = start_db + linear_to_db(maxf(1.0 - t, 0.0001))


func _music_to_between_dungeons(reason: String) -> void:
	# Soft enter via native music_to crossfade only (~0.8s). No second fade.
	_dungeon_music_lock = false
	if not _beds.has("between_dungeons"):
		var fades_missing: Dictionary = _music_cfg.get("crossfade_s", {})
		var fade_missing: float = float(fades_missing.get("to_rest", fades_missing.get("to_title", 1.2)))
		log_audio("stop", "dungeon_clear_fade", {"fade": fade_missing, "reason": reason})
		_fade_music_out(fade_missing)
		return
	var fades: Dictionary = _music_cfg.get("crossfade_s", {})
	var fade_s: float = float(fades.get("to_rest", fades.get("default", 0.8)))
	log_audio("start", "between_dungeons", {"fade": fade_s, "reason": reason})
	music_to(&"between_dungeons", fade_s)


func music_victory() -> void:
	music_state = &"victory"
	_cue_duck = -30.0
	_mix_duck(0.1)
	_after_ms(2500.0, func() -> void:
		_cue_duck = 0.0
		music_title()
		_mix_duck(2.0)
	)


func music_hold_for_undo() -> void:
	_music_hold = {
		"bed": String(_current_bed),
		"pos": music.get_playback_position() if music != null else 0.0,
		"dungeon_bed": String(_dungeon_bed),
		"state": String(music_state),
		"drums": _forge_drums,
		"heat": _forge_heat,
	}


func music_resume_held(want_combat: bool = true) -> void:
	_music_seq += 1
	_cue_duck = 0.0
	_between_duck = 0.0
	_mix_duck(0.2)
	if _music_hold.is_empty():
		set_combat_music(want_combat)
		return
	var bed_id: String = str(_music_hold.get("bed", ""))
	var pos: float = float(_music_hold.get("pos", 0.0))
	_dungeon_bed = StringName(str(_music_hold.get("dungeon_bed", "")))
	var same_bed: bool = _current_bed == StringName(bed_id) and music != null and music.playing and bed_id != "" and bed_id != "title" and bed_id != "title_theme"
	if same_bed:
		music_state = StringName(str(_music_hold.get("state", "combat")))
		_restore_held_layers(want_combat, pos)
		log_audio("start", "resume_held_same", {"bed": bed_id})
		return
	if bed_id != "" and _beds.has(bed_id):
		_bed_pos[bed_id] = pos
		_current_bed = &""
		music_state = StringName(str(_music_hold.get("state", "combat")))
		music_to(StringName(bed_id), 0.35)
		_restore_held_layers(want_combat, pos)
		log_audio("start", "resume_held", {"bed": bed_id, "pos": pos})
		return
	set_combat_music(want_combat)


func _restore_held_layers(want_combat: bool, pos: float) -> void:
	if _is_forge_adaptive():
		_forge_drums = want_combat
		_forge_heat = want_combat and bool(_music_hold.get("heat", false))
		_start_forge_layers(pos)
		_forge_set_bed_lin(FORGE_A_BOSS_LIN if _forge_heat else 1.0, 0.15)
		return
	if want_combat:
		set_combat_music(true)
	elif music_state != &"dungeon":
		set_combat_music(false)


func music_defeat() -> void:
	# Sting plays on the Stings bus; beds duck then fade out and stay off.
	# Do not return to title music — player clicks away almost immediately.
	if _music_hold.is_empty():
		music_hold_for_undo()
	music_state = &"defeat"
	_music_seq += 1
	var token: int = _music_seq
	_cue_duck = -30.0
	_mix_duck(0.1)
	_fade_music_out(0.45)
	_after_ms(500.0, func() -> void:
		if token != _music_seq:
			return
		_cue_duck = 0.0
		_mix_duck(0.2)
	)


func start_music(_db: float = 0.0) -> void:
	## Boot / non-menu title return: cave drip (`title`). Dungeon Quest is only
	## for the framed hub / credits — callers must use music_title_menu() when
	## that hub is actually on screen (see main._show_playtest_hub).
	music_title()
	var boot_id: String = "title"
	if music != null and not music.playing and _beds.has(boot_id):
		music.stream = _beds[boot_id]["stream"]
		music.volume_db = float(_beds[boot_id]["gain_db"])
		music.play()


func music_leave_title_menu() -> void:
	## Drop Dungeon Quest when leaving the hub for tutorial / feedback / intro /
	## teaser / any non-run surface. No-op if already off title_theme.
	if String(_current_bed) != "title_theme":
		return
	music_title()


func set_combat_music(on: bool) -> void:
	if on:
		if music_state == &"deadly":
			return
		music_state = &"combat"
		_between_duck = 0.0
		_mix_duck(0.3)
		if _is_forge_adaptive():
			_forge_set_drums(true, FORGE_COMBAT_FADE_S)
			return
		# Verdant Hollow (and future biome beds): keep intro→loop; do not swap to combat.
		if _on_dungeon_or_intro_bed() and music != null and music.playing:
			return
		var fades: Dictionary = _music_cfg.get("crossfade_s", {})
		music_to(_combat_or_dungeon_bed(), float(fades.get("default", 0.8)))
	else:
		if music_state == &"title" or music_state == &"draft" or music_state == &"cabin" or music_state == &"victory" or music_state == &"defeat" or music_state == &"dungeon" or music_state == &"rest":
			if _is_forge_adaptive():
				_forge_exit_combat()
			return
		music_state = &"between"
		if _is_forge_adaptive():
			_between_duck = 0.0
			_mix_duck(0.3)
			_forge_exit_combat()
			return
		_between_duck = float(_music_cfg.get("between_fights_duck_db", -4))
		_mix_duck(0.3)
		var want: StringName = _combat_or_dungeon_bed()
		if _current_bed != want and not _on_dungeon_or_intro_bed():
			music_to(want, float(_music_cfg.get("crossfade_s", {}).get("default", 0.8)))


func duck_music(db: float) -> void:
	_cue_duck = db
	_mix_duck(0.35)
	if db >= -0.01:
		_after_ms(50.0, func() -> void:
			_cue_duck = 0.0
			_mix_duck(0.6)
		)


func duck(db: float, attack: float, release_or_hold: Variant) -> void:
	_cue_duck = db
	_mix_duck(attack)
	if typeof(release_or_hold) == TYPE_STRING and str(release_or_hold) == "hold":
		return
	_after_ms(float(release_or_hold) * 1000.0, func() -> void:
		unduck(0.6)
	)


func unduck(release: float) -> void:
	_cue_duck = 0.0
	_mix_duck(release)


func stop_music() -> void:
	log_audio("stop", "stop_music")
	if session_log:
		session_log.push("audio", "stop music")
	_dungeon_music_lock = false
	_clear_dungeon_bed()
	_fade_music_out(0.5)


func _kill_music_stop_tweens() -> void:
	for tw in _music_stop_tws:
		if tw != null:
			(tw as Tween).kill()
	_music_stop_tws.clear()


func _fade_music_out(fade_s: float) -> void:
	_current_bed = &""
	_stop_forge_layers(fade_s)
	_kill_music_stop_tweens()
	if _xfade_tw != null:
		_xfade_tw.kill()
		_xfade_tw = null
	var dur: float = maxf(fade_s, 0.01)
	for p in [_music_a, _music_b]:
		if p == null or not p.playing:
			continue
		var tw := create_tween()
		tw.set_ignore_time_scale(true)
		tw.tween_property(p, "volume_db", -80.0, dur)
		tw.tween_callback(p.stop)
		_music_stop_tws.append(tw)


func on_pause(open: bool) -> void:
	if open:
		_pause_duck = -6.0
		_mix_duck(0.15)
		_set_ambience_cutoff(1200.0, 0.2)
		_loops_on_pause(0.15)
	else:
		_pause_duck = 0.0
		_mix_duck(0.3)
		_set_ambience_cutoff(20000.0, 0.3)
		_loops_on_pause(0.3)


func _apply_cue_duck(cue: Dictionary) -> void:
	var spec: Variant = cue.get("duck_music", null)
	if typeof(spec) != TYPE_DICTIONARY:
		return
	var db: float = float(spec.get("db", 0.0))
	var attack: float = float(spec.get("attack_s", 0.05))
	var rel: Variant = spec.get("release_s", 0.6)
	duck(db, attack, rel)


func _apply_cue_music(cue_id: String, bed: String) -> void:
	if bed == "":
		return
	match bed:
		"deadly":
			music_deadly()
		"combat":
			if music_state == &"deadly":
				var fades: Dictionary = _music_cfg.get("crossfade_s", {})
				music_state = &"combat"
				_between_duck = 0.0
				_mix_duck(0.3)
				music_to(_combat_or_dungeon_bed(), float(fades.get("from_deadly", 1.2)))
			else:
				set_combat_music(true)
		"cabin":
			music_cabin()
		"title":
			music_title()
		"title_after_sting":
			# Victory only; defeat uses silence_after_sting.
			music_victory()
		"silence_after_sting":
			music_defeat()
		"intro":
			music_state = &"intro"
			music_to(&"intro", float(_music_cfg.get("crossfade_s", {}).get("default", 0.8)))
		"ending":
			music_state = &"ending"
			music_to(&"ending", float(_music_cfg.get("crossfade_s", {}).get("default", 0.8)))
		"verdant_hollow":
			music_biome_dungeon("b1")
		"cinder_forge":
			music_biome_dungeon("b4")
		"crystal_cavern":
			music_biome_dungeon("b2")
		"ashen_crypt":
			music_biome_dungeon("b3")
		"shadow_abyss":
			music_biome_dungeon("b5")


func _mix_duck(attack: float) -> void:
	var db: float = minf(0.0, minf(_pause_duck, minf(_between_duck, minf(_speech_duck, _cue_duck))))
	var fx := _duck_fx()
	if fx == null:
		return
	if _duck_tw != null:
		_duck_tw.kill()
	_duck_tw = create_tween()
	_duck_tw.set_ignore_time_scale(true)
	_duck_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_duck_tw.tween_property(fx, "volume_db", db, maxf(attack, 0.01))


func _duck_fx() -> AudioEffectAmplify:
	var idx: int = AudioServer.get_bus_index("Music")
	if idx < 0:
		return null
	for i in AudioServer.get_bus_effect_count(idx):
		var fx := AudioServer.get_bus_effect(idx, i)
		if fx is AudioEffectAmplify:
			return fx as AudioEffectAmplify
	return null


func _set_ambience_cutoff(hz: float, dur: float) -> void:
	var fx := _ambience_lpf()
	if fx == null:
		return
	if _lpf_tw != null:
		_lpf_tw.kill()
	_lpf_tw = create_tween()
	_lpf_tw.set_ignore_time_scale(true)
	_lpf_tw.tween_property(fx, "cutoff_hz", hz, maxf(dur, 0.01))


func _ambience_lpf() -> AudioEffectLowPassFilter:
	var idx: int = AudioServer.get_bus_index("Ambience")
	if idx < 0:
		return null
	for i in AudioServer.get_bus_effect_count(idx):
		var fx := AudioServer.get_bus_effect(idx, i)
		if fx is AudioEffectLowPassFilter:
			return fx as AudioEffectLowPassFilter
	return null


func _input(event: InputEvent) -> void:
	if _unlocked:
		return
	var press := false
	if event is InputEventMouseButton and event.pressed:
		press = true
	elif event is InputEventKey and event.pressed:
		press = true
	elif event is InputEventScreenTouch and event.pressed:
		press = true
	if not press:
		return
	_unlocked = true
	resume_intended("first_gesture")


func _after_ms(ms: float, cb: Callable) -> void:
	if ms <= 0.0:
		cb.call()
		return
	var t: SceneTreeTimer = get_tree().create_timer(ms / 1000.0, true, true, true)
	t.timeout.connect(cb)


func _process(delta: float) -> void:
	if _current_bed == &"" or music == null:
		_watch_s = 0.0
		return
	if music.playing:
		if not _last_logged_playing:
			_last_logged_playing = true
		_watch_s = 0.0
		return
	_watch_s += delta
	if _watch_s >= 0.45:
		_watch_s = 0.0
		_last_logged_playing = false
		resume_intended("watchdog_silence")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		resume_intended("focus_in")
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		log_audio("focus_out", "os")
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		resume_intended("app_resumed")
	elif what == NOTIFICATION_WM_SIZE_CHANGED:
		resume_web_context("size_changed")


func _hook_music_finished() -> void:
	for p in [_music_a, _music_b]:
		if p != null and not p.finished.is_connected(_on_music_finished):
			p.finished.connect(_on_music_finished.bind(p))


func _on_music_finished(player: AudioStreamPlayer) -> void:
	log_audio("stop", "finished", {"player": player.name if player else ""})
	if _current_bed == &"" or music != player:
		return
	# Biome clear outro: soft handoff into shared rest bed (not silence).
	if String(_current_bed).ends_with("_victory"):
		var done_reason: String = "%s_done" % String(_current_bed)
		log_audio("stop", done_reason, {})
		if music_state == &"rest":
			_music_to_between_dungeons(done_reason)
		else:
			_current_bed = &""
		return
	# One-shot intro beds: crossfade (or hard cut at 0s) into their `next` loop.
	if _beds.has(String(_current_bed)):
		var next_id: String = str(_beds[String(_current_bed)].get("next", "")).strip_edges()
		if next_id != "" and _beds.has(next_id):
			log_audio("start", "intro_to_loop", {"from": String(_current_bed), "to": next_id})
			_bed_pos.erase(next_id)
			music_to(StringName(next_id), 0.0)
			return
	resume_intended("stream_finished")


func _hook_web_audio() -> void:
	if not OS.has_feature("web"):
		return
	if not ClassDB.class_exists("JavaScriptBridge"):
		return
	JavaScriptBridge.eval("""
(function(){
  if (window._swipeAudioHooked) return;
  window._swipeAudioHooked = true;
  window._swipeAudioResume = function(){
    var c = null;
    try {
      if (typeof GodotAudio !== 'undefined') {
        c = GodotAudio.ctx || GodotAudio.context || null;
      }
    } catch (e) {}
    if (!c && window.Godot && window.Godot.audioContext) c = window.Godot.audioContext;
    if (c && c.state !== 'running' && c.resume) c.resume();
    return c ? String(c.state) : 'missing';
  };
  var resume = function(){ window._swipeAudioResume(); };
  document.addEventListener('visibilitychange', function(){ if (!document.hidden) resume(); });
  window.addEventListener('focus', resume);
  window.addEventListener('pageshow', resume);
  ['pointerdown','keydown','touchstart'].forEach(function(ev){
    window.addEventListener(ev, resume, true);
  });
  if (navigator.mediaDevices && navigator.mediaDevices.addEventListener) {
    navigator.mediaDevices.addEventListener('devicechange', resume);
  }
})();
""", true)
	log_audio("hook", "web_audiocontext")


func resume_web_context(reason: String) -> String:
	if not OS.has_feature("web"):
		return "native"
	if not ClassDB.class_exists("JavaScriptBridge"):
		return "no_js"
	var state: String = str(JavaScriptBridge.eval("window._swipeAudioResume ? window._swipeAudioResume() : 'nohook'", true))
	log_audio("resume_ctx", reason, {"state": state})
	return state


func resume_intended(reason: String) -> void:
	resume_web_context(reason)
	if _current_bed == &"" or not _beds.has(String(_current_bed)):
		return
	if music != null and music.playing:
		return
	var spec: Dictionary = _beds[String(_current_bed)]
	if music == null:
		music = _music_a
	var stream: AudioStream = spec.get("stream", null)
	if stream == null:
		return
	_maybe_loop(stream, str(spec.get("file", "")), bool(spec.get("loop", true)))
	music.stream = stream
	music.bus = "Music"
	music.volume_db = float(spec.get("gain_db", 0.0))
	var pos: float = 0.0
	if bool(spec.get("resume", false)):
		pos = float(_bed_pos.get(String(_current_bed), 0.0))
	music.play(pos)
	if _is_forge_adaptive():
		_start_forge_layers(pos)
	log_audio("start", reason)


func log_audio(op: String, reason: String, extra: Dictionary = {}) -> void:
	var row: Dictionary = {
		"t": Time.get_ticks_msec(),
		"op": op,
		"reason": reason,
		"bed": String(_current_bed),
		"playing": music != null and music.playing,
	}
	var mi: int = AudioServer.get_bus_index("Master")
	var mu: int = AudioServer.get_bus_index("Music")
	if mi >= 0:
		row["master_mute"] = AudioServer.is_bus_mute(mi)
	if mu >= 0:
		row["music_mute"] = AudioServer.is_bus_mute(mu)
	for k in extra.keys():
		row[str(k)] = extra[k]
	audio_log.append(row)
	while audio_log.size() > AUDIO_LOG_CAP:
		audio_log.pop_front()
	print("[audio] %s reason=%s bed=%s playing=%s" % [op, reason, _current_bed, row["playing"]])


func set_master(lin: float) -> void:
	master_lin = clampf(lin, 0.0, 1.0)
	apply_levels()
	_save()


func set_music(lin: float) -> void:
	music_lin = clampf(lin, 0.0, 1.0)
	apply_levels()
	_save()


func set_ambience(lin: float) -> void:
	ambience_lin = clampf(lin, 0.0, 1.0)
	apply_levels()
	_save()


func set_sfx(lin: float) -> void:
	sfx_lin = clampf(lin, 0.0, 1.0)
	apply_levels()
	_save()


func set_cutscene_autoplay(on: bool) -> void:
	cutscene_autoplay = on
	_save()


func set_death_ask(on: bool) -> void:
	death_ask = on
	_save()


func set_help_level(level: String) -> void:
	var STUCK := preload("res://scripts/stuck_helper.gd")
	help_level = STUCK.clean_level(level)
	_save()


func set_game_speed(mult: float) -> void:
	game_speed = GAME_SPEED.clean(mult)
	_save()


func set_hover_text_large(on: bool) -> void:
	hover_text_large = on
	_save()


func set_key_labels(on: bool) -> void:
	key_labels = on
	_save()


func set_item_words(mode: String) -> void:
	item_words = mode if mode in ["auto", "on", "off"] else "auto"


func set_manual_spin(on: bool) -> void:
	manual_spin = on


func set_fight_keys(map: Dictionary) -> void:
	fight_keys = KEY_BINDS.clean(map)
	KEY_BINDS.use(fight_keys)
	_save()


func hover_text_scale() -> float:
	return HOVER_TEXT_LARGE_SCALE if hover_text_large else 1.0


func set_muted(on: bool) -> void:
	muted = on
	apply_levels()
	_save()


func set_text_size(i: int) -> void:
	text_size = COMFORT.clean_text_size(i)
	_apply_text_size()
	_save()


func text_scale() -> float:
	return COMFORT.text_scale(text_size)


## The node that grows every label and button. Made on first need, so a store with
## Normal text never touches a single font.
func _apply_text_size() -> void:
	if not is_inside_tree():
		return
	if _text_size_node == null and is_equal_approx(text_scale(), 1.0):
		return
	if _text_size_node == null:
		_text_size_node = TEXT_SIZE.new()
		_text_size_node.name = "TextSize"
		add_child(_text_size_node)
	_text_size_node.set_scale_factor(text_scale())


func set_talk_speed(i: int) -> void:
	talk_speed = COMFORT.clean_talk_speed(i)
	_save()


func set_screen_shake(on: bool) -> void:
	screen_shake = on
	_save()


func note_ff_hint_shown() -> void:
	ff_hint_shown += 1
	_save()


func set_ui(lin: float) -> void:
	ui_lin = clampf(lin, 0.0, 1.0)
	apply_levels()
	_save()


func apply_levels() -> void:
	_set_bus("Master", 0.0 if muted else master_lin)
	_set_bus("Music", music_lin * MUSIC_PRE_SLIDER_LIN)
	_set_bus("Stings", music_lin)
	_set_bus("Ambience", ambience_lin)
	_set_bus("SFX", sfx_lin)
	_set_bus("UI", ui_lin)


func _set_bus(bus_name: String, lin: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, lin <= 0.001)
	if lin <= 0.001:
		AudioServer.set_bus_volume_db(idx, -80.0)
	else:
		AudioServer.set_bus_volume_db(idx, linear_to_db(lin))


func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	master_lin = clampf(float(d.get("master", 1.0)), 0.0, 1.0)
	music_lin = clampf(float(d.get("music", 0.85)), 0.0, 1.0)
	ambience_lin = clampf(float(d.get("ambience", 0.8)), 0.0, 1.0)
	sfx_lin = clampf(float(d.get("sfx", 1.0)), 0.0, 1.0)
	ui_lin = clampf(float(d.get("ui", 0.9)), 0.0, 1.0)
	cutscene_autoplay = bool(d.get("cutscene_autoplay", true))
	death_ask = bool(d.get("death_ask", true))
	var STUCK := preload("res://scripts/stuck_helper.gd")
	help_level = STUCK.clean_level(d.get("help_level", ""))
	game_speed = GAME_SPEED.clean(float(d.get("game_speed", 1.0)))
	ff_hint_shown = int(d.get("ff_hint_shown", 0))
	hover_text_large = bool(d.get("hover_text_large", false))
	key_labels = bool(d.get("key_labels", true))
	item_words = str(d.get("item_words", "auto"))
	if not (item_words in ["auto", "on", "off"]):
		item_words = "auto"
	manual_spin = bool(d.get("manual_spin", false))
	fight_keys = KEY_BINDS.clean(d.get("fight_keys", {}))
	KEY_BINDS.use(fight_keys)
	muted = bool(d.get("muted", false))
	text_size = COMFORT.clean_text_size(int(d.get("text_size", 0)))
	talk_speed = COMFORT.clean_talk_speed(int(d.get("talk_speed", COMFORT.TALK_NORMAL)))
	screen_shake = bool(d.get("screen_shake", true))


func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({
		"version": 2,
		"master": master_lin,
		"music": music_lin,
		"ambience": ambience_lin,
		"sfx": sfx_lin,
		"ui": ui_lin,
		"cutscene_autoplay": cutscene_autoplay,
		"death_ask": death_ask,
		"help_level": help_level,
		"game_speed": game_speed,
		"ff_hint_shown": ff_hint_shown,
		"hover_text_large": hover_text_large,
		"key_labels": key_labels,
		"item_words": item_words,
		"manual_spin": manual_spin,
		"fight_keys": KEY_BINDS.clean(fight_keys),
		"muted": muted,
		"text_size": text_size,
		"talk_speed": talk_speed,
		"screen_shake": screen_shake,
	}))


func _homunculus_fuse_streams() -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for hz in [392.0, 523.25, 659.25, 784.0]:
		var stream: AudioStream = _make_homunculus_fuse_chirp(float(hz))
		if stream != null:
			out.append(stream)
	return out


## Short alchemy chirp: soft inharmonic ping that snaps (CC0 procedural).
func _make_homunculus_fuse_chirp(hz: float, dur: float = 0.28) -> AudioStream:
	var rate: int = 22050
	var n: int = int(rate * dur)
	if n <= 0:
		return null
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t: float = float(i) / float(rate)
		var env: float = exp(-t * 14.0)
		var wobble: float = 1.0 + 0.08 * sin(t * 40.0)
		var sample: float = sin(TAU * hz * wobble * t) * 0.45
		sample += sin(TAU * hz * 1.5 * t) * 0.18
		sample += sin(TAU * hz * 2.2 * t) * 0.08
		sample *= env
		var s: int = int(clamp(sample, -1.0, 1.0) * 32767.0)
		data[i * 2] = s & 0xFF
		data[i * 2 + 1] = (s >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream


## Rubber Vest bounce: elastic spring-thump + rising boing (CC0 procedural).
func _rubber_bounce_streams() -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for hz in [196.0, 220.0, 247.0]:
		var stream: AudioStream = _make_rubber_bounce(float(hz))
		if stream != null:
			out.append(stream)
	return out


## Blood Bank deposit: vault dial click + soft crimson pulse (CC0 procedural).
func _blood_vault_deposit_streams() -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for hz in [147.0, 165.0, 185.0]:
		var stream: AudioStream = _make_blood_vault_deposit(float(hz))
		if stream != null:
			out.append(stream)
	return out


## Blood Bank Defeat slam: heavy vault door thud (CC0 procedural).
func _blood_vault_slam_streams() -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for hz in [55.0, 62.0, 70.0]:
		var stream: AudioStream = _make_blood_vault_slam(float(hz))
		if stream != null:
			out.append(stream)
	return out


func _make_blood_vault_deposit(hz: float, dur: float = 0.18) -> AudioStream:
	var rate: int = 22050
	var n: int = int(rate * dur)
	if n <= 0:
		return null
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t: float = float(i) / float(rate)
		var attack: float = clampf(t / 0.004, 0.0, 1.0)
		var env: float = exp(-t * 22.0)
		## Soft dial tick + higher metallic overtone.
		var sample: float = sin(TAU * hz * t) * 0.42
		sample += sin(TAU * hz * 2.1 * t) * 0.18
		sample += sin(TAU * hz * 4.0 * t) * 0.08 * exp(-t * 40.0)
		var noise: float = (randf() * 2.0 - 1.0) * 0.05 * exp(-t * 55.0)
		sample = (sample + noise) * attack * env * 0.7
		sample = clampf(sample, -1.0, 1.0)
		var s16: int = int(round(sample * 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


func _make_blood_vault_slam(hz: float, dur: float = 0.36) -> AudioStream:
	var rate: int = 22050
	var n: int = int(rate * dur)
	if n <= 0:
		return null
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t: float = float(i) / float(rate)
		var attack: float = clampf(t / 0.008, 0.0, 1.0)
		var env: float = exp(-t * 9.0) + 0.25 * exp(-maxf(0.0, t - 0.04) * 14.0)
		## Low vault body + iron latch clang.
		var sample: float = sin(TAU * hz * t) * 0.55
		sample += sin(TAU * hz * 0.5 * t) * 0.28
		sample += sin(TAU * (hz * 3.2 + 40.0) * t) * 0.16 * exp(-t * 18.0)
		var noise: float = (randf() * 2.0 - 1.0) * 0.12 * exp(-t * 28.0)
		sample = (sample + noise) * attack * env * 0.78
		sample = clampf(sample, -1.0, 1.0)
		var s16: int = int(round(sample * 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


## Rubbery deflect: low thump body + fast upward pitch bend (boing).
func _make_rubber_bounce(hz: float, dur: float = 0.32) -> AudioStream:
	var rate: int = 22050
	var n: int = int(rate * dur)
	if n <= 0:
		return null
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t: float = float(i) / float(rate)
		## Soft attack so the strike is not a click.
		var attack: float = clampf(t / 0.006, 0.0, 1.0)
		## Fast decay envelope with a second soft rebound bump.
		var env: float = exp(-t * 11.0) + 0.35 * exp(-maxf(0.0, t - 0.055) * 16.0)
		## Pitch springs up quickly (classic cartoon boing).
		var bend: float = 1.0 + 1.55 * exp(-t * 18.0)
		var sample: float = sin(TAU * hz * bend * t) * 0.52
		sample += sin(TAU * hz * 0.5 * bend * t) * 0.28
		sample += sin(TAU * hz * 2.15 * bend * t) * 0.12
		## Soft noise body for the rubber thump.
		var noise: float = (randf() * 2.0 - 1.0) * 0.08 * exp(-t * 40.0)
		sample = (sample + noise) * attack * env * 0.72
		sample = clampf(sample, -1.0, 1.0)
		var s16: int = int(round(sample * 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


## Swear Jar beat 1: short comic swear / grawlix bleep (CC0 procedural).
func _comic_bleep_streams() -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for hz in [880.0, 988.0, 1046.5]:
		var stream: AudioStream = _make_comic_bleep(float(hz))
		if stream != null:
			out.append(stream)
	return out


func _make_comic_bleep(hz: float, dur: float = 0.18) -> AudioStream:
	var rate: int = 22050
	var n: int = int(rate * dur)
	if n <= 0:
		return null
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t: float = float(i) / float(rate)
		var attack: float = clampf(t / 0.004, 0.0, 1.0)
		var env: float = exp(-t * 22.0)
		## Two quick squawk steps (cartoon swear / grumble).
		var step: float = hz if t < 0.07 else hz * 0.72
		var sample: float = sin(TAU * step * t) * 0.55
		sample += sin(TAU * step * 1.7 * t) * 0.18
		sample += (randf() * 2.0 - 1.0) * 0.05 * exp(-t * 50.0)
		sample = clampf(sample * attack * env, -1.0, 1.0)
		var s16: int = int(round(sample * 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav


## Swear Jar beat 2: metallic silver-coin-in-jar clink (CC0 procedural).
func _coin_clink_streams() -> Array[AudioStream]:
	var out: Array[AudioStream] = []
	for hz in [1480.0, 1660.0, 1760.0]:
		var stream: AudioStream = _make_coin_clink(float(hz))
		if stream != null:
			out.append(stream)
	return out


func _make_coin_clink(hz: float, dur: float = 0.28) -> AudioStream:
	var rate: int = 22050
	var n: int = int(rate * dur)
	if n <= 0:
		return null
	var data := PackedByteArray()
	data.resize(n * 2)
	var partials: Array = [
		{"m": 1.0, "a": 1.0, "d": 16.0},
		{"m": 2.05, "a": 0.55, "d": 22.0},
		{"m": 3.4, "a": 0.28, "d": 30.0},
		{"m": 5.1, "a": 0.12, "d": 40.0},
	]
	for i in range(n):
		var t: float = float(i) / float(rate)
		var attack: float = clampf(t / 0.0025, 0.0, 1.0)
		var sample: float = 0.0
		for p in partials:
			var m: float = float(p["m"])
			var a: float = float(p["a"])
			var d: float = float(p["d"])
			sample += a * sin(TAU * hz * m * t) * exp(-d * t)
		## Soft glass-on-metal body for the jar catch.
		sample += sin(TAU * hz * 0.45 * t) * 0.12 * exp(-t * 18.0)
		sample = clampf(sample * attack * 0.62, -1.0, 1.0)
		var s16: int = int(round(sample * 32767.0))
		data[i * 2] = s16 & 0xFF
		data[i * 2 + 1] = (s16 >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	return wav
