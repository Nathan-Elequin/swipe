extends SceneTree
## Damsel in Distress slash cut-in (2026-12-26): 9-frame gasp-to-mouth-cover
## strip (base + f0–f8), smooth 50 ms pacing with f8 settle hold, title/wheel/
## facing resolve unchanged, and wheel-geometry lock.
## Run: godot --headless --path . --script res://scripts/dev/damsel_animation_rework_selftest.gd
## Expect DAMSEL_ANIMATION_REWORK_OK.

const OK_MARK := "DAMSEL_ANIMATION_REWORK_OK"
const FAIL_MARK := "DAMSEL_ANIMATION_REWORK_FAIL"
const MID := "damsel_in_distress"
const MAIN_SCENE := "res://scenes/main.tscn"
const SLASH := preload("res://scripts/ability_slash.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const PRESENTERS := preload("res://scripts/ui/title_presenters.gd")

const SLASH_PNG_PATHS: Array[String] = [
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_base.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f0.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f1.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f2.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f3.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f4.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f5.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f6.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f7.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f8.png",
]

const PNG_PATHS: Array[String] = [
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_base.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f0.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f1.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f2.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f3.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f4.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f5.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f6.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f7.png",
	"res://assets/dungeon/anim/slash/damsel_in_distress_slash_f8.png",
	"res://assets/dungeon/anim/wheel/damsel_in_distress_wheel_base.png",
	"res://assets/dungeon/anim/wheel/damsel_in_distress_wheel_breathe_f0.png",
	"res://assets/dungeon/anim/wheel/damsel_in_distress_wheel_breathe_f1.png",
	"res://assets/dungeon/anim/wheel/damsel_in_distress_wheel_idle_f0.png",
	"res://assets/dungeon/anim/wheel/damsel_in_distress_wheel_idle_f1.png",
	"res://assets/dungeon/anim/wheel/damsel_in_distress_wheel_idle_f2.png",
	"res://assets/dungeon/anim/wheel/damsel_in_distress_wheel_idle_f3.png",
	"res://assets/dungeon/anim/facing/damsel_in_distress_facing_idle_f0.png",
	"res://assets/dungeon/anim/facing/damsel_in_distress_facing_idle_f1.png",
	"res://assets/dungeon/anim/facing/damsel_in_distress_facing_idle_f2.png",
	"res://assets/dungeon/anim/facing/damsel_in_distress_facing_idle_f3.png",
	"res://assets/ui/title/presenters/damsel_in_distress_present_f0.png",
	"res://assets/ui/title/presenters/damsel_in_distress_present_f1.png",
	"res://assets/ui/title/presenters/damsel_in_distress_present_f2.png",
	"res://assets/ui/title/presenters/damsel_in_distress_present_f3.png",
	"res://assets/ui/title/presenters/damsel_in_distress_present_f4.png",
	"res://assets/ui/title/presenters/damsel_in_distress_present_f5.png",
]


var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(1680, 1040))
	await process_frame
	_check_png_pack()
	_check_import_nearest()
	_check_frame_resolve()
	_check_timing_source()
	await _check_wheel_geometry()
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


func _check_png_pack() -> void:
	_check("png.slash_count_10", SLASH_PNG_PATHS.size() == 10, str(SLASH_PNG_PATHS.size()))
	_check("png.count_27", PNG_PATHS.size() == 27, str(PNG_PATHS.size()))
	for p in PNG_PATHS:
		var img := Image.new()
		var err: Error = img.load(p)
		_check("png.exists.%s" % String(p).get_file(), err == OK, "err=%s" % err)
		if err != OK:
			continue
		_check(
			"png.size64.%s" % String(p).get_file(),
			img.get_width() == 64 and img.get_height() == 64,
			"%dx%d" % [img.get_width(), img.get_height()]
		)
		_check("png.binary_alpha.%s" % String(p).get_file(), _binary_alpha(img), "")


func _binary_alpha(img: Image) -> bool:
	## Every pixel alpha is fully clear (0) or fully opaque (255).
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var a: float = img.get_pixel(x, y).a
			var byte_a: int = int(round(a * 255.0))
			if byte_a != 0 and byte_a != 255:
				return false
	return true


func _check_import_nearest() -> void:
	for p in PNG_PATHS:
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
	var slash: Array = art.monster_slash_frames(MID) if art.has_method("monster_slash_frames") else []
	_check("resolve.slash_f0_f8", slash.size() == 9, "got %d" % slash.size())
	for i in range(mini(9, slash.size())):
		_check("resolve.slash_tex_f%d" % i, slash[i] is Texture2D and slash[i] != null, "")
	var facing: Array = art.monster_facing_idle(MID) if art.has_method("monster_facing_idle") else []
	if facing.is_empty() and art.has_method("monster_idle"):
		facing = art.monster_idle(MID)
	_check("resolve.facing_idle_f0_f3", facing.size() >= 4, "got %d" % facing.size())
	var wheel: Array = art.monster_wheel_frames(MID) if art.has_method("monster_wheel_frames") else []
	_check("resolve.wheel_idle_f0_f3", wheel.size() >= 4, "got %d" % wheel.size())
	for f in range(6):
		var pp: String = PRESENTERS.present_path(MID, f)
		_check("resolve.present_f%d" % f, ResourceLoader.exists(pp), pp)
		var tex: Texture2D = load(pp) as Texture2D
		_check("resolve.present_tex_f%d" % f, tex != null, "")


func _check_timing_source() -> void:
	var slash_src := FileAccess.get_file_as_string("res://scripts/ability_slash.gd")
	_check("timing.damsel_hold_const", slash_src.find("DAMSEL_HOLD_MS") >= 0, "")
	_check("timing.slash_frame_ms", slash_src.find("func _slash_frame_ms(") >= 0, "")
	_check("timing.damsel_card_id", slash_src.find("damsel_in_distress") >= 0, "")
	_check("timing.gasp_mouth_cover_comment", slash_src.find("gasp-to-mouth-cover") >= 0, "")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("timing.damsel_resolve", main_src.find("func _damsel_resolve(") >= 0, "")
	## Link telegraph must run before self-hits so peak pose overlaps radiate lines.
	var resolve_i: int = main_src.find("func _damsel_resolve(")
	var self_hits_i: int = main_src.find("var self_hits:", resolve_i)
	var radiate_i: int = main_src.find("_radiate_line(", resolve_i)
	_check(
		"timing.links_before_self_hits",
		resolve_i >= 0 and radiate_i >= 0 and self_hits_i >= 0 and radiate_i < self_hits_i,
		"radiate=%d self_hits=%d" % [radiate_i, self_hits_i]
	)
	var wheel_src := FileAccess.get_file_as_string("res://scripts/boss_wheel.gd")
	_check("wheel.breathe_bob_off", wheel_src.find("func _breathe_bob(_i: int) -> bool:") >= 0, "")
	_check("wheel.spin_duration_locked", wheel_src.find("const SPIN_DURATION := 1.56") >= 0, "")
	## Unit: Damsel f0–f7 smooth 50 ms; f8 shock-clutch settle 160 ms.
	var slash_node: Control = SLASH.new()
	root.add_child(slash_node)
	slash_node.card_id = MID
	for i in range(0, 8):
		_check(
			"timing.unit.f%d_smooth" % i,
			is_equal_approx(slash_node._slash_frame_ms(i), 50.0),
			"got %s" % slash_node._slash_frame_ms(i)
		)
	_check("timing.unit.f8_settle", is_equal_approx(slash_node._slash_frame_ms(8), 160.0), "")
	_check(
		"timing.unit.settle_gt_smooth",
		slash_node._slash_frame_ms(8) > slash_node._slash_frame_ms(0) * 2.0,
		""
	)
	_check("timing.unit.hold_ms", is_equal_approx(SLASH.DAMSEL_HOLD_MS, 220.0), "")
	slash_node.card_id = "goblin"
	_check("timing.unit.default_frame", is_equal_approx(slash_node._slash_frame_ms(0), SLASH.FRAME_MS), "")
	if slash_node.get_parent() != null:
		slash_node.get_parent().remove_child(slash_node)
	slash_node.free()


func _check_wheel_geometry() -> void:
	change_scene_to_file(MAIN_SCENE)
	var main: Node = null
	for _i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("geom.main_boots", main != null, "")
	if main == null:
		return
	for _j in 20:
		await process_frame
	paused = false
	var staged: String = str(main.qa_staging_fight(["damsel_in_distress", "goblin", "wizard"], "damsel_in_distress", ["shield"], false))
	_check("geom.fight_staged", staged.begins_with("ok"), staged)
	main.in_tutorial = false
	for _k in 6:
		await process_frame
	_check("geom.wheel_exists", main.wheel_view != null, "")
	if main.wheel_view == null:
		return
	var before: Rect2 = main.wheel_view.get_global_rect()
	## Damsel ability presentation — cut-in layout only; wheel must not move/resize.
	if main.ability_slash != null and main.ability_slash.has_method("apply_rank_look"):
		main.ability_slash.visible = true
		main.ability_slash.size = Vector2(1680, 1040)
		main.ability_slash.global_position = Vector2.ZERO
		main.ability_slash._cutin_active = true
		main.ability_slash.card_id = MID
		main.ability_slash.apply_rank_look(3, "Damsel in Distress", "Distress Signal", false)
		if main.art != null and main.art.has_method("monster_slash_frames"):
			main.ability_slash._frame_texs = main.art.monster_slash_frames(MID)
			_check(
				"geom.slash_frames_9",
				main.ability_slash._frame_texs.size() == 9,
				"got %d" % main.ability_slash._frame_texs.size()
			)
			main.ability_slash._prepare_portrait()
		for _n in 8:
			await process_frame
		var mid: Rect2 = main.wheel_view.get_global_rect()
		_check("geom.wheel_unchanged_during_damsel_setup", _rect_near(before, mid), "%s vs %s" % [before, mid])
		if main.ability_slash.has_method("_blank_banner"):
			main.ability_slash._blank_banner()
		for _o in 4:
			await process_frame
		var after: Rect2 = main.wheel_view.get_global_rect()
		_check("geom.wheel_unchanged_after_damsel_setup", _rect_near(before, after), "%s vs %s" % [before, after])
	else:
		_check("geom.slash_ready", false, "ability_slash missing apply_rank_look")
	## Source hard rule still true: breathe bob never lifts seats.
	if main.wheel_view.has_method("_breathe_bob"):
		_check("geom.breathe_bob_false", main.wheel_view._breathe_bob(0) == false, "")


func _rect_near(a: Rect2, b: Rect2) -> bool:
	return absf(a.position.x - b.position.x) < 1.0 \
		and absf(a.position.y - b.position.y) < 1.0 \
		and absf(a.size.x - b.size.x) < 1.0 \
		and absf(a.size.y - b.size.y) < 1.0
