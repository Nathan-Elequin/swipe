extends SceneTree
## Merchant + Kobold Trapper redesign wiring (2026-12-26): 6-frame slash +
## facing/wheel/breathe/extra load, and slash peak hold on f5.
## Run: godot --headless --path . --script res://scripts/dev/merchant_trapper_redesign_selftest.gd
## Expect MERCHANT_TRAPPER_REDESIGN_OK.

const OK_MARK := "MERCHANT_TRAPPER_REDESIGN_OK"
const FAIL_MARK := "MERCHANT_TRAPPER_REDESIGN_FAIL"
const IDS: Array[String] = ["merchant", "kobold_trapper"]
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
	_check_timing_unit()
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
	var out: Array[String] = [
		"res://assets/dungeon/anim/slash/%s_slash_base.png" % id,
		"res://assets/dungeon/extra/%s.png" % id,
		"res://assets/dungeon/anim/wheel/%s_wheel_base.png" % id,
		"res://assets/dungeon/anim/wheel/%s_wheel_breathe_f0.png" % id,
		"res://assets/dungeon/anim/wheel/%s_wheel_breathe_f1.png" % id,
	]
	for i in range(6):
		out.append("res://assets/dungeon/anim/slash/%s_slash_f%d.png" % [id, i])
	for i in range(4):
		out.append("res://assets/dungeon/anim/facing/%s_facing_idle_f%d.png" % [id, i])
		out.append("res://assets/dungeon/anim/wheel/%s_wheel_idle_f%d.png" % [id, i])
	return out


func _check_png_pack() -> void:
	for id in IDS:
		var paths: Array[String] = _paths_for(id)
		for p in paths:
			var img := Image.new()
			var err: Error = img.load(p)
			_check("png.exists.%s.%s" % [id, String(p).get_file()], err == OK, "err=%s" % err)
			if err != OK:
				continue
			_check(
				"png.nonzero.%s.%s" % [id, String(p).get_file()],
				img.get_width() > 0 and img.get_height() > 0,
				"%dx%d" % [img.get_width(), img.get_height()]
			)


func _check_import_nearest() -> void:
	for id in IDS:
		for p in _paths_for(id):
			var imp := String(p) + ".import"
			_check("import.exists.%s.%s" % [id, String(p).get_file()], FileAccess.file_exists(imp), "")
			if not FileAccess.file_exists(imp):
				continue
			var txt := FileAccess.get_file_as_string(imp)
			_check(
				"import.no_mips.%s.%s" % [id, String(p).get_file()],
				txt.find("mipmaps/generate=true") < 0 and txt.find("mipmaps/generate=false") >= 0,
				""
			)
			_check(
				"import.uid.%s.%s" % [id, String(p).get_file()],
				txt.find("uid=\"uid://") >= 0 and txt.find("source_file=\"%s\"" % p) >= 0,
				""
			)
			_check(
				"import.compressed_tex.%s.%s" % [id, String(p).get_file()],
				txt.find("type=\"CompressedTexture2D\"") >= 0,
				""
			)


func _check_frame_resolve() -> void:
	var art = DUNGEON_ART.new()
	if art.has_method("setup"):
		art.setup()
	for id in IDS:
		var slash: Array = art._slash_strip(id) if art.has_method("_slash_strip") else []
		if slash.is_empty() and art.has_method("monster_slash_frames"):
			slash = art.monster_slash_frames(id)
		_check("resolve.%s.slash_f0_f5" % id, slash.size() == 6, "got %d" % slash.size())
		for i in range(mini(6, slash.size())):
			_check(
				"resolve.%s.slash_tex_f%d" % [id, i],
				slash[i] is Texture2D and slash[i] != null,
				""
			)
		var base_path := "res://assets/dungeon/anim/slash/%s_slash_base.png" % id
		var base_tex: Texture2D = load(base_path) as Texture2D
		_check("resolve.%s.slash_base" % id, base_tex != null, base_path)

		var facing: Array = art._facing_strip(id) if art.has_method("_facing_strip") else []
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


func _check_timing_unit() -> void:
	var slash_src := FileAccess.get_file_as_string("res://scripts/ability_slash.gd")
	_check("timing.slash_frame_ms", slash_src.find("func _slash_frame_ms(") >= 0, "")
	_check("timing.merchant_card_id", slash_src.find("\"merchant\"") >= 0, "")
	_check("timing.trapper_card_id", slash_src.find("\"kobold_trapper\"") >= 0, "")
	## Damsel path must stay intact (9-frame gasp→mouth-cover on tip).
	_check("timing.damsel_untouched", slash_src.find("damsel_in_distress") >= 0, "")

	var slash_node: Control = SLASH.new()
	root.add_child(slash_node)
	for id in IDS:
		slash_node.card_id = id
		for i in range(0, 5):
			_check(
				"timing.unit.%s.f%d_60" % [id, i],
				is_equal_approx(slash_node._slash_frame_ms(i), 60.0),
				"got %s" % slash_node._slash_frame_ms(i)
			)
		_check(
			"timing.unit.%s.f5_160" % id,
			is_equal_approx(slash_node._slash_frame_ms(5), 160.0),
			"got %s" % slash_node._slash_frame_ms(5)
		)
	## Default path unchanged.
	slash_node.card_id = "goblin"
	_check(
		"timing.unit.default_frame",
		is_equal_approx(slash_node._slash_frame_ms(0), SLASH.FRAME_MS),
		"got %s" % slash_node._slash_frame_ms(0)
	)
	## Damsel settle hold stays on f8 (not our ids).
	slash_node.card_id = "damsel_in_distress"
	_check(
		"timing.unit.damsel_f8_settle",
		is_equal_approx(slash_node._slash_frame_ms(8), 160.0),
		"got %s" % slash_node._slash_frame_ms(8)
	)
	if slash_node.get_parent() != null:
		slash_node.get_parent().remove_child(slash_node)
	slash_node.free()
