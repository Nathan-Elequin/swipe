extends SceneTree
## Two-row item bar layout lock (Nathan, 2026-12-26: "I don't like the single row item
## bar, so I want to revert to the two row item bar").
## Replaces horizontal_leather_hotbar_selftest. Asserts a seated 10-slot hand is
## two rows of five 172×148 cards at 1680×1040 with:
## - zero card↔card overlap, every card on screen
## - rank pips back on the cards
## - Block cards still ice-blue
## - the Shift equation shown inside the card without growing it
## Run: godot --headless --path . --script res://scripts/dev/two_row_hotbar_selftest.gd
## Expect: TWO_ROW_HOTBAR_OK

const ITEM_CARD := preload("res://scripts/item_card.gd")
const HOT_EMPTY := preload("res://scripts/hot_empty_slot.gd")
const VIEW := Vector2(1680.0, 1040.0)
const CARD := Vector2(172.0, 148.0)

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	failed = _source_locks() or failed
	failed = await _layout_pass() or failed
	if failed:
		push_error("two_row_hotbar self-test failed")
		print("TWO_ROW_HOTBAR_FAIL")
		quit(1)
	else:
		print("SELFTEST_OK two_row_hotbar")
		print("TWO_ROW_HOTBAR_OK")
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
	bad = _check("card.CARD_W_172", card_src.find("const CARD_W := 172.0") >= 0) or bad
	bad = _check("card.CARD_H_148", card_src.find("const CARD_H := 148.0") >= 0) or bad
	bad = _check("card.no_single_row_detail", card_src.find("_sync_hotbar_detail") < 0 and card_src.find("CARD_H_DETAIL") < 0) or bad
	bad = _check("card.pips_not_hidden_on_hotbar", card_src.find("HOTBAR_HIDE_RANK_PIPS") < 0) or bad
	bad = _check("main.seated_columns_5", main_src.find("hotbar_box.columns = 5 if seated_hand else 12") >= 0) or bad
	bad = _check("main.no_single_row_columns", main_src.find("hotbar_box.columns = 10") < 0) or bad
	bad = _check("main.hotbar_w_172", main_src.find("const HOTBAR_CARD_W := 172.0") >= 0) or bad
	bad = _check("main.hotbar_h_148", main_src.find("const HOTBAR_CARD_H := 148.0") >= 0) or bad
	bad = _check("main.no_leather_belt", main_src.find("_leather_hotbar_style") < 0) or bad
	bad = _check("empty.matches_card", empty_src.find("const CARD_W := 172.0") >= 0 and empty_src.find("const CARD_H := 148.0") >= 0) or bad
	bad = _check("no_tier_word_in_card_ui", card_src.find("\"Tier\"") < 0 and card_src.find("'Tier'") < 0) or bad
	return bad


func _layout_pass() -> bool:
	var bad := false
	var root := Control.new()
	root.name = "HotbarSelftestRoot"
	root.position = Vector2.ZERO
	root.custom_minimum_size = VIEW
	root.size = VIEW
	get_root().add_child(root)

	## The same plate main.gd builds: dark fill, thin brass rim, 4px margins.
	var plate := PanelContainer.new()
	plate.name = "HotbarPlate"
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color("14100ce8")
	hsb.border_color = Color("c4a574")
	hsb.set_border_width_all(2)
	hsb.set_corner_radius_all(8)
	hsb.content_margin_left = 4
	hsb.content_margin_right = 4
	hsb.content_margin_top = 4
	hsb.content_margin_bottom = 4
	plate.add_theme_stylebox_override("panel", hsb)
	root.add_child(plate)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	plate.add_child(grid)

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
		## Seat 0 is a Block card: ice-blue plate.
		var fill: Color = Color("1c3d52") if i == 0 else Color("2a2218")
		var metal: Color = Color("c08050") if i < 4 else (Color("c5cdd8") if i < 7 else Color("e8c36a"))
		card.call("setup", 1000 + i, cid, str((i % 5) + 1), null, fill, metal, cid.capitalize(), Color.WHITE, "BLK" if i == 0 else "ATK", null)
		card.call("set_palette", fill, metal, (i % 3) + 1)
		card.call("set_formula", "Block %d" % ((i % 3) + 1))
		card.call("set_glyphs", [[{"k": "shield", "t": str((i % 3) + 1)}]])
		grid.add_child(card)
		cards.append(card)

	for _n in 4:
		await process_frame
	var plate_size: Vector2 = plate.get_combined_minimum_size()
	plate.size = plate_size
	plate.position = Vector2((VIEW.x - plate_size.x) * 0.5, VIEW.y - plate_size.y - 8.0)
	for _n2 in 4:
		await process_frame

	bad = _check("ten_seats", grid.get_child_count() == 10, "n=%s" % grid.get_child_count()) or bad
	bad = _check("five_columns", grid.columns == 5, "columns=%s" % grid.columns) or bad
	var plate_rect := Rect2(plate.global_position, plate.size)
	bad = _check("plate_fits_viewport", Rect2(Vector2.ZERO, VIEW).encloses(plate_rect), "%s" % plate_rect) or bad

	## Two rows of five: exactly two distinct y values, five cards on each.
	var ys := {}
	var rects: Array = []
	for c in cards:
		var card_c: Control = c as Control
		var cid2: String = str(card_c.get("card_id"))
		var r := Rect2(card_c.global_position, card_c.size)
		rects.append(r)
		var key: int = int(round(r.position.y))
		ys[key] = int(ys.get(key, 0)) + 1
		bad = _check(
			"card_size_%s" % cid2,
			is_equal_approx(card_c.custom_minimum_size.x, CARD.x) and is_equal_approx(card_c.custom_minimum_size.y, CARD.y)
			## The plate's own content can ask for a couple of px more than the 172 floor.
			and r.size.x >= CARD.x - 0.5 and r.size.x <= CARD.x + 4.0 and absf(r.size.y - CARD.y) <= 1.0,
			"min=%s size=%s" % [card_c.custom_minimum_size, r.size]
		) or bad
		## Rank pips are back on the two-row bar.
		var pips: Variant = card_c.get("_rank_pips")
		bad = _check(
			"rank_pips_shown_%s" % cid2,
			pips != null and pips is CanvasItem and (pips as CanvasItem).visible and int(pips.get("tier")) >= 1,
			"pips=%s" % str(pips)
		) or bad
		var face: Node = card_c.find_child("Face", true, false)
		bad = _check("face_host_%s" % cid2, face != null) or bad
	bad = _check("two_rows", ys.size() == 2, "row y values=%s" % str(ys)) or bad
	for y in ys:
		bad = _check("five_in_row_y%d" % y, int(ys[y]) == 5, "n=%s" % ys[y]) or bad

	for i in rects.size():
		for j in range(i + 1, rects.size()):
			var a: Rect2 = rects[i]
			var b: Rect2 = rects[j]
			bad = _check("no_overlap_%d_%d" % [i, j], not a.grow(-0.5).intersects(b.grow(-0.5)), "a=%s b=%s" % [a, b]) or bad
		bad = _check("card_in_viewport_%d" % i, Rect2(Vector2.ZERO, VIEW).encloses(rects[i]), "%s" % rects[i]) or bad

	## Block card keeps its ice-blue plate.
	var blk_fill: Color = (cards[0] as Control).get("_fill") as Color
	bad = _check("block_card_ice_blue", blk_fill.b > blk_fill.r and blk_fill.b > 0.25, "fill=%s" % blk_fill) or bad

	## Shift shows the equation inside the card; the card and the bar do not grow.
	for c2 in cards:
		(c2 as Control).call("show_formula", true)
	for _n3 in 4:
		await process_frame
	bad = _check(
		"shift_does_not_grow_bar",
		plate.get_combined_minimum_size().is_equal_approx(plate_size),
		"before=%s after=%s" % [plate_size, plate.get_combined_minimum_size()]
	) or bad
	for c3 in cards:
		var card3: Control = c3 as Control
		bad = _check(
			"shift_card_same_size_%s" % str(card3.get("card_id")),
			is_equal_approx(card3.custom_minimum_size.y, CARD.y),
			"min=%s" % card3.custom_minimum_size
		) or bad

	## Empty seats match the card size.
	var empty: Control = HOT_EMPTY.new() as Control
	root.add_child(empty)
	await process_frame
	bad = _check(
		"empty_slot_size",
		is_equal_approx(empty.custom_minimum_size.x, CARD.x) and is_equal_approx(empty.custom_minimum_size.y, CARD.y),
		"%s" % empty.custom_minimum_size
	) or bad

	root.queue_free()
	return bad
