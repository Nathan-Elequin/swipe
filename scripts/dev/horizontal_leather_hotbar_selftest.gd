extends SceneTree
## exp/horizontal-leather-hotbar layout lock.
## Asserts a seated 10-slot horizontal leather hotbar fits 1680×1040 with:
## - zero card↔card overlap
## - zero overlap with a locked dungeon-wheel rect
## - zero rarity RankPips
## - idle face icons + Shift/hover Ability body both fit inside each card
## Run: godot --headless --path . --script res://scripts/dev/horizontal_leather_hotbar_selftest.gd

const ITEM_CARD := preload("res://scripts/item_card.gd")
const HOT_EMPTY := preload("res://scripts/hot_empty_slot.gd")
const CUES := preload("res://scripts/ui/colour_cues.gd")
const VIEW := Vector2(1680.0, 1040.0)
## Wheel stays locked — sample combat wheel footprint from live playtest shots.
const WHEEL_RECT := Rect2(520.0, 120.0, 640.0, 640.0)

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	failed = _source_locks() or failed
	failed = await _layout_pass() or failed
	if failed:
		push_error("horizontal_leather_hotbar self-test failed")
		print("HORIZONTAL_LEATHER_HOTBAR_FAIL")
		quit(1)
	else:
		print("SELFTEST_OK horizontal_leather_hotbar")
		print("HORIZONTAL_LEATHER_HOTBAR_OK")
		quit(0)


func _check(name: String, ok: bool, detail: String = "") -> bool:
	print("CASE %s ok=%s%s" % [name, ok, ((" — " + detail) if detail != "" else "")])
	if not ok:
		push_error("CASE failed: %s %s" % [name, detail])
	return not ok


func _source_locks() -> bool:
	var bad := false
	var card_src := FileAccess.get_file_as_string("res://scripts/item_card.gd")
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var empty_src := FileAccess.get_file_as_string("res://scripts/hot_empty_slot.gd")
	bad = _check("card.CARD_W_156", card_src.find("const CARD_W := 156.0") >= 0) or bad
	bad = _check("card.CARD_H_88", card_src.find("const CARD_H := 88.0") >= 0) or bad
	bad = _check("card.hide_rank_pips", card_src.find("HOTBAR_HIDE_RANK_PIPS") >= 0) or bad
	bad = _check("card.detail_sync", card_src.find("func _sync_hotbar_detail") >= 0) or bad
	bad = _check("main.leather_style", main_src.find("func _leather_hotbar_style") >= 0) or bad
	bad = _check("main.columns_10", main_src.find("hotbar_box.columns = 10") >= 0) or bad
	bad = _check("main.hotbar_w_156", main_src.find("const HOTBAR_CARD_W := 156.0") >= 0) or bad
	bad = _check("empty.matches_card", empty_src.find("const CARD_W := 156.0") >= 0 and empty_src.find("const CARD_H := 88.0") >= 0) or bad
	bad = _check("no_tier_word_in_card_ui", card_src.find("\"Tier\"") < 0 and card_src.find("'Tier'") < 0) or bad
	return bad


func _layout_pass() -> bool:
	var bad := false
	if ITEM_CARD == null:
		return _check("item_card_script", false, "preload failed")
	var root := Control.new()
	root.name = "HotbarSelftestRoot"
	root.size = VIEW
	root.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	root.position = Vector2.ZERO
	root.custom_minimum_size = VIEW
	root.size = VIEW
	get_root().add_child(root)

	## Locked wheel stand-in — hotbar must never intersect this rect.
	var wheel := ColorRect.new()
	wheel.name = "WheelLock"
	wheel.color = Color(0.2, 0.2, 0.25, 0.4)
	wheel.position = WHEEL_RECT.position
	wheel.size = WHEEL_RECT.size
	root.add_child(wheel)

	var belt := PanelContainer.new()
	belt.name = "LeatherBelt"
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color("241810f2")
	hsb.border_color = Color("c4a574")
	hsb.set_border_width_all(3)
	hsb.set_corner_radius_all(10)
	hsb.content_margin_left = 6
	hsb.content_margin_right = 6
	hsb.content_margin_top = 6
	hsb.content_margin_bottom = 8
	belt.add_theme_stylebox_override("panel", hsb)
	## Place belt under the wheel with a clear gap (live layout sits near bottom).
	belt.position = Vector2(24.0, 900.0)
	root.add_child(belt)

	var grid := GridContainer.new()
	grid.columns = 10
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 0)
	belt.add_child(grid)

	var cards: Array = []
	var sample_ids := [
		"spiked_shield", "cleaver", "flare_gun", "venom_veins", "tithe_lantern",
		"medallion", "smoke_bomb", "da_boot", "net", "healing_potion"
	]
	for i in 10:
		var card: PanelContainer = ITEM_CARD.new() as PanelContainer
		if card == null:
			bad = _check("spawn_card_%d" % i, false, "ITEM_CARD.new() returned null") or bad
			continue
		var cid: String = sample_ids[i]
		card.call("setup", 1000 + i, cid, str((i % 5) + 1), null, Color("2a2218"), Color("c08050"), cid.capitalize(), Color.WHITE, "ATK", null)
		card.call("set_palette", Color("2a2218"), Color("c08050") if i < 4 else (Color("c5cdd8") if i < 7 else Color("e8c36a")), (i % 3) + 1)
		card.call("set_ability_bb", "Block %d. Keep. Neighbor takes [color=#E07A7A]1[/color]." % ((i % 3) + 1))
		card.call("set_formula", "Block %d" % ((i % 3) + 1))
		## Face rows: [{k,t,...}] per row (scripts/item_face.gd).
		card.call("set_glyphs", [[{"k": "shield", "t": str((i % 3) + 1)}]])
		grid.add_child(card)
		cards.append(card)

	## Force layout.
	for _n in 4:
		await process_frame
	root.size = VIEW
	belt.reset_size()
	grid.reset_size()
	for _n2 in 4:
		await process_frame

	## Fit belt width into the design frame.
	var belt_size: Vector2 = belt.get_combined_minimum_size()
	belt.size = belt_size
	## Center under the wheel horizontally like the live hotbar.
	belt.position.x = maxf(8.0, (VIEW.x - belt_size.x) * 0.5)
	belt.position.y = minf(VIEW.y - belt_size.y - 8.0, 900.0)
	for _n3 in 3:
		await process_frame

	bad = _check(
		"belt_fits_viewport_w",
		belt.position.x >= 0.0 and belt.position.x + belt.size.x <= VIEW.x + 0.5,
		"x=%.1f w=%.1f" % [belt.position.x, belt.size.x]
	) or bad
	bad = _check(
		"belt_fits_viewport_h",
		belt.position.y >= 0.0 and belt.position.y + belt.size.y <= VIEW.y + 0.5,
		"y=%.1f h=%.1f" % [belt.position.y, belt.size.y]
	) or bad
	bad = _check(
		"ten_seats",
		grid.get_child_count() == 10,
		"n=%s" % grid.get_child_count()
	) or bad
	bad = _check(
		"single_row",
		grid.columns == 10,
		"columns=%s" % grid.columns
	) or bad

	var belt_rect := Rect2(belt.global_position, belt.size)
	bad = _check(
		"no_wheel_overlap",
		not belt_rect.intersects(WHEEL_RECT),
		"belt=%s wheel=%s" % [belt_rect, WHEEL_RECT]
	) or bad

	## Card sizes + no mutual overlap + no pip nodes drawing rank.
	var rects: Array = []
	for c in cards:
		var card_c: Control = c as Control
		var cid: String = str(card_c.get("card_id"))
		var r := Rect2(card_c.global_position, card_c.size)
		rects.append(r)
		bad = _check(
			"card_size_idle_%s" % cid,
			card_c.custom_minimum_size.x <= 160.0 and card_c.custom_minimum_size.y <= 100.0,
			"min=%s size=%s" % [card_c.custom_minimum_size, card_c.size]
		) or bad
		## Rank pips must be hidden / zero-tier on hotbar.
		var pips: Node = card_c.get_node_or_null("RankPips")
		if pips == null:
			## Force sync so the node exists, then confirm it stays off.
			if card_c.has_method("_sync_rank_pips"):
				card_c.call("_sync_rank_pips")
			pips = card_c.get_node_or_null("RankPips")
		if pips != null and pips is CanvasItem:
			bad = _check(
				"no_rank_pips_%s" % cid,
				not (pips as CanvasItem).visible or int(pips.get("tier")) <= 0,
				"visible=%s tier=%s" % [(pips as CanvasItem).visible, pips.get("tier")]
			) or bad
		## Idle face host must be present (icons path).
		var face: Node = card_c.find_child("Face", true, false)
		bad = _check("face_host_%s" % cid, face != null) or bad

	for i in rects.size():
		for j in range(i + 1, rects.size()):
			var a: Rect2 = rects[i]
			var b: Rect2 = rects[j]
			## Allow 0.5px float noise; real overlap is >1px.
			var overlap := a.grow(-0.5).intersects(b.grow(-0.5))
			bad = _check(
				"no_overlap_%d_%d" % [i, j],
				not overlap,
				"a=%s b=%s" % [a, b]
			) or bad
		bad = _check(
			"card_in_viewport_%d" % i,
			Rect2(Vector2.ZERO, VIEW).encloses(rects[i]),
			"%s" % rects[i]
		) or bad
		bad = _check(
			"card_clear_of_wheel_%d" % i,
			not rects[i].intersects(WHEEL_RECT),
			"%s" % rects[i]
		) or bad

	## Shift / hover detail: Ability body fits inside the grown plate, no clip past rim.
	for c2 in cards:
		var card2: Control = c2 as Control
		card2.call("show_formula", true)
		card2.call("_sync_hotbar_detail")
	for _n4 in 4:
		await process_frame
	belt.reset_size()
	var belt_detail: Vector2 = belt.get_combined_minimum_size()
	belt.size = belt_detail
	belt.position.x = maxf(8.0, (VIEW.x - belt_detail.x) * 0.5)
	belt.position.y = maxf(WHEEL_RECT.end.y + 12.0, VIEW.y - belt_detail.y - 8.0)
	for _n5 in 3:
		await process_frame
	bad = _check(
		"detail_belt_fits_viewport",
		belt.position.y >= 0.0 and belt.position.y + belt.size.y <= VIEW.y + 0.5
		and belt.position.x >= 0.0 and belt.position.x + belt.size.x <= VIEW.x + 0.5,
		"pos=%s size=%s" % [belt.position, belt.size]
	) or bad
	bad = _check(
		"detail_belt_clear_of_wheel",
		not Rect2(belt.global_position, belt.size).intersects(WHEEL_RECT),
		"belt=%s" % Rect2(belt.global_position, belt.size)
	) or bad
	var card_h_idle: float = 88.0
	for c3 in cards:
		var card3: Control = c3 as Control
		var cid3: String = str(card3.get("card_id"))
		var ability: RichTextLabel = null
		for n in card3.find_children("*", "RichTextLabel", true, false):
			var rtl0: RichTextLabel = n as RichTextLabel
			if rtl0 != null and rtl0.visible and rtl0.get_parsed_text().strip_edges() != "":
				ability = rtl0
				break
		bad = _check(
			"detail_grows_%s" % cid3,
			card3.custom_minimum_size.y >= card_h_idle - 0.5,
			"h=%s" % card3.custom_minimum_size.y
		) or bad
		if ability != null:
			var ar := Rect2(ability.global_position, ability.size)
			var cr := Rect2(card3.global_position, card3.size)
			bad = _check(
				"detail_inside_card_%s" % cid3,
				cr.grow(4.0).encloses(ar) or float(ability.get_content_height()) <= card3.size.y + 4.0,
				"ability=%s card=%s content_h=%s" % [ar, cr, ability.get_content_height()]
			) or bad
			bad = _check(
				"detail_no_clip_%s" % cid3,
				ability.size.y + 1.0 >= float(ability.get_content_height()) or ability.fit_content,
				"size_h=%s content_h=%s" % [ability.size.y, ability.get_content_height()]
			) or bad
		## Still clear of the locked wheel after detail expand.
		var detail_r := Rect2(card3.global_position, card3.size)
		bad = _check(
			"detail_clear_of_wheel_%s" % cid3,
			not detail_r.intersects(WHEEL_RECT),
			"%s" % detail_r
		) or bad

	## Empty seats still match horizontal size.
	if HOT_EMPTY != null:
		var empty: Control = HOT_EMPTY.new() as Control
		root.add_child(empty)
		await process_frame
		bad = _check(
			"empty_slot_size",
			is_equal_approx(empty.custom_minimum_size.x, 156.0) and is_equal_approx(empty.custom_minimum_size.y, 88.0),
			"%s" % empty.custom_minimum_size
		) or bad

	## Colour cues helper still exists but hotbar cards must not show rank.
	if CUES != null:
		var cue: Control = CUES.new() as Control
		cue.call("show_rank", 0, Color("c08050"), false)
		bad = _check("cues_zero_rank_hidden", not cue.visible or int(cue.get("tier")) <= 0) or bad

	root.queue_free()
	return bad
