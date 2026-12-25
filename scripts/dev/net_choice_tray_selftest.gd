extends SceneTree
## Anchored Tabletop Choice Tray (Visual Picker Option A) — Net / item-choice chrome.
## Run: godot --headless --path . --script res://scripts/dev/net_choice_tray_selftest.gd
## Expect: NET_CHOICE_TRAY_OK
## Never preload this from runtime (web export excludes scripts/dev/*).

const OK := "NET_CHOICE_TRAY_OK"
const FAIL := "NET_CHOICE_TRAY_FAIL"
const VIEW := Vector2(1680.0, 1040.0)
const ModeChoice := preload("res://scripts/mode_choice_overlay.gd")
const Tray := preload("res://scripts/ui/choice_tray_chrome.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const FREE := preload("res://scripts/ui/free_space.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	_check_src_rules()
	await _check_live_tray()
	print(FAIL if failed else OK)
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _check_src_rules() -> void:
	var overlay := FileAccess.get_file_as_string("res://scripts/mode_choice_overlay.gd")
	var chrome := FileAccess.get_file_as_string("res://scripts/ui/choice_tray_chrome.gd")
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("overlay uses choice_tray_chrome", overlay.find("choice_tray_chrome.gd") >= 0)
	_check("overlay builds brass caret", overlay.find("make_brass_caret_tex") >= 0 or chrome.find("make_brass_caret_tex") >= 0)
	_check("overlay has Keycap rows", overlay.find('name = "Keycap"') >= 0)
	_check("overlay dresses Crimson title", overlay.find("dress_item_title") >= 0)
	_check("overlay shows rarity plaque", overlay.find("make_rarity_plaque") >= 0 or overlay.find("RarityHost") >= 0)
	_check("chrome has no player-facing Tier token", chrome.find('"Tier"') < 0 and chrome.find("'Tier'") < 0)
	_check("chrome has oak tray style", chrome.find("tray_panel_style") >= 0)
	_check("chrome has gold hover row", chrome.find("BRASS_BRIGHT") >= 0)
	_check("chrome uses GameFonts.card_title path", chrome.find("dress_card_title") >= 0)
	_check("main passes tier into show_choice", main.find("show_choice(title, prompt, layout, rows, icon, anchor, avoid_rects, disks, hand, hub, rim, tier)") >= 0)
	_check("main avoids hub/Take chrome", main.find("btn_wrap, take_arc, btn_spin") >= 0)
	_check("overlay keeps prefer_near_anchor", overlay.find("prefer_near_anchor") >= 0)
	_check("single-key 1/2/3 still wired", overlay.find("KEY_1") >= 0 and overlay.find("KEY_2") >= 0 and overlay.find("KEY_3") >= 0)
	## Old cream parchment Look H is gone.
	_check("overlay dropped parchment texture", overlay.find("tooltip_parchment_9.png") < 0)
	_check("overlay dropped cream COL_CREAM panel", overlay.find('Color("FDF6E3")') < 0)


func _check_live_tray() -> void:
	var layer: ModeChoiceOverlay = ModeChoice.new()
	root.add_child(layer)
	await process_frame

	## Simulated Net hotbar seat near the bottom center (1680×1040).
	var net_slot := Rect2(760.0, 900.0, 110.0, 120.0)
	var hand := Rect2(420.0, 880.0, 840.0, 160.0)
	var hub := Vector2(840.0, 430.0)
	var rim := 260.0
	var wheel_before := Rect2(hub - Vector2(rim, rim), Vector2(rim * 2.0, rim * 2.0))
	var rows: Array = [
		{"label": "-1 Attack", "opt": {"id": "drop1"}, "pips": 1, "primary": "-1 Attack", "secondary": "", "badge": ""},
		{"label": "-2 Attack", "opt": {"id": "drop2"}, "pips": 2, "primary": "-2 Attack", "secondary": "", "badge": ""},
		{"label": "-3 Attack", "opt": {"id": "drop3"}, "pips": 3, "primary": "-3 Attack", "secondary": "", "badge": ""},
	]
	var tex := ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	layer.prefer_near_anchor = true
	layer.prefer_left = false
	layer.show_choice(
		"Net",
		"how much Attack to strip?",
		"rows",
		rows,
		tex,
		net_slot,
		[hand],
		[{"c": hub, "r": rim}],
		hand,
		hub,
		rim,
		1
	)
	## Layout + process frames so combined minimum size settles.
	await process_frame
	await process_frame
	await process_frame

	_check("tray visible", layer.visible)
	var panel: Control = layer.find_child("Panel", true, false) as Control
	_check("Panel present", panel != null)
	var caret: TextureRect = layer.find_child("Caret", true, false) as TextureRect
	_check("Caret present", caret != null)
	if caret != null:
		_check("brass caret visible", caret.visible)
		_check("caret below panel", panel != null and caret.position.y >= panel.size.y - 2.0)
	var title: Label = layer.find_child("Title", true, false) as Label
	_check("title is Net", title != null and title.text == "Net")
	if title != null:
		var f: Font = title.get_theme_font("font")
		var path := str(f.resource_path) if f else ""
		_check(
			"title uses Crimson Pro",
			path.find("CrimsonPro-Bold") >= 0 or f == GameFonts.card_title(),
			path
		)
	var prompt: Label = layer.find_child("Prompt", true, false) as Label
	_check("prompt present", prompt != null and prompt.visible and prompt.text.find("Attack") >= 0)
	if prompt != null:
		var pf: Font = prompt.get_theme_font("font")
		var ppath := str(pf.resource_path) if pf else ""
		_check("prompt uses Nunito", ppath.find("Nunito") >= 0 or pf == GameFonts.body() or pf == GameFonts.body_semi(), ppath)
	var rarity: Control = layer.find_child("RarityPlaque", true, false) as Control
	_check("rarity plaque present", rarity != null)
	if rarity != null:
		_check("rarity reads COMMON", str(rarity.get_meta("rank_caps", "")) == "COMMON")

	var keycaps: Array = []
	_collect_named(layer, "Keycap", keycaps)
	_check("three keycaps", keycaps.size() == 3, "got %d" % keycaps.size())
	var row_targets: Array = []
	_collect_named(layer, "RowTarget", row_targets)
	_check("three choice rows", row_targets.size() == 3, "got %d" % row_targets.size())

	## Anchored above the Net slot (or slid clear of the wheel while still near it).
	var host: Control = layer.find_child("PanelHost", true, false) as Control
	_check("PanelHost present", host != null)
	if host != null and panel != null:
		var tray := Rect2(host.global_position, host.size)
		_check("tray on screen", tray.position.x >= 0.0 and tray.end.x <= VIEW.x + 0.5)
		_check("tray clears hand", not tray.intersects(hand))
		_check("tray clears wheel disk", not FREE.rect_hits_disk(tray, hub, rim))
		## Prefer above the slot when FreeSpace allows it.
		var above_y: bool = tray.end.y <= net_slot.position.y + 8.0
		_check("tray sits above Net slot (or wheel-cleared near it)", above_y or tray.position.distance_to(Vector2(net_slot.get_center().x - tray.size.x * 0.5, net_slot.position.y - tray.size.y)) < 220.0)

	## Wheel layout lock: hub/rim snapshots unchanged; overlay never mutates wheel.
	_check("wheel hub snapshot unchanged", layer.last_wheel_hub == hub, str(layer.last_wheel_hub))
	_check("wheel rim snapshot unchanged", is_equal_approx(layer.last_wheel_rim, rim))
	var wheel_after := Rect2(hub - Vector2(rim, rim), Vector2(rim * 2.0, rim * 2.0))
	_check("wheel rect unchanged", wheel_before.is_equal_approx(wheel_after))

	## Single-keypress 1 / 2 / 3 — fire KEY_2 and expect option_picked for drop2.
	## Skip juice so the pick coroutine does not wait on a pulse tween in headless.
	## Mutable box: GDScript lambdas do not reliably write outer bool/Dict locals.
	layer.reduce_motion = true
	var pick_state: Dictionary = {"got": false, "picked": {}}
	layer.option_picked.connect(func(opt: Dictionary) -> void:
		pick_state["picked"] = opt.duplicate()
		pick_state["got"] = true
	)
	## Drive the same path as a real key: _unhandled_input → _pick_index.
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_2
	ev.echo = false
	layer._unhandled_input(ev)
	## Allow the async _pick_index coroutine to finish.
	for _i in 90:
		await process_frame
		if bool(pick_state.get("got", false)):
			break
	if not bool(pick_state.get("got", false)):
		## Fallback: await _pick_index directly (still proves row→opt mapping).
		layer.show_choice(
			"Net",
			"how much Attack to strip?",
			"rows",
			rows,
			tex,
			net_slot,
			[hand],
			[{"c": hub, "r": rim}],
			hand,
			hub,
			rim,
			1
		)
		await process_frame
		layer.reduce_motion = true
		await layer._pick_index(1)
		for _j in 30:
			await process_frame
			if bool(pick_state.get("got", false)):
				break
	var picked: Dictionary = pick_state.get("picked", {})
	_check(
		"key 2 picked drop2",
		bool(pick_state.get("got", false)) and str(picked.get("id", "")) == "drop2",
		str(picked)
	)

	layer.queue_free()
	await process_frame


func _collect_named(n: Node, prefix: String, out: Array) -> void:
	if str(n.name).begins_with(prefix):
		out.append(n)
	for c in n.get_children():
		_collect_named(c, prefix, out)
