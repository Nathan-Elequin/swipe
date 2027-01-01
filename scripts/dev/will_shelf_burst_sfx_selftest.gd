extends SceneTree
## Grandpa's Will shelf→strip burst + rising tick SFX (1680×1040).
## Verifies sfx-map cues/files, WillStrip slide/shake/tick hooks, 0-pt skip,
## and combat tick SFX without moving the wheel.
## Run: godot --headless --path . --script res://scripts/dev/will_shelf_burst_sfx_selftest.gd
## Expect WILL_SHELF_BURST_SFX_OK.

const WILL_STRIP := preload("res://scripts/ui/will_strip.gd")
const WILL_RULES := preload("res://scripts/will_rules.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const LIB := preload("res://scripts/dev/every_card_lib.gd")

var failed := false
var lib
var main: Node
## Cabin dock follows WillStrip.SIZE / EDGE_MARGIN (not a hard-coded width).
var _dock := Vector2.ZERO


func _initialize() -> void:
	_dock = Vector2(WILL_STRIP.dock_x(), 40)
	_sfx_map()
	await _strip_unit()
	await _main_flow()
	print("WILL_SHELF_BURST_SFX_FAIL" if failed else "WILL_SHELF_BURST_SFX_OK")
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
	else:
		print("ok ", label)


func _sfx_map() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	_check("sfx-map loads", typeof(raw) == TYPE_DICTIONARY)
	var cues: Dictionary = (raw as Dictionary).get("cues", {})
	var prefix: String = str((raw as Dictionary).get("path_prefix", "res://assets/audio/"))
	for id in ["will.tick", "will.burst_launch", "will.impact", "will.checkpoint"]:
		_check("cue %s present" % id, cues.has(id))
		if not cues.has(id):
			continue
		var cue: Dictionary = cues[id]
		var db: float = float(cue.get("db", -99))
		_check("%s audible db (≥ −8)" % id, db >= -8.0 and db <= 0.0)
		var files: Array = cue.get("files", [])
		_check("%s has files" % id, not files.is_empty())
		for f in files:
			var stem: String = str(f)
			var ogg: String = prefix.path_join(stem + ".ogg")
			var wav: String = prefix.path_join(stem + ".wav")
			var ok_file: bool = FileAccess.file_exists(ogg) or FileAccess.file_exists(wav) \
				or ResourceLoader.exists(ogg) or ResourceLoader.exists(wav)
			_check("%s file %s" % [id, stem], ok_file)


func _strip_unit() -> void:
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var strip = WILL_STRIP.new()
	host.add_child(strip)
	strip.setup()
	strip.fx_host = host
	await process_frame
	_check("dock_x matches SIZE", is_equal_approx(WILL_STRIP.dock_x(), _dock.x))
	_check("cabin dock is dock_x, 40", WILL_STRIP.docks()["cabin"] == _dock)
	_check("marks_done math", WILL_STRIP.marks_done(0.1) == 2 and WILL_STRIP.marks_done(0.55) == 11)
	strip.show_state({"share": 0.1, "gold": false, "done": false}, true)
	strip.go("cabin", true)
	_check("strip visible at cabin dock", strip.visible and strip.position == _dock and strip.is_inside_tree())
	strip.tick_sfx_hooks = 0
	## Force the reduce-motion path so headless always emits mark hooks without relying on tween frames.
	strip.reduce_motion = true
	await strip.tick({"share": 0.55, "gold": false, "done": false}, Vector2(400, 700), Callable(), Callable(), func(_m): pass)
	_check("per-tick mark hooks fired", strip.tick_sfx_hooks > 0)
	strip.reduce_motion = false
	strip.impact_shake(0.25)
	await create_timer(0.35, true, false, true).timeout
	_check("impact shake restores dock", strip.position == _dock)
	_check("impact hook counted", strip.impact_hooks >= 1)
	var lab: Label = strip.spawn_float_plus(16, Vector2(500, 600), true)
	_check("float +16 label", lab != null and is_instance_valid(lab) and lab.text == "+16")
	strip.go("off", true)
	_check("tuck hides strip", not strip.visible)
	## Combat-sized path: size stays SIZE (wheel untouched — strip-only).
	## Exact Vector2 == flakes after impact_shake float noise (~92.00003); approx is enough.
	strip.go("fight", true)
	_check(
		"fight dock size unchanged",
		is_equal_approx(strip.size.x, WILL_STRIP.SIZE.x) and is_equal_approx(strip.size.y, WILL_STRIP.SIZE.y)
	)
	strip.queue_free()
	host.queue_free()


func _main_flow() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		_check("main boot", false)
		return
	main = lib.main
	main.home_cabin._save_path_override = "user://will_shelf_burst_sfx_selftest.json"
	main._playtest_middle()
	for i in 30:
		await process_frame
	main._campaign.rules["will"]["on"] = true

	await _set_out()
	main.hotbar = [
		main._make_item("sledgehammer"), ## Rare → +16
		main._make_item("shield"), ## Common → +8
	]
	var before: int = int(main._outing["will"]["points"])
	main._will_seen = before
	main._will_visual_hold = 0
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_close(true)
	_check("shelf pts sledgehammer 16", int(main._will_shelf_pts.get("sledgehammer", -1)) == 16)
	_check("shelf pts shield 8", int(main._will_shelf_pts.get("shield", -1)) == 8)
	_check("shelf kind first for sledge", str(main._will_shelf_kind.get("sledgehammer", "")) == "first")
	_check("visual hold is 24", main._will_visual_hold == 24)
	_check("display == points − hold", main._will_display_points() == int(main._will_now().get("points", 0)) - 24)

	## Unknown 0-pt with no kind still skips (silent).
	main._will_shelf_pts["net"] = 0
	main._will_shelf_kind.erase("net")
	var hold_before: int = main._will_visual_hold
	await main._will_shelf_burst("net")
	_check("0-pt item skips burst", main._will_visual_hold == hold_before)

	## Reduce motion for snappy headless bursts.
	if "reduce_motion" in main:
		main.reduce_motion = true
	if main.home_cabin != null and "reduce_motion" in main.home_cabin:
		main.home_cabin.reduce_motion = true
	await main._will_shelf_prepare()
	_check("hall ceremony on", main._will_hall_ceremony)
	_check("strip slid in", main.will_strip != null and main.will_strip.visible and main.will_strip.dock() == "cabin")
	var seen0: int = main._will_seen
	await main._will_shelf_burst("shield")
	_check("shield advanced bar by 8", main._will_seen == seen0 + 8)
	_check("hold reduced by 8", main._will_visual_hold == 16)
	await main._will_shelf_burst("sledgehammer")
	_check("sledge advanced by 16", main._will_seen == seen0 + 24)
	_check("hold cleared", main._will_visual_hold == 0)

	if main.home_cabin != null:
		main.home_cabin._current_room = "hall"
	await main._will_shelf_finish()
	_check("ceremony off after finish", not main._will_hall_ceremony)
	_check("strip tucked in hall", main.will_strip == null or (not main.will_strip.visible) or main.will_strip.dock() == "off")
	if main.will_strip != null:
		main.will_strip.go("cabin", true)
		_check("dock restored to cabin dock", main.will_strip.position == _dock)
		main.will_strip.go("off", true)

	## Combat Will tick — wheel rect must not move/resize.
	await _set_out()
	main.in_delve = true
	main.phase = "ready"
	var wheel_rect := Rect2()
	var wheel_size := Vector2.ZERO
	if main.wheel_view != null:
		wheel_rect = main.wheel_view.get_global_rect()
		wheel_size = main.wheel_view.size
	main._will_seen = int(main._outing["will"]["points"])
	WILL_RULES.beaten(main._campaign.rules, main._outing["will"], 1)
	main._will_save()
	await main._will_sparkles_after_defeat(Vector2(840, 520))
	if main.wheel_view != null:
		_check("wheel rect unchanged", main.wheel_view.get_global_rect() == wheel_rect)
		_check("wheel size unchanged", main.wheel_view.size == wheel_size)
	_check("combat will advanced seen", main._will_seen == int(main._outing["will"]["points"]))

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://will_shelf_burst_sfx_selftest.json"))


func _set_out() -> void:
	if main._outing_open():
		main._campaign_abort()
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	main.in_delve = true
	main.dungeons_cleared = 0
	main._will_visual_hold = 0
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_hall_ceremony = false
	main._will_seen = int(main._outing.get("will", {}).get("points", 0)) if main._outing.has("will") else 0
	await process_frame
