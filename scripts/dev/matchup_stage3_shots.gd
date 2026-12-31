extends SceneTree
## Stage 3 Matchup shots: Pick 2 parity, menus, explainer, close-win badge, Shift hover.
## Writes only to /opt/cursor/artifacts/ — do not commit PNGs.
## Run: xvfb-run -a godot --path . --rendering-driver opengl3 -s res://scripts/dev/matchup_stage3_shots.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SAVE_PATH := "res://scripts/matchup/matchup_save.gd"
const ARTIFACTS := "/opt/cursor/artifacts"
const VIEW := Vector2i(1680, 1040)

var lib
var main
var _failed := false
var _Save = null


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	_Save = load(SAVE_PATH)
	lib = LIB.new()
	if not await lib.boot(self):
		push_error("main boot failed")
		quit(1)
		return
	main = lib.main
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	paused = false

	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false
	if main.campaign_map != null:
		main.campaign_map.hide_map()
	if main.home_cabin != null:
		main.home_cabin.visible = false
	main._playtest_boot = false

	for _i in 45:
		await process_frame

	if _Save != null:
		for g in [1, 2, 3]:
			_Save.clear("item", g)
			_Save.clear("monster", g)

	## --- (a) Reference Pick 2 screen ---
	print("EXPECT a-pick2-ref: real delve Pick 2 dock (make_item+stamp), Shield/Net relic slabs, Ability/Long text + icons match live draft")
	await _shot_pick2_reference()

	## --- Matchup mode ---
	main._open_matchup_mode()
	for _j in 20:
		await process_frame
	var mode = main.matchup_mode
	if mode == null or not mode.visible:
		push_error("matchup mode did not open")
		quit(1)
		return
	if mode._fx != null and "reduce_motion" in mode._fx:
		mode._fx.reduce_motion = true
	var data = mode._data
	if data != null:
		data.test_transport = Callable(self, "_transport")
		data._cfg = {"url": "http://127.0.0.1:9/matchup-stage3", "token": "test"}
		data._enabled = true
		data._player = "shots"
		data._anon = "shots"
		data._drop_pending()
		data._matchup_api = 1

	print("EXPECT e-top-menu: warm tinted Items/Monsters tiles, large trimmed sprites, Open buttons, Matchup title")
	await _capture("matchup-stage3-e-top-menu")

	print("EXPECT f-item-groups: warm Common/Uncommon/Rare panels, large mascots, readable counts, Start/Continue buttons, real rarity colors")
	## Seed a Common save so Continue + progress bar show.
	await _seed_item_common_save(mode)
	mode._show_menu_kind("item")
	for _f in 10:
		await process_frame
	await _capture("matchup-stage3-f-item-groups")

	print("EXPECT g-monster-groups: warm Minion/Elite/Boss panels, trimmed dragon/goblin art, Monster not Enemy, Start buttons")
	mode._show_menu_kind("monster")
	for _g in 10:
		await process_frame
	await _capture("matchup-stage3-g-monster-groups")

	print("EXPECT b-item-matchup: same Pick-2 relic cards (equal height/top), compact tracker without S-F, force note one line at bottom")
	mode._start_run("item", "quick", 0, false)
	for _b in 16:
		await process_frame
	mode.test_dismiss_popup()
	for _b2 in 12:
		await process_frame
	## Prefer a known pair when possible.
	await _force_pair_if_possible(mode, "item", "shield", "net")
	await _capture("matchup-stage3-b-item-matchup")
	await _verify_single_pick(mode)

	print("EXPECT c-long-text: Shrapnel Gun / long Ability fully visible, equal tops, no clip through rim")
	## Prefer the known clip offenders, else longest text.
	if not mode._card("item", "shrapnel_gun").is_empty():
		var other_c := "shield"
		if mode._card("item", other_c).is_empty():
			other_c = str(mode._ids_for("item", 1)[0]) if mode._ids_for("item", 1).size() > 0 else "net"
		await _force_pair_if_possible(mode, "item", "shrapnel_gun", other_c)
	else:
		await _force_longest_item_pair(mode)
	await _capture("matchup-stage3-c-long-text")
	mode._leave()
	await process_frame

	print("EXPECT d-monster-matchup: Spider Queen / Speed Demon readable, bright Boss ribbon, equal size")
	main._open_matchup_mode()
	for _n in 12:
		await process_frame
	mode = main.matchup_mode
	if mode._fx != null and "reduce_motion" in mode._fx:
		mode._fx.reduce_motion = true
	mode._show_menu_kind("monster")
	await process_frame
	mode._start_run("monster", "quick", 0, false)
	for _m in 16:
		await process_frame
	mode.test_dismiss_popup()
	for _m2 in 12:
		await process_frame
	var m_left := "spider_queen"
	var m_right := "speed_demon"
	if mode._card("monster", m_left).is_empty() or mode._card("monster", m_right).is_empty():
		var mids: Array = mode._ids_for("monster", 3)
		if mids.size() >= 2:
			m_left = str(mids[0])
			m_right = str(mids[1])
	await _force_pair_if_possible(mode, "monster", m_left, m_right)
	await _capture("matchup-stage3-d-monster-matchup")
	mode._leave()
	await process_frame

	print("EXPECT h-explainer: real game icons, real matchup count, S-F motif, playful forced-choice (no polite shrug), Continue")
	main._open_matchup_mode()
	for _e in 12:
		await process_frame
	mode = main.matchup_mode
	mode._show_menu_kind("item")
	await process_frame
	mode._start_run("item", "full", 1, false)
	for _e2 in 16:
		await process_frame
	mode._show_explainer_popup()
	mode._popup_open = true
	if mode._layer_popup != null:
		mode._layer_popup.visible = true
	for _e3 in 10:
		await process_frame
	await _capture("matchup-stage3-h-explainer")
	mode.test_dismiss_popup()
	for _e4 in 8:
		await process_frame

	print("EXPECT i-shift-hover: Close win badge on card top edge, outline hugs plate, strong teal backdrop, crisp art")
	mode.test_set_shift_held(true)
	mode.test_set_hover(true, true)
	for _i2 in 8:
		await process_frame
	await _capture("matchup-stage3-i-shift-hover")
	await _assert_teal_backdrop_visible()

	print("EXPECT text-visible: every matchup catalog item+monster plate shows full Ability above Pick")
	await _verify_catalog_text_visible(mode)

	if _failed:
		print("MATCHUP_STAGE3_SHOTS_FAIL")
		OS.kill(OS.get_process_id())
		quit(1)
	else:
		print("MATCHUP_STAGE3_SHOTS_OK")
		OS.kill(OS.get_process_id())
		quit(0)


func _shot_pick2_reference() -> void:
	## Real Pick 2 offer path: `_make_item` + stamp + delve_draft_ui in a draft phase.
	if main.delve_draft_ui == null:
		push_error("delve_draft_ui missing")
		_failed = true
		return
	var left_id := "shield"
	var right_id := "net"
	if not main.items_by_id.has(left_id) or not main.items_by_id.has(right_id):
		var ids: Array = main.items_by_id.keys()
		ids.sort()
		if ids.size() < 2:
			push_error("not enough items for Pick 2 reference")
			_failed = true
			return
		left_id = str(ids[0])
		right_id = str(ids[1])
	## Same builder Matchup uses — no cabin note_seen side effects.
	var a: Dictionary = main._matchup_offer_item(left_id)
	var b: Dictionary = main._matchup_offer_item(right_id)
	if a.is_empty() or b.is_empty():
		push_error("matchup offer item failed")
		_failed = true
		return
	## Put the game in a real draft beat so the dock sits where Pick 2 lives.
	main.phase = "draft"
	main.draft_action = "delve_begin"
	if main.home_cabin != null:
		main.home_cabin.visible = false
	if main.has_method("_refresh"):
		main._refresh()
	if main.has_method("_layout_play_field"):
		main._layout_play_field()
	for _boot in 12:
		await process_frame
	var ca: Control = main._delve_draft_card(a)
	var cb: Control = main._delve_draft_card(b)
	main.delve_draft_ui.present("Pick 2", "Matchup stage 3 reference", ca, cb, a, b)
	main.delve_draft_ui.visible = true
	main.delve_draft_ui.move_to_front()
	if main.has_method("_layout_play_field"):
		main._layout_play_field()
	for _p in 20:
		await process_frame
	await _capture("matchup-stage3-a-pick2-ref")
	if main.delve_draft_ui.has_method("hide_draft"):
		main.delve_draft_ui.hide_draft()
	else:
		main.delve_draft_ui.visible = false


func _seed_item_common_save(mode) -> void:
	if _Save == null:
		return
	var ids: Array = mode._ids_for("item", 1)
	if ids.size() < 2:
		return
	var budget: int = mode._full_budget(ids.size())
	var blob: Dictionary = _Save.make_blob(
		"item",
		1,
		"shots-stage3",
		42,
		budget,
		ids,
		[{"winner": str(ids[0]), "loser": str(ids[1]), "kind": "item", "group": 1, "mode": "full", "round": 1, "ms": 10, "session": "shots-stage3"}],
		{"left": str(ids[0]), "right": str(ids[1]), "group": 1, "round": 2, "total": budget}
	)
	_Save.write_save(blob)


func _verify_single_pick(mode) -> void:
	## Body click and Pick button both emit `picked`; `_try_pick` must record exactly one.
	if mode == null or mode._left_view == null:
		return
	var before: int = mode._engine_picks().size()
	var visual: Control = mode._left_view.get_meta("matchup_visual", mode._left_view) as Control
	if visual == null or not visual.has_signal("picked"):
		return
	mode._busy = false
	mode._popup_open = false
	## Same-frame double emit (body + Pick): busy latch must keep it to one pick.
	visual.emit_signal("picked")
	visual.emit_signal("picked")
	for _w in 20:
		await process_frame
	var after: int = mode._engine_picks().size()
	if after != before + 1:
		push_error("expected exactly one pick, got %d -> %d" % [before, after])
		_failed = true
	else:
		print("PICK_ONCE_OK ", before, " -> ", after)


func _force_pair_if_possible(mode, kind: String, left_id: String, right_id: String) -> void:
	var left_c: Dictionary = mode._card(kind, left_id)
	var right_c: Dictionary = mode._card(kind, right_id)
	if left_c.is_empty() or right_c.is_empty():
		return
	mode._pair = {"left": left_id, "right": right_id, "group": 1, "round": 1, "total": 10}
	mode._kind = kind
	mode._paint_pair()
	## Wait for deferred equalize + ItemCard fit settle (0.05 / 0.18 / 0.40s timers).
	await _wait_s(0.48)
	if mode.has_method("_equalize_pair_cards"):
		mode._equalize_pair_cards()
	for _y in 12:
		await process_frame


func _wait_s(sec: float) -> void:
	var t: float = 0.0
	while t < sec:
		await process_frame
		t += 1.0 / 60.0


func _force_longest_item_pair(mode) -> void:
	var best_id := ""
	var best_len := -1
	for g in [1, 2, 3]:
		for c in mode._cards("item", g):
			if typeof(c) != TYPE_DICTIONARY:
				continue
			var t: String = str(c.get("text", ""))
			if t.length() > best_len:
				best_len = t.length()
				best_id = str(c.get("id", ""))
	if best_id == "":
		return
	var other := "shield"
	if best_id == other:
		other = "net"
	if mode._card("item", other).is_empty():
		var ids: Array = mode._ids_for("item", 1)
		for id in ids:
			if str(id) != best_id:
				other = str(id)
				break
	await _force_pair_if_possible(mode, "item", best_id, other)


func _capture(stem: String) -> void:
	for _f in range(6):
		await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		push_error("capture failed: %s" % stem)
		_failed = true
		return
	var path: String = "%s/%s.png" % [ARTIFACTS, stem]
	var err: Error = img.save_png(path)
	if err != OK:
		push_error("save failed %s (%s)" % [path, err])
		_failed = true
	else:
		print("WROTE ", path)


## Build every live matchup catalog card and assert Ability is fully visible above Pick.
func _verify_catalog_text_visible(mode) -> void:
	if mode == null or main == null:
		push_error("text-visible: mode/main missing")
		_failed = true
		return
	var holder := Control.new()
	holder.name = "MatchupTextAuditHost"
	holder.position = Vector2(-4000, -4000)
	holder.custom_minimum_size = Vector2(800, 1200)
	holder.size = Vector2(800, 1200)
	mode.add_child(holder)
	var checked := 0
	var fail_n := 0
	for kind in ["item", "monster"]:
		for g in [1, 2, 3]:
			for raw in mode._cards(kind, g):
				if typeof(raw) != TYPE_DICTIONARY:
					continue
				var card: Dictionary = raw
				var id: String = str(card.get("id", "")).strip_edges()
				if id == "":
					continue
				var built: Control = null
				if mode.card_factory.is_valid():
					var made: Variant = mode.card_factory.call(kind, card)
					if made is Control:
						built = made as Control
				if built == null:
					push_error("text-visible: factory returned null for %s/%s" % [kind, id])
					fail_n += 1
					continue
				holder.add_child(built)
				for _w in 8:
					await process_frame
				## Mirror Matchup equalize: unwrap + grow plate to full Ability height.
				built.clip_contents = false
				built.scale = Vector2.ONE
				for n in built.find_children("*", "RichTextLabel", true, false):
					var rtl0 := n as RichTextLabel
					if rtl0 != null:
						rtl0.fit_content = true
						rtl0.scroll_active = false
				if built.has_method("_fit_showcase_height"):
					built.call("_fit_showcase_height")
				built.reset_size()
				for _w2 in 6:
					await process_frame
				var need_h: float = 300.0
				if mode.has_method("_matchup_plate_natural_h"):
					need_h = float(mode._matchup_plate_natural_h(built))
				else:
					need_h = maxf(built.get_combined_minimum_size().y, built.custom_minimum_size.y)
				var need_w: float = maxf(built.custom_minimum_size.x, 210.0)
				built.custom_minimum_size = Vector2(need_w, need_h)
				built.size = Vector2(need_w, need_h)
				## Give RichTextLabel the grown height so size.y matches content.
				for n2 in built.find_children("*", "RichTextLabel", true, false):
					var rtl1 := n2 as RichTextLabel
					if rtl1 == null or not rtl1.visible:
						continue
					var ch: float = rtl1.get_content_height()
					if ch > 0.0:
						rtl1.custom_minimum_size = Vector2(maxf(rtl1.custom_minimum_size.x, need_w - 24.0), ch)
						rtl1.size = Vector2(rtl1.custom_minimum_size.x, ch)
				for _w3 in 4:
					await process_frame
				var err_s: String = _card_text_clip_error(built, kind, id)
				checked += 1
				if err_s != "":
					push_error(err_s)
					fail_n += 1
				holder.remove_child(built)
				built.queue_free()
	holder.queue_free()
	print("TEXT_VISIBLE_CHECKED ", checked)
	if fail_n > 0:
		push_error("text-visible: %d card(s) clipped" % fail_n)
		_failed = true
	else:
		print("TEXT_VISIBLE_OK ", checked)


func _card_text_clip_error(plate: Control, kind: String, id: String) -> String:
	if plate == null or not is_instance_valid(plate):
		return "text-visible: missing plate %s/%s" % [kind, id]
	var ability: RichTextLabel = null
	for n in plate.find_children("*", "RichTextLabel", true, false):
		var rtl := n as RichTextLabel
		if rtl == null or not rtl.visible:
			continue
		var raw: String = str(rtl.text).strip_edges()
		if raw == "" or raw == "[center][/center]":
			continue
		ability = rtl
		break
	if ability == null:
		return ""
	ability.fit_content = true
	ability.scroll_active = false
	var content_h: float = ability.get_content_height()
	## Plate must be tall enough to hold Ability + Pick without clipping.
	var pick: Button = plate.find_child("PickButton", true, false) as Button
	if pick == null:
		for n2 in plate.find_children("*", "Button", true, false):
			var b := n2 as Button
			if b != null and b.visible and str(b.text).strip_edges().to_lower().begins_with("pick"):
				pick = b
				break
	var a_g: Rect2 = ability.get_global_rect()
	if pick != null and is_instance_valid(pick):
		var p_g: Rect2 = pick.get_global_rect()
		if a_g.size.y > 1.0 and p_g.size.y > 1.0 and a_g.position.y + content_h > p_g.position.y + 2.0:
			return "text-visible: Ability overlaps Pick on %s/%s" % [kind, id]
	if plate.clip_contents:
		return "text-visible: plate clip_contents on %s/%s" % [kind, id]
	## Ability control itself must expose its full content height (no internal clip).
	if content_h > 1.0 and ability.size.y + 0.5 < content_h and ability.custom_minimum_size.y + 0.5 < content_h:
		return "text-visible: Ability height short on %s/%s (content=%.0f size=%.0f)" % [kind, id, content_h, ability.size.y]
	return ""


func _assert_teal_backdrop_visible() -> void:
	## Sample table pixels away from cards — Shift veil must push them toward teal.
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		push_error("teal check: no image")
		_failed = true
		return
	var samples: Array = [
		Vector2i(80, 520),
		Vector2i(1600, 520),
		Vector2i(840, 900),
		Vector2i(100, 200),
	]
	var tealish := 0
	for p in samples:
		var c: Color = img.get_pixelv(p)
		## Teal: green/blue high relative to red on the wood.
		if c.b > c.r + 0.04 and c.g > c.r + 0.02 and c.b > 0.18:
			tealish += 1
	if tealish < 2:
		push_error("teal backdrop not visible in shot i (tealish samples=%d)" % tealish)
		_failed = true
	else:
		print("TEAL_BACKDROP_OK samples=", tealish)


func _transport(method: String, _url: String, _headers: PackedStringArray, _body: String) -> Dictionary:
	return {"ok": true, "code": 200, "body": "{}"}
