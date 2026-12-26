extends SceneTree
## Wave C monster redesigns (2026-12-26): headless-pole Scaredcrow, Goblin, Phoenix Egg
## (board-matched hatch) and Bushido — 6-frame slash (base + f0–f5), facing/wheel idle, breathe,
## extra portraits, smooth 60 ms / peak-hold 160 ms slash pacing, and each monster's
## own cut-in sound (assets/sfx/<id>_slash.ogg) with the older ability sound as the
## fallback. Also: native canvas sizes, hard-edged alpha, the sound map rows, and no
## retired rank words in the files this wave adds.
## Run: godot --headless --path . --script res://scripts/dev/wave3c_monster_redesigns_selftest.gd
## Expect WAVE3C_MONSTER_REDESIGNS_OK.

const OK_MARK := "WAVE3C_MONSTER_REDESIGNS_OK"
const FAIL_MARK := "WAVE3C_MONSTER_REDESIGNS_FAIL"
const IDS: Array[String] = ["scaredcrow", "goblin", "phoenix_egg", "bushido"]
## Redesigns wired before this wave: their pacing must not move.
const EARLIER_IDS: Array[String] = [
	"martyr", "fairy", "prism", "barkeep", "merchant", "kobold_trapper",
	"admirer", "wraith", "ohhhhhgr",
	"poison_frog", "fungal_colony", "rust_bucket",
]
## Native canvas: cut-in plates and the portrait are 64 px, facing and wheel plates 48 px.
const BIG_PX := 64
const SEAT_PX := 48
## Cut-in sounds sit 6 dB under file level, the same as Wave A and Wave B.
const SLASH_DB := -6.0
const SFX_MAP_PATH := "res://data/sfx-map.json"
const REQUEST_PATH := "res://playtest/repot/inbox/REQ-20261226-wave3c-scaredcrow-goblin-egg-bushido.md"
const SELF_PATH := "res://scripts/dev/wave3c_monster_redesigns_selftest.gd"
const SLASH := preload("res://scripts/ability_slash.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const AUDIO_FX := preload("res://scripts/audio_fx.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	await process_frame
	_check_png_pack()
	_check_png_pixels()
	_check_import_nearest()
	_check_frame_resolve()
	_check_timing()
	_check_sfx_files()
	_check_sfx_map_rows()
	_check_retired_words()
	await _check_sfx_playback()
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("PASS %s" % label)
		return
	failed = true
	if detail == "":
		print("FAIL %s" % label)
	else:
		print("FAIL %s: %s" % [label, detail])


func _slash_paths_for(id: String) -> Array[String]:
	var out: Array[String] = []
	out.append("res://assets/dungeon/anim/slash/%s_slash_base.png" % id)
	for i in range(0, 6):
		out.append("res://assets/dungeon/anim/slash/%s_slash_f%d.png" % [id, i])
	return out


func _paths_for(id: String) -> Array[String]:
	var out: Array[String] = _slash_paths_for(id)
	for i in range(0, 4):
		out.append("res://assets/dungeon/anim/facing/%s_facing_idle_f%d.png" % [id, i])
	out.append("res://assets/dungeon/anim/wheel/%s_wheel_base.png" % id)
	out.append("res://assets/dungeon/anim/wheel/%s_wheel_breathe_f0.png" % id)
	out.append("res://assets/dungeon/anim/wheel/%s_wheel_breathe_f1.png" % id)
	for i in range(0, 4):
		out.append("res://assets/dungeon/anim/wheel/%s_wheel_idle_f%d.png" % [id, i])
	out.append("res://assets/dungeon/extra/%s.png" % id)
	return out


func _want_px(path: String) -> int:
	if path.find("/anim/slash/") >= 0 or path.find("/dungeon/extra/") >= 0:
		return BIG_PX
	return SEAT_PX


## Each plate at its native size, with hard-edged alpha (every pixel fully clear or
## fully solid, as pixel art shown with Nearest must be) and something drawn on it.
func _check_png_pixels() -> void:
	var total := 0
	for id in IDS:
		for p in _paths_for(id):
			var img := Image.new()
			if img.load(p) != OK:
				continue
			total += 1
			var name := String(p).get_file()
			var px: int = _want_px(p)
			_check(
				"png.native_size.%s" % name,
				img.get_width() == px and img.get_height() == px,
				"%dx%d, want %dx%d" % [img.get_width(), img.get_height(), px, px]
			)
			_check("png.has_alpha.%s" % name, img.detect_alpha() != Image.ALPHA_NONE, "")
			img.convert(Image.FORMAT_RGBA8)
			var data: PackedByteArray = img.get_data()
			var solid := 0
			var soft := 0
			for i in range(3, data.size(), 4):
				var a: int = data[i]
				if a == 255:
					solid += 1
				elif a != 0:
					soft += 1
			_check("png.binary_alpha.%s" % name, soft == 0, "%d soft pixels" % soft)
			## A real drawing, not a blank or a filled square.
			var all_px: int = px * px
			_check(
				"png.drawn.%s" % name,
				solid > all_px / 20 and solid < all_px,
				"%d solid of %d" % [solid, all_px]
			)
	_check("png.total_76", total == 76, str(total))


func _sfx_path(id: String) -> String:
	return "res://assets/sfx/%s_slash.ogg" % id


func _check_png_pack() -> void:
	for id in IDS:
		var paths: Array[String] = _paths_for(id)
		## slash base+f0..f5 (7) + facing f0..f3 (4) + wheel base/breathe×2/idle×4 (7) + extra (1) = 19
		_check("png.count.%s" % id, paths.size() == 19, str(paths.size()))
		for p in paths:
			var img := Image.new()
			var err: Error = img.load(p)
			_check("png.exists.%s" % String(p).get_file(), err == OK, "err=%s" % err)
			if err != OK:
				continue
			_check(
				"png.nonempty.%s" % String(p).get_file(),
				img.get_width() > 0 and img.get_height() > 0,
				"%dx%d" % [img.get_width(), img.get_height()]
			)
		## Every slash plate is one canvas size, so the portrait does not jump mid cut-in.
		var want := Vector2i.ZERO
		for p in _slash_paths_for(id):
			var img := Image.new()
			if img.load(p) != OK:
				continue
			var got := Vector2i(img.get_width(), img.get_height())
			if want == Vector2i.ZERO:
				want = got
			_check("png.slash_same_canvas.%s" % String(p).get_file(), got == want, "%s vs %s" % [got, want])


## The slash frames new in this wave (f4 and f5; only f5 for Phoenix Egg and Bushido)
## must carry the same import settings
## as the f0..f3 plates that were already in the game.
func _import_params(path: String) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(path + ".import") != OK:
		return {}
	var out: Dictionary = {}
	if cfg.has_section("params"):
		for k in cfg.get_section_keys("params"):
			out[k] = cfg.get_value("params", k)
	return out


func _check_import_nearest() -> void:
	for id in IDS:
		for p in _paths_for(id):
			var imp := String(p) + ".import"
			_check("import.exists.%s" % String(p).get_file(), FileAccess.file_exists(imp), "")
			if not FileAccess.file_exists(imp):
				continue
			var txt := FileAccess.get_file_as_string(imp)
			_check(
				"import.no_mips.%s" % String(p).get_file(),
				txt.find("mipmaps/generate=true") < 0 and txt.find("mipmaps/generate=false") >= 0,
				""
			)
			_check(
				"import.uid.%s" % String(p).get_file(),
				txt.find("uid=\"uid://") >= 0 and txt.find("source_file=\"%s\"" % p) >= 0,
				""
			)
			_check(
				"import.compressed_tex.%s" % String(p).get_file(),
				txt.find("type=\"CompressedTexture2D\"") >= 0,
				""
			)
			_check(
				"import.lossless.%s" % String(p).get_file(),
				txt.find("compress/mode=0") >= 0,
				""
			)
		var ref: Dictionary = _import_params("res://assets/dungeon/anim/slash/%s_slash_f0.png" % id)
		_check("import.f0_params.%s" % id, not ref.is_empty(), "")
		for i in range(1, 6):
			var got: Dictionary = _import_params("res://assets/dungeon/anim/slash/%s_slash_f%d.png" % [id, i])
			_check("import.same_as_f0.%s_slash_f%d" % [id, i], not got.is_empty() and got == ref, str(got))


func _check_frame_resolve() -> void:
	var art = DUNGEON_ART.new()
	for id in IDS:
		var slash: Array = art.monster_slash_frames(id) if art.has_method("monster_slash_frames") else []
		_check("resolve.%s.slash_f0_f5" % id, slash.size() == 6, "got %d" % slash.size())
		for i in range(mini(6, slash.size())):
			_check(
				"resolve.%s.slash_tex_f%d" % [id, i],
				slash[i] is Texture2D and slash[i] != null,
				""
			)
		var base_path: String = "res://assets/dungeon/anim/slash/%s_slash_base.png" % id
		var base_tex: Texture2D = load(base_path) as Texture2D
		_check("resolve.%s.slash_base" % id, base_tex != null, base_path)

		var facing: Array = art.monster_facing_idle(id) if art.has_method("monster_facing_idle") else []
		if facing.is_empty() and art.has_method("monster_idle"):
			facing = art.monster_idle(id)
		_check("resolve.%s.facing_idle_f0_f3" % id, facing.size() >= 4, "got %d" % facing.size())

		var wheel: Array = art.monster_wheel_frames(id) if art.has_method("monster_wheel_frames") else []
		_check("resolve.%s.wheel_idle_f0_f3" % id, wheel.size() >= 4, "got %d" % wheel.size())

		var breathe0: Texture2D = load("res://assets/dungeon/anim/wheel/%s_wheel_breathe_f0.png" % id) as Texture2D
		var breathe1: Texture2D = load("res://assets/dungeon/anim/wheel/%s_wheel_breathe_f1.png" % id) as Texture2D
		_check("resolve.%s.breathe_f0" % id, breathe0 != null, "")
		_check("resolve.%s.breathe_f1" % id, breathe1 != null, "")

		var wheel_base: Texture2D = load("res://assets/dungeon/anim/wheel/%s_wheel_base.png" % id) as Texture2D
		_check("resolve.%s.wheel_base" % id, wheel_base != null, "")

		var extra: Texture2D = load("res://assets/dungeon/extra/%s.png" % id) as Texture2D
		_check("resolve.%s.extra_portrait" % id, extra != null, "")


func _check_timing() -> void:
	var slash_node: Control = SLASH.new()
	root.add_child(slash_node)
	for id in IDS + EARLIER_IDS:
		slash_node.card_id = id
		for i in range(0, 5):
			_check(
				"timing.unit.%s.f%d_smooth" % [id, i],
				is_equal_approx(slash_node._slash_frame_ms(i), 60.0),
				"got %s" % slash_node._slash_frame_ms(i)
			)
		_check(
			"timing.unit.%s.f5_hold" % id,
			is_equal_approx(slash_node._slash_frame_ms(5), 160.0),
			"got %s" % slash_node._slash_frame_ms(5)
		)

	## Damsel's 9-frame pacing must stay intact beside the 6-frame path.
	slash_node.card_id = "damsel_in_distress"
	for i in range(0, 8):
		_check(
			"timing.unit.damsel_f%d" % i,
			is_equal_approx(slash_node._slash_frame_ms(i), 50.0),
			"got %s" % slash_node._slash_frame_ms(i)
		)
	_check(
		"timing.unit.damsel_f8",
		is_equal_approx(slash_node._slash_frame_ms(8), 160.0),
		"got %s" % slash_node._slash_frame_ms(8)
	)
	_check("timing.damsel_hold", is_equal_approx(SLASH.DAMSEL_HOLD_MS, 220.0), str(SLASH.DAMSEL_HOLD_MS))

	## Every other monster keeps FRAME_MS on every frame.
	for other in ["skeleton", "ogre", "vampire", "devoted", "god_of_empathy"]:
		slash_node.card_id = other
		for i in range(0, 6):
			_check(
				"timing.unit.default.%s.f%d" % [other, i],
				is_equal_approx(slash_node._slash_frame_ms(i), SLASH.FRAME_MS),
				"got %s" % slash_node._slash_frame_ms(i)
			)
	_check("timing.frame_ms_unchanged", is_equal_approx(SLASH.FRAME_MS, 70.0), str(SLASH.FRAME_MS))
	if slash_node.get_parent() != null:
		slash_node.get_parent().remove_child(slash_node)
	slash_node.free()


func _check_sfx_files() -> void:
	for id in IDS:
		var p: String = _sfx_path(id)
		_check("sfx.file.%s" % id, FileAccess.file_exists(p), p)
		var imp: String = p + ".import"
		_check("sfx.import.exists.%s" % id, FileAccess.file_exists(imp), imp)
		if FileAccess.file_exists(imp):
			var txt := FileAccess.get_file_as_string(imp)
			_check("sfx.import.ogg_vorbis.%s" % id, txt.find("importer=\"oggvorbisstr\"") >= 0 and txt.find("type=\"AudioStreamOggVorbis\"") >= 0, "")
			_check("sfx.import.uid.%s" % id, txt.find("uid=\"uid://") >= 0 and txt.find("source_file=\"%s\"" % p) >= 0, "")
			_check("sfx.import.no_loop.%s" % id, txt.find("loop=false") >= 0 and txt.find("loop=true") < 0, "")
		_check("sfx.resource_exists.%s" % id, ResourceLoader.exists(p), p)
		var stream: AudioStream = load(p) as AudioStream
		_check("sfx.loads.%s" % id, stream != null, p)
		if stream == null:
			continue
		_check("sfx.is_ogg_vorbis.%s" % id, stream is AudioStreamOggVorbis, stream.get_class())
		var secs: float = stream.get_length()
		## A cut-in lasts about a second: a one-shot, not a bed.
		_check("sfx.length.%s" % id, secs > 0.1 and secs < 3.0, "%.3fs" % secs)
		if stream is AudioStreamOggVorbis:
			_check("sfx.one_shot.%s" % id, not (stream as AudioStreamOggVorbis).loop, "")


## The sound map row for each cut-in sound: its own file, the SFX bus, 6 dB down.
func _check_sfx_map_rows() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SFX_MAP_PATH))
	_check("map.parses", typeof(parsed) == TYPE_DICTIONARY, "")
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var cues: Dictionary = _find_cues(parsed as Dictionary)
	for id in IDS:
		var key := "mon.slash.%s" % id
		_check("map.row.%s" % id, cues.has(key), key)
		_check("map.fallback_row.%s" % id, cues.has("mon.ability.%s" % id), "")
		if not cues.has(key):
			continue
		var row: Dictionary = cues[key]
		var paths: Array = row.get("paths", [])
		_check("map.path.%s" % id, paths.size() == 1 and str(paths[0]) == _sfx_path(id), str(paths))
		_check("map.bus.%s" % id, str(row.get("bus", "")) == "SFX", str(row.get("bus", "")))
		_check("map.db.%s" % id, is_equal_approx(float(row.get("db", 0.0)), SLASH_DB), str(row.get("db", "")))
		_check("map.no_loop.%s" % id, not bool(row.get("loop", false)), "")


## The dictionary in the sound map that holds the cue rows, wherever it is nested.
func _find_cues(d: Dictionary) -> Dictionary:
	if d.has("mon.slash.admirer"):
		return d
	for k in d:
		if typeof(d[k]) == TYPE_DICTIONARY:
			var hit: Dictionary = _find_cues(d[k])
			if not hit.is_empty():
				return hit
	return {}


## The files this wave adds must not use a retired rank word. Monster ranks are
## Minion / Elite / Boss. The words are spelled in pieces so this file passes itself.
func _check_retired_words() -> void:
	var words: Array[String] = ["Ti" + "er", "We" + "ak", "To" + "ugh", "Dea" + "dly"]
	var texts: Dictionary = {
		"selftest": FileAccess.get_file_as_string(SELF_PATH),
		"request": FileAccess.get_file_as_string(REQUEST_PATH),
	}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SFX_MAP_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		var cues: Dictionary = _find_cues(parsed as Dictionary)
		for id in IDS:
			texts["map.%s" % id] = JSON.stringify(cues.get("mon.slash.%s" % id, {}))
	for label in texts:
		var txt: String = texts[label]
		_check("words.readable.%s" % label, txt.length() > 2, "")
		for w in words:
			var re := RegEx.new()
			re.compile("(?i)\\b%ss?\\b" % w)
			_check("words.none.%s.%s" % [label, w.to_lower().substr(0, 2)], re.search(txt) == null, "")


## Fake sound player with no cut-in sounds of its own: the fallback must be chosen.
class NoSlashAudio:
	extends RefCounted
	var played: Array = []
	func play_event(cue_id: StringName, _ctx: Dictionary = {}) -> void:
		played.append(String(cue_id))
	func has_cue_streams(_cue_id: StringName) -> bool:
		return false


func _check_sfx_playback() -> void:
	var fx: Node = AUDIO_FX.new()
	root.add_child(fx)
	fx.setup()
	await process_frame
	for id in IDS:
		var own := StringName("mon.slash.%s" % id)
		var old := StringName("mon.ability.%s" % id)
		_check("cue.own_loaded.%s" % id, fx.has_cue_streams(own), "")
		_check("cue.fallback_loaded.%s" % id, fx.has_cue_streams(old), "")
		_check("cue.cutin_picks_own.%s" % id, SLASH.snap_cue(id, fx) == own, str(SLASH.snap_cue(id, fx)))
		var streams: Array = fx._cue_streams.get(String(own), [])
		var want: AudioStream = load(_sfx_path(id)) as AudioStream
		_check("cue.own_is_the_ogg.%s" % id, streams.size() == 1 and streams[0] == want, "n=%d" % streams.size())
		## Play it through the real path and find the voice that took it.
		fx.play_event(SLASH.snap_cue(id, fx))
		var voiced := false
		for p in fx._pool:
			if p is AudioStreamPlayer and (p as AudioStreamPlayer).stream == want:
				voiced = true
				_check("cue.voice_bus.%s" % id, (p as AudioStreamPlayer).bus == &"SFX", str((p as AudioStreamPlayer).bus))
		_check("cue.voice_plays.%s" % id, voiced, "")
		## Safe fallbacks: no sound player, a player without the helper's cue, a dropped file.
		_check("cue.fallback.no_audio.%s" % id, SLASH.snap_cue(id, null) == old, "")
		_check("cue.fallback.no_own_cue.%s" % id, SLASH.snap_cue(id, NoSlashAudio.new()) == old, "")
		var kept: Array = fx._cue_streams[String(own)]
		fx._cue_streams[String(own)] = []
		_check("cue.fallback.file_missing.%s" % id, SLASH.snap_cue(id, fx) == old, "")
		fx._cue_streams[String(own)] = kept
	## Monsters without their own cut-in sound keep their ability sound.
	for other in ["skeleton", "merchant", "damsel_in_distress", "devoted", "god_of_empathy"]:
		_check(
			"cue.others_untouched.%s" % other,
			SLASH.snap_cue(other, fx) == StringName("mon.ability.%s" % other),
			str(SLASH.snap_cue(other, fx))
		)
	fx.loop_stop_all(0.0)
	root.remove_child(fx)
	fx.free()
