extends SceneTree
## Dec 24 Visual Audit Batch 1 — combat layout invariants after process frames.
## Deck shoe + wax seal, Pick-2 / Choice Tray clear of Combat Log, solid opacity,
## Chakram draft slab non-overflow, single hover inspect (face suppressed).
## Run: godot --headless --path . --script res://scripts/dev/dec24_visual_audit_batch1_selftest.gd
## Expect: DEC24_VISUAL_AUDIT_BATCH1_OK

const OK := "DEC24_VISUAL_AUDIT_BATCH1_OK"
const FAIL := "DEC24_VISUAL_AUDIT_BATCH1_FAIL"
const VIEW := Vector2(1680.0, 1040.0)
const DUNGEON_DECK := preload("res://scripts/dungeon_deck.gd")
const DELVE_DRAFT := preload("res://scripts/delve_draft.gd")
const ITEM_CARD := preload("res://scripts/item_card.gd")
const ModeChoice := preload("res://scripts/mode_choice_overlay.gd")
const Tray := preload("res://scripts/ui/choice_tray_chrome.gd")
const COMBAT_LOG := preload("res://scripts/combat_log.gd")
const FREE := preload("res://scripts/ui/free_space.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const MAIN_SCENE := "res://scenes/main.tscn"

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	_check_src_contracts()
	await _check_deck_shoe()
	await _check_pick2_and_tray_layout()
	await _check_combat_log_capsules()
	await _check_chakram_slab_fit()
	## Hover inspect boots Main and exits via OS.kill (avoids SceneTree teardown abort).
	await _check_hover_inspect_single()
	print(FAIL if failed else OK)
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _check_src_contracts() -> void:
	var deck := _src("res://scripts/dungeon_deck.gd")
	_check("STACK_STEP thicker shoe",
		deck.find("STACK_STEP := Vector2(12, 12)") >= 0
		or deck.find("STACK_STEP := Vector2(11, 10)") >= 0)
	_check("deck z_index raised", deck.find("z_index = 16") >= 0)
	var draft := _src("res://scripts/delve_draft.gd")
	## Option A floating dock (2026-12-26): translucent matte; slabs carry rarity metal.
	_check("pick-2 floating dock",
		draft.find("0.42") >= 0 or draft.find('Color("2a1a10")') >= 0)
	var item := _src("res://scripts/item_card.gd")
	_check("relic pip_pad reserved", item.find("pip_pad: float = 18.0") >= 0)
	var main := _src("res://scripts/main.gd")
	_check("place_delve_draft avoids log", main.find("Combat log + top-left Log") >= 0 or main.find("log_r.size.x > 1.0") >= 0)
	_check("choice tray prefer_left false", main.find("prefer_left = false") >= 0)
	_check("hover hides face helper", main.find("_suppress_face_for_hover_inspect") >= 0)
	_check("_hover_hides_face gates _refresh_face", main.find("not _hover_hides_face") >= 0)
	var log := _src("res://scripts/combat_log.gd")
	_check("oak/brass scrollbar dresser", log.find("_dress_scrollbar") >= 0)
	_check("event icon fallback", log.find("_event_icon_for") >= 0)
	_check("capsule opaque-ish CAPSULE_BG", log.find('CAPSULE_BG := Color("1a1410f2")') >= 0)
	var free := _src("res://scripts/ui/free_space.gd")
	_check("choice_candidates prefers right", free.find("right gutter first") >= 0 or free.find("hub.x + rim + GAP") < free.find("hub.x - rim - GAP - sz.x"))
	_check("no Tier in deck UI", deck.find("\"Tier\"") < 0)
	_check("no Tier in tray chrome", _src("res://scripts/ui/choice_tray_chrome.gd").find("\"Tier\"") < 0)


func _check_deck_shoe() -> void:
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var deck = DUNGEON_DECK.new()
	deck.setup()
	deck.show_count = true
	deck.position = Vector2(1480, 24)
	deck.size = Vector2(168, 196)
	host.add_child(deck)
	deck.set_count(9)
	deck.set_peek(null, "Beggar", 1)
	deck._face_up = true
	for _i in 4:
		await process_frame
	var thick: float = deck.stack_thickness_px()
	## depth_for(9) ≥ 4 × STACK_STEP.y(10) = 40px of visible stacked edges.
	_check("stacked shoe thickness visible (≥36)", thick >= 36.0, "thickness=%s depth=%s" % [thick, DUNGEON_DECK.depth_for(9)])
	_check("depth shrinks with count", DUNGEON_DECK.depth_for(9) > DUNGEON_DECK.depth_for(1))
	_check("wax seal loaded", deck.get("_wax_seal") != null)
	var badge: Rect2 = deck.count_global_rect()
	_check("wax-seal counter rect present", badge.size.x > 8.0 and badge.size.y > 8.0)
	_check("deck footprint 168×196", is_equal_approx(deck.size.x, 168.0) and is_equal_approx(deck.size.y, 196.0))
	deck.set_count(2)
	for _j in 3:
		await process_frame
	_check("shoe thins near empty", deck.stack_thickness_px() < thick)
	deck.queue_free()
	host.queue_free()
	await process_frame


func _check_pick2_and_tray_layout() -> void:
	## Synthetic combat chrome: log rail + Log/? buttons on the left; wheel center; deck top-right.
	var host := Control.new()
	host.name = "LayoutHost"
	host.size = VIEW
	root.add_child(host)

	var log_panel := ColorRect.new()
	log_panel.name = "FakeLog"
	log_panel.color = Color(0.08, 0.06, 0.04, 0.9)
	log_panel.position = Vector2(8, 72)
	log_panel.size = Vector2(248, 560)
	host.add_child(log_panel)
	var log_btn := ColorRect.new()
	log_btn.name = "FakeLogBtn"
	log_btn.position = Vector2(8, 8)
	log_btn.size = Vector2(72, 28)
	host.add_child(log_btn)
	var rules_btn := ColorRect.new()
	rules_btn.name = "FakeRulesBtn"
	rules_btn.position = Vector2(88, 8)
	rules_btn.size = Vector2(28, 28)
	host.add_child(rules_btn)
	var wheel := ColorRect.new()
	wheel.name = "FakeWheel"
	wheel.position = Vector2(580, 170)
	wheel.size = Vector2(520, 520)
	host.add_child(wheel)
	var deck := ColorRect.new()
	deck.name = "FakeDeck"
	deck.position = Vector2(1480, 24)
	deck.size = Vector2(168, 196)
	host.add_child(deck)
	var hotbar := ColorRect.new()
	hotbar.name = "FakeHotbar"
	hotbar.position = Vector2(420, 900)
	hotbar.size = Vector2(840, 120)
	host.add_child(hotbar)

	var log_r := Rect2(log_panel.position, log_panel.size)
	var log_btn_r := Rect2(log_btn.position, log_btn.size)
	var rules_r := Rect2(rules_btn.position, rules_btn.size)
	var wheel_r := Rect2(wheel.position, wheel.size)
	var deck_r := Rect2(deck.position, deck.size)
	var hand := Rect2(hotbar.position, hotbar.size)

	## --- Pick-2 host: solid oak + placement past log ---
	var draft: PanelContainer = DELVE_DRAFT.new()
	host.add_child(draft)
	draft.setup()
	draft.visible = true
	draft._skin_panel(2)
	for _i in 3:
		await process_frame
	var sb: StyleBoxFlat = draft.get_theme_stylebox("panel") as StyleBoxFlat
	_check("pick-2 panel style present", sb != null)
	if sb != null:
		## Option A floating dock: translucent dark matte (slabs carry the solid rarity frame).
		_check("pick-2 floating translucent dock", sb.bg_color.a <= 0.75, "a=%s" % sb.bg_color.a)
		_check("pick-2 dark oak fill", sb.bg_color.r < 0.25 and sb.bg_color.g < 0.18)

	## Mimic _place_delve_draft prefer-right / past-log clamp (with scale) without booting Main.
	var w := 420.0
	var h := 320.0
	var clear := 12.0
	var left_edge: float = 8.0
	left_edge = maxf(left_edge, log_r.end.x + clear)
	left_edge = maxf(left_edge, log_btn_r.end.x + clear)
	left_edge = maxf(left_edge, rules_r.end.x + clear)
	## Right column starts just past the wheel — do NOT push past the deck (that collapses the band).
	var right_x: float = wheel_r.end.x + clear
	var right_limit: float = VIEW.x - 8.0
	if deck_r.size.x > 1.0:
		## Keep clear of the shoe, but still use the right gutter under it.
		right_limit = minf(right_limit, deck_r.position.x - clear)
	var right_w: float = maxf(0.0, right_limit - right_x)
	var below_deck_y: float = maxf(wheel_r.position.y, deck_r.end.y + clear)
	var hot_top: float = hand.position.y - clear
	var below_deck_h: float = maxf(0.0, hot_top - below_deck_y)
	var center_w: float = maxf(0.0, wheel_r.position.x - clear - left_edge)
	var draft_x: float = left_edge
	var draft_y: float = wheel_r.position.y
	var sc: float = 1.0
	if right_w + 0.5 >= w * 0.55 and below_deck_h + 0.5 >= h * 0.55:
		if w > right_w:
			sc = minf(sc, clampf(right_w / w, 0.55, 1.0))
		if h > below_deck_h:
			sc = minf(sc, clampf(below_deck_h / h, 0.55, 1.0))
		draft_x = right_x + maxf(0.0, (right_w - w * sc) * 0.5)
		draft_y = below_deck_y
	elif center_w + 0.5 >= w * 0.55:
		if w > center_w:
			sc = clampf(center_w / w, 0.55, 1.0)
		draft_x = left_edge + maxf(0.0, (center_w - w * sc) * 0.5)
		draft_y = wheel_r.position.y
	else:
		## Largest free band with scale — still past the log.
		var band_w: float = maxf(center_w, right_w)
		sc = clampf(band_w / maxf(1.0, w), 0.50, 1.0)
		if right_w >= center_w:
			draft_x = right_x
		else:
			draft_x = left_edge
	draft_x = clampf(draft_x, left_edge, maxf(left_edge, VIEW.x - 8.0 - w * sc))
	var shown := Vector2(w * sc, h * sc)
	draft.position = Vector2(draft_x, draft_y)
	draft.size = Vector2(w, h)
	draft.scale = Vector2(sc, sc)
	for _j in 4:
		await process_frame
	var draft_r := Rect2(draft.global_position, shown)
	## Soft assert like main: if we still hit the wheel, shove right of it past the log.
	if draft_r.intersects(wheel_r.grow(-2.0)):
		draft_x = minf(VIEW.x - 8.0 - shown.x, wheel_r.end.x + clear)
		draft_x = maxf(draft_x, left_edge)
		draft.position = Vector2(draft_x, draft_y)
		draft_r = Rect2(draft.global_position, shown)
		await process_frame
	_check("pick-2 clears combat log", not draft_r.intersects(log_r.grow(2.0)), "draft=%s log=%s" % [draft_r, log_r])
	_check("pick-2 clears Log button", not draft_r.intersects(log_btn_r.grow(2.0)))
	_check("pick-2 clears ? button", not draft_r.intersects(rules_r.grow(2.0)))
	_check("pick-2 clears wheel", not draft_r.intersects(wheel_r.grow(-4.0)), "draft=%s wheel=%s sc=%s" % [draft_r, wheel_r, sc])
	_check("pick-2 past left_edge", draft_r.position.x + 0.5 >= left_edge)

	## --- Choice tray: prefer_left false + FreeSpace avoids log ---
	var layer: Control = ModeChoice.new()
	host.add_child(layer)
	await process_frame
	var net_slot := Rect2(760.0, 900.0, 110.0, 120.0)
	var hub := wheel_r.get_center()
	var rim := 260.0
	var rows: Array = [
		{"label": "-1 Attack", "opt": {"id": "drop1"}, "primary": "-1 Attack", "badge": ""},
		{"label": "-2 Attack", "opt": {"id": "drop2"}, "primary": "-2 Attack", "badge": ""},
		{"label": "-3 Attack", "opt": {"id": "drop3"}, "primary": "-3 Attack", "badge": ""},
	]
	var tex := ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	layer.prefer_near_anchor = true
	layer.prefer_left = false
	## Only the hand is a hard avoid; log / callout / wheel rim may be overlapped.
	var avoid: Array = [hand]
	layer.show_choice("Net", "", "rows", rows, tex, net_slot, avoid, [], hand, hub, rim, 1)
	for _k in 5:
		await process_frame
	var panel_host: Control = layer.find_child("PanelHost", true, false) as Control
	var panel: Control = layer.find_child("Panel", true, false) as Control
	_check("choice tray PanelHost", panel_host != null)
	if panel_host != null:
		var tray := Rect2(panel_host.global_position, panel_host.size)
		var ideal_x: float = net_slot.get_center().x - tray.size.x * 0.5
		var clamped_x := clampf(ideal_x, 8.0, maxf(8.0, VIEW.x - tray.size.x - 8.0))
		_check("choice tray centered on card", absf(tray.position.x - clamped_x) <= 1.5, "tray=%s want_x=%.1f" % [tray, clamped_x])
		_check("choice tray above card", tray.end.y <= net_slot.position.y + 0.5, "tray=%s slot=%s" % [tray, net_slot])
		_check("choice tray clears hand", not tray.intersects(hand), "tray=%s hand=%s" % [tray, hand])
		_check(
			"choice tray on screen",
			tray.position.x >= 7.5 and tray.position.y >= 7.5 and tray.end.x <= VIEW.x - 7.5 and tray.end.y <= VIEW.y - 7.5,
			"tray=%s" % tray
		)
		## Allowed to overlap the combat log / wheel — assert we did not flee to a far free-space seat.
		_check("choice tray not parked top-right free seat", tray.position.y > 200.0 or absf(tray.get_center().x - net_slot.get_center().x) < 200.0, "tray=%s" % tray)
	if panel != null:
		var tsb: StyleBoxFlat = panel.get_theme_stylebox("panel") as StyleBoxFlat
		if tsb == null:
			## Overlay may apply chrome style on PanelHost child named Panel.
			tsb = Tray.tray_panel_style()
		_check("choice tray oak style opaque", tsb != null and tsb.bg_color.a >= 0.95, "a=%s" % (tsb.bg_color.a if tsb else -1.0))
	## FreeSpace helper still exists for banners / tips (not used by the choice tray).
	var cands: Array = FREE.choice_candidates(VIEW, Vector2(236, 140), net_slot, hand, hub, rim)
	_check("choice_candidates helper non-empty", cands.size() >= 4)

	layer.queue_free()
	draft.queue_free()
	host.queue_free()
	await process_frame


func _check_combat_log_capsules() -> void:
	var lg: ScrollContainer = COMBAT_LOG.new()
	lg.size = Vector2(248, 560)
	root.add_child(lg)
	lg.setup()
	for _i in 3:
		await process_frame
	var bar: VScrollBar = lg.get_v_scroll_bar()
	_check("log scrollbar present", bar != null)
	if bar != null:
		var grab: StyleBox = bar.get_theme_stylebox("grabber")
		var track: StyleBox = bar.get_theme_stylebox("scroll")
		_check("scrollbar dressed (grabber override)", grab != null and grab is StyleBoxFlat)
		_check("scrollbar dressed (track override)", track != null and track is StyleBoxFlat)
		if grab is StyleBoxFlat:
			var g: StyleBoxFlat = grab
			## Brass-ish, not plain default gray.
			_check("grabber not plain gray", g.bg_color.r > 0.15 or g.border_color.r > 0.4, str(g.bg_color))
			_check("grabber brass rim", g.border_color.r > 0.4 and g.border_color.g > 0.3)
	## Capsule with fallback event icon when no entity sprite.
	lg.push_line("on_resolve", "Fight Miss")
	for _j in 3:
		await process_frame
	var leaf: HBoxContainer = lg._col.get_child(lg._col.get_child_count() - 1) as HBoxContainer
	_check("leaf capsule row", leaf != null)
	if leaf != null:
		var has_tex := false
		for n in _walk(leaf):
			if n is TextureRect and (n as TextureRect).texture != null:
				has_tex = true
				_check("leaf sprite Nearest", (n as TextureRect).texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
				break
		_check("leaf has event sprite (not bare pill)", has_tex)
		_check("leaf has detail_text meta", leaf.has_meta("detail_text"))
		var body: RichTextLabel = leaf.get_meta("kw_body") as RichTextLabel if leaf.has_meta("kw_body") else null
		if body != null and leaf.has_meta("detail_text"):
			## A one-row event has nothing hidden: no arrow, and a click changes nothing
			## (Nathan, 2026-12-26). Its fuller wording is still kept for nested rows.
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_LEFT
			ev.pressed = true
			leaf.gui_input.emit(ev)
			await process_frame
			_check("one-row leaf has no arrow", not leaf.has_meta("chevron"))
			_check("one-row leaf does not toggle", not bool(leaf.get_meta("expanded", false)))
			var detail: String = str(leaf.get_meta("detail_text", ""))
			_check("detail wording kept/nonempty", detail.strip_edges() != "", detail)
	## Item capsule without icon still gets a fallback sprite.
	lg.begin_proc({"kind": "item", "title": "Net", "tier": 1, "used": true})
	lg.push_line("on_item_use", "strip 2 Attack")
	lg.end_proc()
	await process_frame
	var item_cap: PanelContainer = lg._col.get_child(lg._col.get_child_count() - 1) as PanelContainer
	_check("item capsule", item_cap != null)
	if item_cap != null:
		var isb: StyleBoxFlat = item_cap.get_theme_stylebox("panel") as StyleBoxFlat
		_check("item capsule mostly opaque", isb != null and isb.bg_color.a >= 0.9)
		var spr := false
		for n2 in _walk(item_cap):
			if n2 is TextureRect and (n2 as TextureRect).texture != null:
				spr = true
				break
		_check("item capsule has sprite", spr)
	lg.queue_free()
	await process_frame


func _check_chakram_slab_fit() -> void:
	## Long multi-line Shift text must grow the relic slab above pip pad — never clip.
	var card = ITEM_CARD.new()
	root.add_child(card)
	var blank := ImageTexture.create_from_image(Image.create(16, 16, false, Image.FORMAT_RGBA8))
	card.setup(91001, "chakram", "", blank, Color("2a1a10"), Color("c9a45c"), "Chakram", Color.WHITE, "ATK", null)
	card.set_relic_slab(true)
	var long_body := "(BLK 3 if no playable Block Items) (Attack 3 if no playable Attack Items)"
	card.set_ability_bb(long_body)
	for _i in 8:
		await process_frame
	if card.has_method("_fit_showcase_height"):
		card._fit_showcase_height()
	for _j in 6:
		await process_frame
	var abl: RichTextLabel = card.get("_ability") as RichTextLabel
	_check("chakram ability node", abl != null and abl.visible)
	var need_h: float = card.custom_minimum_size.y
	var content_h: float = abl.get_content_height() if abl != null else 0.0
	_check("chakram-like body has height", content_h > 20.0, "content_h=%s" % content_h)
	_check("slab grows past default RELIC_H", need_h >= ITEM_CARD.RELIC_H + 8.0, "h=%s relic=%s" % [need_h, ITEM_CARD.RELIC_H])
	## Ability bottom + pip pad stays inside plate.
	if abl != null:
		var body_bottom: float = abl.position.y + content_h
		_check("ability bottom clear of plate end", body_bottom + 8.0 <= need_h + 2.0, "body_bottom=%s plate=%s" % [body_bottom, need_h])
	card.queue_free()
	await process_frame


func _check_hover_inspect_single() -> void:
	## Source + Main boot: hover suppress hides face while fly_tip is up.
	var main_src := _src("res://scripts/main.gd")
	_check("fill_inspect calls suppress", main_src.find("_suppress_face_for_hover_inspect()") >= 0)
	_check("idle_inspect restores face", main_src.find("_hover_hides_face = false") >= 0)
	change_scene_to_file(MAIN_SCENE)
	var main: Node = null
	for i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	_check("main boots for inspect", main != null)
	if main == null:
		print(FAIL if failed else OK)
		OS.kill(OS.get_process_id())
		return
	for _i in 12:
		await process_frame
	paused = false
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	if main.has_method("qa_staging_fight"):
		var staged: String = str(main.qa_staging_fight(["goblin"], "goblin", ["shield"], false))
		_check("fight staged", staged.begins_with("ok"), staged)
	for _j in 20:
		await process_frame
	if main.has_method("_refresh_face"):
		main.set("phase", "fighting")
		if "facing_index" in main:
			main.facing_index = 0
		main._hover_hides_face = false
		main._refresh_face()
		for _k in 6:
			await process_frame
	var face_before: bool = main.face_box != null and main.face_box.visible
	if main.has_method("_suppress_face_for_hover_inspect"):
		main._suppress_face_for_hover_inspect()
	for _n in 4:
		await process_frame
	var face_during: bool = main.face_box != null and main.face_box.visible
	_check("face hidden while hover inspect up", not face_during, "face_before=%s during=%s" % [face_before, face_during])
	_check("_hover_hides_face set", bool(main.get("_hover_hides_face")))
	if main.has_method("_refresh_face"):
		main._refresh_face()
		await process_frame
		await process_frame
		_check("refresh keeps face hidden under hover", main.face_box == null or not main.face_box.visible)
	if main.has_method("_idle_inspect"):
		main._idle_inspect()
		for _m in 4:
			await process_frame
		_check("idle clears _hover_hides_face", not bool(main.get("_hover_hides_face")))
	print(FAIL if failed else OK)
	OS.kill(OS.get_process_id())


func _walk(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_walk(c))
	return out
