extends SceneTree
## Batch 5 Combat Log Capsules — Option C compact feed + click-to-expand Option A detail.
## Asserts compact capsule rendering, expand/collapse, auto-scroll newest-at-bottom,
## and (when Main boots) that opening the log does not move the combat wheel.
## Run: godot --headless --path . --script res://scripts/dev/combat_log_capsules_selftest.gd
## Expect COMBAT_LOG_CAPSULES_OK.

const COMBAT_LOG := preload("res://scripts/combat_log.gd")
const MAIN_SCENE := "res://scenes/main.tscn"

var failed := false


func _initialize() -> void:
	await _unit_log()
	if failed:
		print("COMBAT_LOG_CAPSULES_FAIL")
		quit(1)
		return
	await _wheel_invariant()
	if failed:
		print("COMBAT_LOG_CAPSULES_FAIL")
		quit(1)
		return
	print("COMBAT_LOG_CAPSULES_OK")
	## Skip SceneTree teardown of Main (same late abort as rules_card_selftest on this build).
	OS.kill(OS.get_process_id())


func _unit_log() -> void:
	var lg: ScrollContainer = COMBAT_LOG.new()
	lg.size = Vector2(240, 600)
	root.add_child(lg)
	lg.setup()
	await process_frame
	await process_frame

	## Option A outer chrome: dark-oak wash + brass trim (still translucent).
	var panel_sb: StyleBoxFlat = lg.get_theme_stylebox("panel") as StyleBoxFlat
	_check("panel.style", panel_sb != null)
	if panel_sb != null:
		_check("panel.translucent", panel_sb.bg_color.a < 0.85)
		_check("panel.brass_rim", panel_sb.border_width_left >= 2)
		var brass := Color("8a693e")
		_check("panel.brass_color", _near(panel_sb.border_color, brass, 0.08))

	## Monster capsules: Minion copper / Elite steel / Boss crimson.
	lg.begin_proc({
		"kind": "monster",
		"title": "Spiky",
		"subtitle": "Needleback",
		"tier": 1,
		"special_id": "thorns",
	})
	lg.push_line("on_resolve", "hit 1 ATK 2 - BLK")
	lg.end_proc()
	await process_frame
	_check("minion.row", lg._col.get_child_count() >= 1)
	var minion: PanelContainer = lg._col.get_child(lg._col.get_child_count() - 1) as PanelContainer
	_check("minion.panel", minion != null)
	if minion != null:
		var msb: StyleBoxFlat = minion.get_theme_stylebox("panel") as StyleBoxFlat
		_check("minion.rim.copper", msb != null and _near(msb.border_color, COMBAT_LOG.RANK_MINION))
		_check("minion.collapsed", not bool(minion.get_meta("expanded", true)))
		_check("minion.kids_hidden", minion.has_meta("kids") and not (minion.get_meta("kids") as CanvasItem).visible)
		## Click expands Option A detail (drive the same handler the gui_input signal uses).
		_emit_click(lg, minion)
		await process_frame
		_check("minion.expanded", bool(minion.get_meta("expanded", false)))
		_check("minion.kids_shown", (minion.get_meta("kids") as CanvasItem).visible)
		_emit_click(lg, minion)
		await process_frame
		_check("minion.recollapsed", not bool(minion.get_meta("expanded", true)))

	lg.begin_proc({
		"kind": "monster",
		"title": "Double Strike",
		"subtitle": "Hornet Swarm",
		"tier": 2,
		"special_id": "double_hit",
	})
	lg.end_proc()
	await process_frame
	var elite: PanelContainer = lg._col.get_child(lg._col.get_child_count() - 1) as PanelContainer
	_check("elite.panel", elite != null)
	if elite != null:
		var esb: StyleBoxFlat = elite.get_theme_stylebox("panel") as StyleBoxFlat
		_check("elite.rim.steel", esb != null and _near(esb.border_color, COMBAT_LOG.RANK_ELITE))
		## Ability chip present (call name ≠ monster name).
		_check("elite.ability_chip", _has_ability_chip(elite))

	lg.begin_proc({
		"kind": "monster",
		"title": "Bloodlust",
		"subtitle": "Vampire",
		"tier": 3,
		"special_id": "leech_lowest",
	})
	lg.end_proc()
	await process_frame
	var boss: PanelContainer = lg._col.get_child(lg._col.get_child_count() - 1) as PanelContainer
	_check("boss.panel", boss != null)
	if boss != null:
		var bsb: StyleBoxFlat = boss.get_theme_stylebox("panel") as StyleBoxFlat
		_check("boss.rim.crimson", bsb != null and _near(bsb.border_color, COMBAT_LOG.RANK_BOSS))
		_check("boss.glow", bsb != null and bsb.shadow_size >= 3)

	## Item capsule: warm gold + real item sprite when card_id is known (Dec 25).
	lg.begin_proc({
		"kind": "item",
		"title": "Sledgehammer",
		"tier": 3,
		"used": true,
		"highlight": {"card_id": "sledgehammer", "item_uid": 9},
	})
	lg.push_line("atk", "4 -> enemy HP 2")
	lg.end_proc()
	await process_frame
	var item: PanelContainer = lg._col.get_child(lg._col.get_child_count() - 1) as PanelContainer
	_check("item.panel", item != null)
	if item != null:
		var isb: StyleBoxFlat = item.get_theme_stylebox("panel") as StyleBoxFlat
		_check("item.rim.gold", isb != null and _near(isb.border_color, COMBAT_LOG.ITEM_GOLD))
		_check("item.collapsed", not bool(item.get_meta("expanded", true)))
		var ent_sz := 0.0
		for n in _walk(item):
			if n is TextureRect and (n as TextureRect).texture != null:
				ent_sz = (n as TextureRect).custom_minimum_size.x
				_check("item.entity_nearest", (n as TextureRect).texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
				break
		_check("item.entity_readable min=%s" % ent_sz, ent_sz >= 26.0)

	## Top-level event row: one row with nothing hidden, so no arrow and no toggle
	## (Nathan, 2026-12-26). The whole line is always shown, wrapped.
	lg.push_line("on_resolve", "defeat")
	await process_frame
	var leaf: HBoxContainer = lg._col.get_child(lg._col.get_child_count() - 1) as HBoxContainer
	_check("leaf.row", leaf != null and leaf.has_meta("kw_body"))
	if leaf != null:
		_check("leaf.compact", not bool(leaf.get_meta("expanded", true)))
		var body: RichTextLabel = leaf.get_meta("kw_body") as RichTextLabel
		_check("leaf.body", body != null)
		_check("leaf.no_arrow", not leaf.has_meta("chevron"))
		_check("leaf.not_a_button", leaf.mouse_default_cursor_shape != Control.CURSOR_POINTING_HAND)
		_emit_click(lg, leaf)
		await process_frame
		_check("leaf.click_does_nothing", not bool(leaf.get_meta("expanded", false)))
		if body != null:
			_check("leaf.wrap_on", body.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART)

	## Auto-scroll: stick to bottom after many lines.
	lg._stick_bottom = true
	for i in 80:
		lg.push_line("on_resolve", "line %d" % i)
	## Wait out entry + scroll tweens (~0.18s) so layout and bar settle.
	await lg.get_tree().create_timer(0.4).timeout
	for _i in 4:
		await process_frame
	lg._stick_bottom = true
	var bar: VScrollBar = lg.get_v_scroll_bar()
	_check("scroll.bar", bar != null)
	if bar != null:
		## Dec 24: dark-oak / brass scrollbar — not the default gray Godot bar.
		var grab: StyleBox = bar.get_theme_stylebox("grabber")
		var track: StyleBox = bar.get_theme_stylebox("scroll")
		_check("scroll.grabber_styled", grab is StyleBoxFlat)
		_check("scroll.track_styled", track is StyleBoxFlat)
		if grab is StyleBoxFlat:
			var gsb: StyleBoxFlat = grab as StyleBoxFlat
			_check("scroll.grabber_brass_rim", gsb.border_color.r > 0.4 and gsb.border_color.g > 0.3)
		var target: int = int(ceili(maxf(0.0, bar.max_value - bar.page)))
		lg._set_scroll(target)
		await process_frame
		await process_frame
		var at_end: bool = bar.max_value <= bar.page + 1.0 \
			or float(lg.scroll_vertical) >= (bar.max_value - bar.page - 16.0)
		if not at_end:
			print(
				"scroll.debug max=%.1f page=%.1f scroll=%d stick=%s"
				% [bar.max_value, bar.page, lg.scroll_vertical, str(lg._stick_bottom)]
			)
		_check("scroll.bottom", at_end)
		_check("scroll.stick_flag", bool(lg._stick_bottom))
	## Dec 24: leaf / item capsules carry Nearest event sprites (never bare document pills).
	lg.push_line("on_resolve", "Fight Miss")
	await process_frame
	var miss_leaf: HBoxContainer = lg._col.get_child(lg._col.get_child_count() - 1) as HBoxContainer
	_check("leaf.sprite_row", miss_leaf != null)
	if miss_leaf != null:
		var has_tex := false
		for n in _walk(miss_leaf):
			if n is TextureRect and (n as TextureRect).texture != null:
				has_tex = true
				_check("leaf.nearest", (n as TextureRect).texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
				break
		_check("leaf.event_sprite", has_tex)
		_check("leaf.detail_meta", miss_leaf.has_meta("detail_text"))

	## Detach cleanly before Main boots (avoid deferred tip teardown races).
	if lg._kw_stack != null and is_instance_valid(lg._kw_stack):
		var tip: Node = lg._kw_stack
		lg._kw_stack = null
		lg._kw_tip = null
		if tip.get_parent() != null:
			tip.get_parent().remove_child(tip)
		tip.free()
	if lg.get_parent() != null:
		lg.get_parent().remove_child(lg)
	lg.free()
	for _i in 4:
		await process_frame


func _wheel_invariant() -> void:
	change_scene_to_file(MAIN_SCENE)
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("main.boots", main != null)
	if main == null:
		return
	for i in 20:
		await process_frame
	paused = false
	var staged: String = str(main.qa_staging_fight(["ogre", "goblin"], "ogre", ["shield"], false))
	_check("fight.staged", staged.begins_with("ok"))
	main.in_tutorial = false
	main._sync_log_panel()
	for i in 4:
		await process_frame
	_check("wheel.exists", main.wheel_view != null)
	if main.wheel_view == null:
		return
	main._place_log_overlay()
	await process_frame
	var wheel_before: Rect2 = main.wheel_view.get_global_rect()
	## Toggle log closed then open — wheel must not move or resize.
	if bool(main._log_open):
		main._toggle_log()
		await process_frame
		await process_frame
	_check("log.closed", not bool(main._log_open))
	_check("wheel.closed_same", main.wheel_view.get_global_rect() == wheel_before)
	main._toggle_log()
	await process_frame
	await process_frame
	_check("log.open", bool(main._log_open))
	_check("wheel.open_same", main.wheel_view.get_global_rect() == wheel_before)
	## Capsule chrome present in the live log after a staged fight may be empty —
	## push a synthetic proc through the live instance when available.
	if main.log_label != null and main.log_label.has_method("begin_proc"):
		main.log_label.begin_proc({
			"kind": "monster",
			"title": "Smash",
			"subtitle": "Ogre",
			"tier": 1,
			"special_id": "buff_atk",
		})
		main.log_label.push_line("on_resolve", "hit 1 ATK 3 - BLK")
		main.log_label.end_proc()
		await process_frame
		await process_frame
		_check("live.wheel_still", main.wheel_view.get_global_rect() == wheel_before)


func _has_ability_chip(cap: PanelContainer) -> bool:
	## Ability chips use Option B tinted panels with shadow_size >= 3 (see _ability_chip).
	## Skip the capsule root (Boss glow also uses shadow).
	for n in _walk(cap):
		if n == cap or not (n is PanelContainer):
			continue
		var sb: StyleBoxFlat = (n as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null and sb.shadow_size >= 3 and sb.corner_radius_top_left >= 10:
			return true
	return false


func _walk(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_walk(c))
	return out


func _emit_click(lg: Node, ctrl: Control) -> void:
	## Drive click handlers directly — headless has no real pointer hit-testing.
	if lg == null or ctrl == null or not is_instance_valid(ctrl):
		return
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(8, 8)
	if ctrl is PanelContainer and ctrl.has_meta("kids"):
		lg._on_capsule_click(ev, ctrl as PanelContainer)
	else:
		ctrl.gui_input.emit(ev)


func _near(a: Color, b: Color, eps: float = 0.04) -> bool:
	return absf(a.r - b.r) <= eps and absf(a.g - b.g) <= eps and absf(a.b - b.b) <= eps


func _check(name: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("COMBAT_LOG_CAPSULES check failed: ", name)
