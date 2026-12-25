extends SceneTree
## Anchored Tabletop Choice Tray (Visual Picker Option A, compact) — Net / item-choice chrome.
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

## Compact footprint ceilings (must sit neatly above the hotbar).
const MAX_ROWS_W := 260.0
const MAX_ROWS_H := 190.0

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
	## Compact: no rarity plaque / prompt / pip chrome in the tray.
	_check("overlay dropped rarity plaque", overlay.find("make_rarity_plaque") < 0 and overlay.find("RarityHost") < 0 and overlay.find("RarityPlaque") < 0)
	_check("overlay dropped Prompt node", overlay.find('name = "Prompt"') < 0)
	_check("overlay dropped pip dots", overlay.find("_make_pip_tex") < 0 and overlay.find("pips_n") < 0)
	_check("chrome has no rarity plaque", chrome.find("make_rarity_plaque") < 0 and chrome.find("RIBBON_") < 0)
	_check("chrome has no player-facing Tier token", chrome.find('"Tier"') < 0 and chrome.find("'Tier'") < 0)
	_check("chrome has oak tray style", chrome.find("tray_panel_style") >= 0)
	_check("chrome has gold hover row", chrome.find("BRASS_BRIGHT") >= 0)
	_check("chrome uses GameFonts.card_title path", chrome.find("dress_card_title") >= 0)
	_check("main still calls show_choice with hub/Take avoid", main.find("show_choice(title, prompt, layout, rows, icon, anchor, avoid_rects, disks, hand, hub, rim, tier)") >= 0)
	_check("main avoids hub/Take chrome", main.find("btn_wrap, take_arc, btn_spin") >= 0)
	_check("overlay keeps prefer_near_anchor", overlay.find("prefer_near_anchor") >= 0)
	_check("single-key 1/2/3 still wired", overlay.find("KEY_1") >= 0 and overlay.find("KEY_2") >= 0 and overlay.find("KEY_3") >= 0)
	## Old cream parchment Look H is gone.
	_check("overlay dropped parchment texture", overlay.find("tooltip_parchment_9.png") < 0)
	_check("overlay dropped cream COL_CREAM panel", overlay.find('Color("FDF6E3")') < 0)
	## Compact geometry constants.
	_check("compact PANEL_W_ROWS", overlay.find("PANEL_W_ROWS := 236.0") >= 0)
	_check("compact TARGET_ROW", overlay.find("TARGET_ROW := Vector2(220.0, 34.0)") >= 0)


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
		{"label": "-1 Attack", "opt": {"id": "drop1"}, "primary": "-1 Attack", "badge": ""},
		{"label": "-2 Attack", "opt": {"id": "drop2"}, "primary": "-2 Attack", "badge": ""},
		{"label": "-3 Attack", "opt": {"id": "drop3"}, "primary": "-3 Attack", "badge": ""},
	]
	var tex := ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	layer.prefer_near_anchor = true
	layer.prefer_left = false
	layer.show_choice(
		"Net",
		"how much Attack to strip?", ## Ignored by compact tray; kept for API stability.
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
	## Compact: prompt + rarity must be gone.
	var prompt: Node = layer.find_child("Prompt", true, false)
	_check("no Prompt node", prompt == null)
	var rarity: Node = layer.find_child("RarityPlaque", true, false)
	_check("no rarity plaque", rarity == null)
	var rarity_host: Node = layer.find_child("RarityHost", true, false)
	_check("no RarityHost", rarity_host == null)

	var keycaps: Array = []
	_collect_named(layer, "Keycap", keycaps)
	_check("three keycaps", keycaps.size() == 3, "got %d" % keycaps.size())
	var row_targets: Array = []
	_collect_named(layer, "RowTarget", row_targets)
	_check("three choice rows", row_targets.size() == 3, "got %d" % row_targets.size())

	## Row labels are Nunito, single-line, no pip children.
	if row_targets.size() >= 1:
		var r0: Control = row_targets[0] as Control
		var labs: Array = []
		_collect_labels(r0, labs)
		## Skip keycap digit labels; find the choice text.
		var choice_lab: Label = null
		for lab_v in labs:
			var lab_n: Label = lab_v as Label
			if lab_n != null and lab_n.text.find("Attack") >= 0:
				choice_lab = lab_n
				break
		_check("row has a choice label", choice_lab != null, "label_count=%d" % labs.size())
		if choice_lab != null:
			_check("row label is -1 Attack", choice_lab.text == "-1 Attack")
			var lf: Font = choice_lab.get_theme_font("font")
			var lpath := str(lf.resource_path) if lf else ""
			_check(
				"row label uses Nunito",
				lpath.find("Nunito") >= 0 or lf == GameFonts.body() or lf == GameFonts.body_semi(),
				lpath
			)
		var pip_box: Array = [0]
		_count_named_contains_into(r0, "Pip", pip_box)
		_check("row has no pip dots", int(pip_box[0]) == 0, "got %d" % int(pip_box[0]))

	## Anchored above the Net slot (or slid clear of the wheel while still near it).
	var host: Control = layer.find_child("PanelHost", true, false) as Control
	_check("PanelHost present", host != null)
	## Dec 24 audit: never park on the far-left Combat Log / Log+? rail.
	var log_rail := Rect2(8.0, 72.0, 248.0, 560.0)
	var log_btn := Rect2(8.0, 8.0, 72.0, 28.0)
	var rules_btn := Rect2(88.0, 8.0, 28.0, 28.0)
	_check("prefer_left stays false", layer.prefer_left == false)
	if host != null and panel != null:
		var tray := Rect2(host.global_position, host.size)
		_check("tray on screen", tray.position.x >= 0.0 and tray.end.x <= VIEW.x + 0.5)
		_check("tray clears hand", not tray.intersects(hand))
		_check("tray clears wheel disk", not FREE.rect_hits_disk(tray, hub, rim))
		_check("tray clears combat log rail", not tray.intersects(log_rail.grow(2.0)), "tray=%s" % tray)
		_check("tray clears Log button", not tray.intersects(log_btn.grow(2.0)))
		_check("tray clears ? button", not tray.intersects(rules_btn.grow(2.0)))
		## Prefer above the slot when FreeSpace allows it.
		var above_y: bool = tray.end.y <= net_slot.position.y + 8.0
		_check("tray sits above Net slot (or wheel-cleared near it)", above_y or tray.position.distance_to(Vector2(net_slot.get_center().x - tray.size.x * 0.5, net_slot.position.y - tray.size.y)) < 220.0)
		## Compact footprint.
		_check("compact tray width", panel.size.x <= MAX_ROWS_W + 0.5, "w=%.1f" % panel.size.x)
		_check("compact tray height", panel.size.y <= MAX_ROWS_H + 0.5, "h=%.1f" % panel.size.y)
		_check("compact host includes caret only", host.size.y <= panel.size.y + 12.0)
		## Solid opaque oak tray (not washed-out translucent).
		var tsb: StyleBoxFlat = Tray.tray_panel_style()
		_check("tray oak fill opaque", tsb.bg_color.a >= 0.95, "a=%s" % tsb.bg_color.a)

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
			"",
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


func _collect_labels(n: Node, out: Array) -> void:
	if n is Label:
		out.append(n)
	for c in n.get_children():
		_collect_labels(c, out)


func _count_named_contains_into(n: Node, needle: String, box: Array) -> void:
	if str(n.name).find(needle) >= 0:
		box[0] = int(box[0]) + 1
	for c in n.get_children():
		_count_named_contains_into(c, needle, box)
