extends SceneTree
## Batch 2 monster redesigns (2026-12-26): Martyr, Fairy, Prism, Barkeep —
## 6-frame slash (base + f0–f5), facing/wheel idle, breathe, extra portraits,
## and smooth 60 ms / peak-hold 160 ms slash pacing.
## Run: godot --headless --path . --script res://scripts/dev/batch2_monster_redesigns_selftest.gd
## Expect BATCH2_MONSTER_REDESIGNS_OK.

const OK_MARK := "BATCH2_MONSTER_REDESIGNS_OK"
const FAIL_MARK := "BATCH2_MONSTER_REDESIGNS_FAIL"
const IDS: Array[String] = ["martyr", "fairy", "prism", "barkeep"]
const SLASH := preload("res://scripts/ability_slash.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")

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


func _paths_for(id: String) -> Array[String]:
	var out: Array[String] = []
	out.append("res://assets/dungeon/anim/slash/%s_slash_base.png" % id)
	for i in range(0, 6):
		out.append("res://assets/dungeon/anim/slash/%s_slash_f%d.png" % [id, i])
	for i in range(0, 4):
		out.append("res://assets/dungeon/anim/facing/%s_facing_idle_f%d.png" % [id, i])
	out.append("res://assets/dungeon/anim/wheel/%s_wheel_base.png" % id)
	out.append("res://assets/dungeon/anim/wheel/%s_wheel_breathe_f0.png" % id)
	out.append("res://assets/dungeon/anim/wheel/%s_wheel_breathe_f1.png" % id)
	for i in range(0, 4):
		out.append("res://assets/dungeon/anim/wheel/%s_wheel_idle_f%d.png" % [id, i])
	out.append("res://assets/dungeon/extra/%s.png" % id)
	return out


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

		var extra: Texture2D = load("res://assets/dungeon/extra/%s.png" % id) as Texture2D
		_check("resolve.%s.extra_portrait" % id, extra != null, "")


func _check_timing() -> void:
	var slash_src := FileAccess.get_file_as_string("res://scripts/ability_slash.gd")
	_check("timing.slash_frame_ms", slash_src.find("func _slash_frame_ms(") >= 0, "")
	for id in IDS:
		_check("timing.source.%s" % id, slash_src.find("\"%s\"" % id) >= 0 or slash_src.find("'%s'" % id) >= 0, "")

	var slash_node: Control = SLASH.new()
	root.add_child(slash_node)
	for id in IDS:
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

	## Damsel pacing must stay intact beside the batch-2 path.
	slash_node.card_id = "damsel_in_distress"
	_check(
		"timing.unit.damsel_f0",
		is_equal_approx(slash_node._slash_frame_ms(0), 50.0),
		"got %s" % slash_node._slash_frame_ms(0)
	)
	_check(
		"timing.unit.damsel_f8",
		is_equal_approx(slash_node._slash_frame_ms(8), 160.0),
		"got %s" % slash_node._slash_frame_ms(8)
	)

	## Default monsters keep FRAME_MS.
	slash_node.card_id = "goblin"
	_check(
		"timing.unit.default_frame",
		is_equal_approx(slash_node._slash_frame_ms(0), SLASH.FRAME_MS),
		"got %s" % slash_node._slash_frame_ms(0)
	)
	if slash_node.get_parent() != null:
		slash_node.get_parent().remove_child(slash_node)
	slash_node.free()
