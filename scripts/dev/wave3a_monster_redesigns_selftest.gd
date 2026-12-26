extends SceneTree
## Wave A monster redesigns (2026-12-26): Admirer, Wraith, Ohhhhhgr —
## 6-frame slash (base + f0–f5), facing/wheel idle, breathe, extra portraits,
## smooth 60 ms / peak-hold 160 ms slash pacing, and each monster's own cut-in
## sound (assets/sfx/<id>_slash.ogg) with the older ability sound as the fallback.
## Run: godot --headless --path . --script res://scripts/dev/wave3a_monster_redesigns_selftest.gd
## Expect WAVE3A_MONSTER_REDESIGNS_OK.

const OK_MARK := "WAVE3A_MONSTER_REDESIGNS_OK"
const FAIL_MARK := "WAVE3A_MONSTER_REDESIGNS_FAIL"
const IDS: Array[String] = ["admirer", "wraith", "ohhhhhgr"]
## Redesigns wired before this wave: their pacing must not move.
const EARLIER_IDS: Array[String] = ["martyr", "fairy", "prism", "barkeep", "merchant", "kobold_trapper"]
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
	_check_import_nearest()
	_check_frame_resolve()
	_check_timing()
	_check_sfx_files()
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


## The two frames new in this wave (f4, f5) must carry the same import settings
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
