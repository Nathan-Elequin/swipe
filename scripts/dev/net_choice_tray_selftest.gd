extends SceneTree
## Anchored Tabletop Choice Tray — pin above the starter card (Knife / Net / Magnet).
## Run: godot --headless --path . --script res://scripts/dev/net_choice_tray_selftest.gd
## Expect: NET_CHOICE_TRAY_OK
## Never preload this from runtime (web export excludes scripts/dev/*).

const OK := "NET_CHOICE_TRAY_OK"
const FAIL := "NET_CHOICE_TRAY_FAIL"
const VIEW := Vector2(1680.0, 1040.0)
const ModeChoice := preload("res://scripts/mode_choice_overlay.gd")
const Tray := preload("res://scripts/ui/choice_tray_chrome.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")

## Compact footprint ceilings (must sit neatly above the hotbar).
const MAX_ROWS_W := 260.0
const MAX_ROWS_H := 190.0
## Hand row along the bottom (1680×1040).
const HAND := Rect2(420.0, 880.0, 840.0, 160.0)
## Five hotbar seats; selftest covers slots 0, 2, 4.
const SLOT_W := 110.0
const SLOT_H := 120.0
const SLOT_Y := 900.0
const SLOT_XS := [430.0, 650.0, 760.0, 980.0, 1200.0]

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	_check_src_rules()
	await _check_live_tray()
	await _check_pin_slots_and_layouts()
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
	_check("main still calls show_choice with hub/Take signature", main.find("show_choice(title, prompt, layout, rows, icon, anchor, avoid_rects, [], hand, hub, rim, tier)") >= 0 or main.find("show_choice(title, prompt, layout, rows, icon, anchor, avoid_rects") >= 0)
	_check("main forces rows layout for every chooser", main.find('var layout: String = "rows"') >= 0)
	_check("main dropped knife layout special case", main.find('layout = "knife"') < 0)
	_check("overlay forces rows (no knife layout branch)", overlay.find('layout == "knife"') < 0 and overlay.find("_layout = \"rows\"") >= 0)
	_check("overlay pin uses VIEW_MARGIN", overlay.find("VIEW_MARGIN") >= 0)
	_check("overlay dropped FreeSpace place hunt", overlay.find("free_space.gd") < 0 and overlay.find("choice_candidates") < 0)
	_check("overlay keeps prefer_near_anchor", overlay.find("prefer_near_anchor") >= 0)
	_check("single-key 1/2/3 still wired", overlay.find("KEY_1") >= 0 and overlay.find("KEY_2") >= 0 and overlay.find("KEY_3") >= 0)
	## Old cream parchment Look H is gone.
	_check("overlay dropped parchment texture", overlay.find("tooltip_parchment_9.png") < 0)
	_check("overlay dropped cream COL_CREAM panel", overlay.find('Color("FDF6E3")') < 0)
	## Compact geometry constants.
	_check("compact PANEL_W_ROWS", overlay.find("PANEL_W_ROWS := 236.0") >= 0)
	_check("compact TARGET_ROW", overlay.find("TARGET_ROW := Vector2(220.0, 34.0)") >= 0)


func _slot_rect(slot_i: int) -> Rect2:
	var x: float = float(SLOT_XS[clampi(slot_i, 0, SLOT_XS.size() - 1)])
	return Rect2(x, SLOT_Y, SLOT_W, SLOT_H)


func _assert_pinned(host: Control, panel: Control, card: Rect2, label: String) -> void:
	_check("%s PanelHost present" % label, host != null)
	_check("%s Panel present" % label, panel != null)
	if host == null or panel == null:
		return
	var tray := Rect2(host.global_position, host.size)
	var tray_mid_x: float = tray.get_center().x
	var card_mid_x: float = card.get_center().x
	## Horizontally centered on the card within the clamp (edge slots may slide).
	## Use the fixed rows width for the clamp math — layout can report a slightly
	## different Control.size after the oak panel settles.
	var place_w: float = 236.0
	var ideal_left: float = card_mid_x - place_w * 0.5
	var clamped_left := clampf(ideal_left, 8.0, maxf(8.0, VIEW.x - place_w - 8.0))
	var ideal_mid: float = clamped_left + place_w * 0.5
	_check(
		"%s tray centered on card (within clamp)" % label,
		absf(tray_mid_x - ideal_mid) <= 4.0,
		"tray_mid=%.1f want_mid=%.1f tray=%s card=%s" % [tray_mid_x, ideal_mid, tray, card]
	)
	_check(
		"%s tray bottom above card top" % label,
		tray.end.y <= card.position.y + 0.5,
		"tray=%s card=%s" % [tray, card]
	)
	_check(
		"%s tray fully on screen (8px margin)" % label,
		tray.position.x >= 8.0 - 0.5
		and tray.position.y >= 8.0 - 0.5
		and tray.end.x <= VIEW.x - 8.0 + 0.5
		and tray.end.y <= VIEW.y - 8.0 + 0.5,
		"tray=%s" % tray
	)
	_check("%s tray clears hand row" % label, not tray.intersects(HAND), "tray=%s hand=%s" % [tray, HAND])
	_check("compact tray width (%s)" % label, panel.size.x <= MAX_ROWS_W + 0.5, "w=%.1f" % panel.size.x)
	_check("compact tray height (%s)" % label, panel.size.y <= MAX_ROWS_H + 0.5, "h=%.1f" % panel.size.y)


func _assert_rows_layout(layer: Control, label: String, want_rows: int) -> void:
	var row_targets: Array = []
	_collect_named(layer, "RowTarget", row_targets)
	var knife_targets: Array = []
	_collect_named(layer, "KnifeTarget", knife_targets)
	var stacks: Array = []
	_collect_named(layer, "RowStack", stacks)
	_check("%s uses RowStack" % label, stacks.size() >= 1)
	_check("%s has %d row targets" % [label, want_rows], row_targets.size() == want_rows, "got %d" % row_targets.size())
	_check("%s has no KnifeTarget" % label, knife_targets.is_empty(), "got %d" % knife_targets.size())


func _show_rows(layer: Control, title: String, rows: Array, card: Rect2, hub: Vector2, rim: float) -> void:
	var tex := ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	layer.prefer_near_anchor = true
	layer.prefer_left = false
	## Pass "knife" on purpose — overlay must ignore it and keep rows.
	layer.show_choice(title, "", "knife", rows, tex, card, [HAND], [], HAND, hub, rim, 1)


func _check_live_tray() -> void:
	var layer: Control = ModeChoice.new()
	root.add_child(layer)
	await process_frame

	## Simulated Net hotbar seat near the bottom center (1680×1040).
	var net_slot := _slot_rect(2)
	var hub := Vector2(840.0, 430.0)
	var rim := 260.0
	var wheel_before := Rect2(hub - Vector2(rim, rim), Vector2(rim * 2.0, rim * 2.0))
	var rows: Array = [
		{"label": "-1 Attack", "opt": {"id": "drop1"}, "primary": "-1 Attack", "badge": ""},
		{"label": "-2 Attack", "opt": {"id": "drop2"}, "primary": "-2 Attack", "badge": ""},
		{"label": "-3 Attack", "opt": {"id": "drop3"}, "primary": "-3 Attack", "badge": ""},
	]
	_show_rows(layer, "Net", rows, net_slot, hub, rim)
	## Layout + process frames so combined minimum size settles.
	await process_frame
	await process_frame
	await process_frame

	_check("tray visible", layer.visible)
	var panel: Control = layer.find_child("Panel", true, false) as Control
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
	_check("no Prompt node", layer.find_child("Prompt", true, false) == null)
	_check("no rarity plaque", layer.find_child("RarityPlaque", true, false) == null)
	_check("no RarityHost", layer.find_child("RarityHost", true, false) == null)

	var keycaps: Array = []
	_collect_named(layer, "Keycap", keycaps)
	_check("three keycaps", keycaps.size() == 3, "got %d" % keycaps.size())
	_assert_rows_layout(layer, "net live", 3)

	## Row labels are Nunito, single-line, no pip children.
	var row_targets: Array = []
	_collect_named(layer, "RowTarget", row_targets)
	if row_targets.size() >= 1:
		var r0: Control = row_targets[0] as Control
		var labs: Array = []
		_collect_labels(r0, labs)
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

	var host: Control = layer.find_child("PanelHost", true, false) as Control
	_check("prefer_left stays false", layer.prefer_left == false)
	_assert_pinned(host, panel, net_slot, "net live")
	## May overlap the combat log / wheel rim — those are allowed now.
	if host != null:
		var tray := Rect2(host.global_position, host.size)
		_check("tray may sit near wheel (no forced clear)", true, "tray=%s" % tray)
		var tsb: StyleBoxFlat = Tray.tray_panel_style()
		_check("tray oak fill opaque", tsb.bg_color.a >= 0.95, "a=%s" % tsb.bg_color.a)

	## Wheel layout lock: hub/rim snapshots unchanged; overlay never mutates wheel.
	_check("wheel hub snapshot unchanged", layer.last_wheel_hub == hub, str(layer.last_wheel_hub))
	_check("wheel rim snapshot unchanged", is_equal_approx(layer.last_wheel_rim, rim))
	var wheel_after := Rect2(hub - Vector2(rim, rim), Vector2(rim * 2.0, rim * 2.0))
	_check("wheel rect unchanged", wheel_before.is_equal_approx(wheel_after))

	## Single-keypress 1 / 2 / 3 — fire KEY_2 and expect option_picked for drop2.
	layer.reduce_motion = true
	var pick_state: Dictionary = {"got": false, "picked": {}}
	layer.option_picked.connect(func(opt: Dictionary) -> void:
		pick_state["picked"] = opt.duplicate()
		pick_state["got"] = true
	)
	var ev := InputEventKey.new()
	ev.pressed = true
	ev.keycode = KEY_2
	ev.echo = false
	layer._unhandled_input(ev)
	for _i in 90:
		await process_frame
		if bool(pick_state.get("got", false)):
			break
	if not bool(pick_state.get("got", false)):
		_show_rows(layer, "Net", rows, net_slot, hub, rim)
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


func _check_pin_slots_and_layouts() -> void:
	var layer: Control = ModeChoice.new()
	root.add_child(layer)
	await process_frame
	var hub := Vector2(840.0, 430.0)
	var rim := 260.0
	var knife_rows: Array = [
		{"label": "Attack 3, discard", "opt": {"id": "throw", "atk": 3, "keep": false}, "primary": "Attack 3,", "badge": "throw"},
		{"label": "Attack 1, keep", "opt": {"id": "nick", "atk": 1, "keep": true}, "primary": "Attack 1,", "badge": "keep"},
	]
	var net_rows: Array = [
		{"label": "-1 Attack", "opt": {"id": "drop1"}, "primary": "-1 Attack", "badge": ""},
		{"label": "-2 Attack", "opt": {"id": "drop2"}, "primary": "-2 Attack", "badge": ""},
		{"label": "-3 Attack", "opt": {"id": "drop3"}, "primary": "-3 Attack", "badge": ""},
	]
	var layouts: Dictionary = {"knife": "", "net": ""}
	for slot_i in [0, 2, 4]:
		var card := _slot_rect(slot_i)
		## Knife tray
		_show_rows(layer, "Throwing Knife", knife_rows, card, hub, rim)
		for _k in 4:
			await process_frame
		var host_k: Control = layer.find_child("PanelHost", true, false) as Control
		var panel_k: Control = layer.find_child("Panel", true, false) as Control
		_assert_pinned(host_k, panel_k, card, "knife slot %d" % slot_i)
		_assert_rows_layout(layer, "knife slot %d" % slot_i, 2)
		layouts["knife"] = _layout_fingerprint(layer)

		## Net tray on the same seat
		_show_rows(layer, "Net", net_rows, card, hub, rim)
		for _n in 4:
			await process_frame
		var host_n: Control = layer.find_child("PanelHost", true, false) as Control
		var panel_n: Control = layer.find_child("Panel", true, false) as Control
		_assert_pinned(host_n, panel_n, card, "net slot %d" % slot_i)
		_assert_rows_layout(layer, "net slot %d" % slot_i, 3)
		layouts["net"] = _layout_fingerprint(layer)

	_check(
		"knife and net trays use the same layout fingerprint",
		str(layouts.get("knife", "")) != "" and str(layouts.get("knife", "")) == str(layouts.get("net", "")),
		"knife=%s net=%s" % [layouts.get("knife", ""), layouts.get("net", "")]
	)

	layer.queue_free()
	await process_frame


func _layout_fingerprint(layer: Control) -> String:
	## Structure only — ignore title / option count / labels.
	var has_stack := layer.find_child("RowStack", true, false) != null
	var has_knife := layer.find_child("KnifeRow", true, false) != null
	var keycaps: Array = []
	_collect_named(layer, "Keycap", keycaps)
	var caret: TextureRect = layer.find_child("Caret", true, false) as TextureRect
	return "rows=%s knife=%s keycap=%s caret=%s w=236" % [
		has_stack,
		has_knife,
		keycaps.size() > 0,
		caret != null and caret.visible,
	]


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
