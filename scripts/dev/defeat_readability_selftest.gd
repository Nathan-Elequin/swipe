extends SceneTree
## Defeat screen readability: What You Gained sits on an opaque parchment plate,
## mid-fight Nib tips / pointers dismiss on death, and Nib side-dock stays on screen.
## Run:
##   godot --headless --path . --script res://scripts/dev/defeat_readability_selftest.gd
## Expect DEFEAT_READABILITY_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const W := preload("res://scripts/will_rules.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const COPY := preload("res://scripts/player_copy.gd")

var lib
var main: Node
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("DEFEAT_READABILITY_FAIL")
		quit(1)
		return
	main = lib.main
	main.home_cabin._save_path_override = "user://defeat_readability_selftest.json"
	main._playtest_middle()
	for i in 30:
		await process_frame

	_check("dismiss helper exists", main.has_method("_dismiss_overlays_for_defeat"))
	_check("gains plate helper exists", main.defeat_spotlight != null and main.defeat_spotlight.has_method("gains_has_readable_plate"))

	## Stage a first-dungeon fight and open the New! Nib lesson (the live cover bug).
	main._campaign.rules["will"]["on"] = true
	main._campaign.state.will = W.blank()
	await _set_out()
	_check("fight staged", lib.stage(["dire_wolf", "goblin", "ogre"], "dire_wolf", ["shield"]))
	main.in_delve = true
	main.in_tutorial = false
	main.dungeon_index = 1
	main.dungeons_cleared = 0
	main.hp = 1
	main.blk = 0

	await _open_new_mark_lesson()
	_check("Nib lesson is open before death", _lesson_open())

	Engine.time_scale = 12.0
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
	var spot = main.defeat_spotlight
	_check("defeat spotlight exists", spot != null)
	if spot == null:
		_finish()
		return

	main._player_down(false, "monster")
	var settled := false
	var deadline_ms: int = Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < deadline_ms:
		if spot.visible and spot.buttons_ready() and str(main.phase) == "defeat":
			settled = true
			break
		await process_frame
	_check("live defeat settled", settled)
	_check("Nib lesson dismissed on death", not _lesson_open())
	_check("run lesson pointer cleared", not _pointer_live())

	for sz in [Vector2(1680, 1040), Vector2(1280, 800), Vector2(1920, 1080)]:
		await _assert_readable(spot, sz)

	## Reduce Motion: same plate + stack.
	if main.settings_ui != null and "reduce_motion" in main.settings_ui:
		main.settings_ui.reduce_motion = true
	spot.dismiss()
	await process_frame
	spot.configure_gains({"will_points": 8, "unlocks": ["Helmet", "Skeleton"]})
	await spot.play_sequence(main.wheel_view, main.art)
	_check("reduce-motion buttons live", spot.buttons_ready())
	await _assert_readable(spot, Vector2(1680, 1040))

	## Side-dock Nib alone must stay fully on screen (shared cause with the cover bug).
	await _assert_nib_on_screen(Vector2(1680, 1040))
	await _assert_nib_on_screen(Vector2(1280, 800))

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://defeat_readability_selftest.json"))
	_finish()


func _assert_readable(spot, sz: Vector2) -> void:
	var root_n: Control = spot.get_node_or_null("Root") as Control
	if root_n != null:
		root_n.size = sz
	if spot.has_method("_layout"):
		spot._layout()
	for _i in 3:
		await process_frame
	if spot.has_method("_layout"):
		spot._layout()
	await process_frame

	_check("gains plate opaque @ %dx%d" % [int(sz.x), int(sz.y)], spot.gains_has_readable_plate())
	var gains: Control = root_n.find_child("GainsStrip", true, false) as Control if root_n else null
	_check("GainsStrip present @ %dx%d" % [int(sz.x), int(sz.y)], gains != null and gains is PanelContainer)
	if gains != null:
		var gr: Rect2 = gains.get_global_rect()
		_check("gains non-empty @ %dx%d" % [int(sz.x), int(sz.y)], gr.size.x > 40.0 and gr.size.y > 24.0)
		_check("gains alpha @ %dx%d" % [int(sz.x), int(sz.y)], gains.modulate.a > 0.9)
		## Ink on parchment — not cream text meant for a dark void.
		var title: Label = root_n.find_child("GainsTitle", true, false) as Label
		var will: Label = root_n.find_child("GainsWill", true, false) as Label
		if title != null:
			var tc: Color = title.get_theme_color("font_color")
			_check("gains title ink @ %dx%d" % [int(sz.x), int(sz.y)], tc.r < 0.55 and tc.g < 0.45 and tc.b < 0.35)
		if will != null and will.visible and will.text.strip_edges() != "":
			var wc: Color = will.get_theme_color("font_color")
			_check("gains will not cream-on-void @ %dx%d" % [int(sz.x), int(sz.y)], not (wc.r > 0.85 and wc.g > 0.75 and wc.b > 0.55))

	var buttons: Node = root_n.find_child("Buttons", true, false) if root_n != null else null
	_check("button stack present @ %dx%d" % [int(sz.x), int(sz.y)], buttons != null)
	if buttons == null or buttons.get_child_count() < 3:
		return
	var delve: Control = buttons.get_child(0) as Control
	var mid: Control = buttons.get_child(1) as Control
	var home: Control = buttons.get_child(2) as Control
	_check("Delve clickable @ %dx%d" % [int(sz.x), int(sz.y)], delve is BaseButton and not (delve as BaseButton).disabled)
	_check("distinct Y stack @ %dx%d" % [int(sz.x), int(sz.y)],
		absf(delve.get_global_rect().position.y - mid.get_global_rect().position.y) > 8.0
		and absf(mid.get_global_rect().position.y - home.get_global_rect().position.y) > 8.0
	)
	## Delve Again stays above the gains plate and remains the first action.
	_check("Delve above gains @ %dx%d" % [int(sz.x), int(sz.y)],
		delve.get_global_rect().position.y < mid.get_global_rect().position.y
	)


func _assert_nib_on_screen(sz: Vector2) -> void:
	COPY.reload()
	var host := Control.new()
	host.size = sz
	root.add_child(host)
	var dialog = load("res://scripts/cabin/cabin_dialog.gd").new()
	host.add_child(dialog)
	dialog.setup(null)
	dialog.set_side_dock(true)
	dialog.say(["nib.lesson.new_mark"], [], {}, {})
	await process_frame
	await process_frame
	if dialog.get("_typing") == true:
		dialog.set("_shown", str(dialog.get("_full")).length())
		dialog.set("_typing", false)
	## Explicit view size: headless viewport often stays at the project default.
	if dialog.has_method("_layout_tutorial_talk"):
		dialog._layout_tutorial_talk(sz, false, true)
	await process_frame
	var box: Control = dialog.get("_box")
	_check("nib box present @ %dx%d" % [int(sz.x), int(sz.y)], box != null)
	if box != null:
		var pad := 15.5
		_check("nib left on screen @ %dx%d" % [int(sz.x), int(sz.y)], box.position.x >= pad)
		_check("nib right on screen @ %dx%d" % [int(sz.x), int(sz.y)], box.position.x + box.size.x <= sz.x - pad)
		_check("nib top on screen @ %dx%d" % [int(sz.x), int(sz.y)], box.position.y >= pad)
		_check("nib bottom on screen @ %dx%d" % [int(sz.x), int(sz.y)], box.position.y + box.size.y <= sz.y - pad)
	dialog.dismiss()
	host.queue_free()
	await process_frame


func _open_new_mark_lesson() -> void:
	## Force the same side-dock talk plate used for the New! lesson in a real run.
	if main._run_lesson_dialog == null:
		main._run_lesson_dialog = preload("res://scripts/cabin/cabin_dialog.gd").new()
		if main.home_cabin != null:
			main._run_lesson_dialog.setup(main.home_cabin)
		main._run_lesson_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
		main._run_lesson_dialog.z_index = 200
		main.add_child(main._run_lesson_dialog)
	if main._run_lesson_dialog.has_method("set_side_dock"):
		main._run_lesson_dialog.set_side_dock(true)
	main._run_lesson_dialog.say(["nib.lesson.new_mark"], [], {}, {})
	await process_frame
	await process_frame
	await process_frame


func _lesson_open() -> bool:
	var d = main._run_lesson_dialog
	if d == null or not is_instance_valid(d):
		return false
	if d.has_method("is_open"):
		return bool(d.is_open())
	return bool(d.visible)


func _pointer_live() -> bool:
	var ptr = main._run_lesson_pointer
	if ptr == null or not is_instance_valid(ptr):
		return false
	if ptr.has_method("is_active"):
		return bool(ptr.is_active())
	return bool(ptr.visible) if ptr is CanvasItem else false


func _set_out() -> void:
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	main.in_delve = true
	main.dungeons_cleared = 0
	await process_frame


func _check(what: String, ok: bool) -> void:
	if ok:
		print("ok  ", what)
		return
	failed = true
	print("FAIL ", what)


func _finish() -> void:
	print("DEFEAT_READABILITY_FAIL" if failed else "DEFEAT_READABILITY_OK")
	quit(1 if failed else 0)
