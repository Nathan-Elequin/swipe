extends SceneTree
## Hotbar / hover / keyword icon regressions (callout height, Attack/Block art, no tofu).
## Run: godot --headless --path . --script res://scripts/dev/hotbar_hover_icons_selftest.gd
## Never preload this from runtime game code (scripts/dev is web-export excluded).

const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const ARROWS := preload("res://scripts/ui/arrow_glyphs.gd")
const HOVER := preload("res://scripts/hover_panel.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	failed = _check_keyword_icon_colors() or failed
	failed = _check_font_arrow_stack() or failed
	failed = _check_catalog_glyphs() or failed
	await _check_hover_callout_height()
	if failed:
		push_error("hotbar_hover_icons self-test failed")
		print("HOTBAR_HOVER_ICONS_FAIL")
		quit(1)
	else:
		print("SELFTEST_OK hotbar_hover_icons")
		print("HOTBAR_HOVER_ICONS_OK")
		quit(0)


func _check(name: String, ok: bool, detail: String = "") -> bool:
	print("CASE %s ok=%s%s" % [name, ok, ((" — " + detail) if detail != "" else "")])
	if not ok:
		push_error("CASE failed: %s %s" % [name, detail])
	return not ok


func _check_keyword_icon_colors() -> bool:
	var failed_local := false
	failed_local = _check("kw_attack_exists", ResourceLoader.exists("res://assets/ui/keyword/kw_attack.png")) or failed_local
	failed_local = _check("kw_block_exists", ResourceLoader.exists("res://assets/ui/keyword/kw_block.png")) or failed_local
	failed_local = _check("kw_attack_card_exists", ResourceLoader.exists("res://assets/ui/keyword/kw_attack_card.png")) or failed_local
	failed_local = _check("kw_block_card_exists", ResourceLoader.exists("res://assets/ui/keyword/kw_block_card.png")) or failed_local
	## Warm orange/gold starburst (not muddy dark grey fang).
	var atk_stats: Dictionary = _png_color_stats("res://assets/ui/keyword/kw_attack.png")
	failed_local = _check(
		"kw_attack_warm_orange",
		int(atk_stats.get("orange", 0)) >= 80 and float(atk_stats.get("avg_r", 0.0)) > 120.0,
		"orange=%s avg_r=%s avg=(%s,%s,%s)" % [
			atk_stats.get("orange", 0), atk_stats.get("avg_r", 0),
			atk_stats.get("avg_r", 0), atk_stats.get("avg_g", 0), atk_stats.get("avg_b", 0)
		]
	) or failed_local
	## Silver/steel shield with dark outline — not pale mismatched grey fang.
	var blk_stats: Dictionary = _png_color_stats("res://assets/ui/keyword/kw_block.png")
	failed_local = _check(
		"kw_block_silver_steel",
		int(blk_stats.get("silver", 0)) >= 40 and float(blk_stats.get("avg_b", 0.0)) >= float(blk_stats.get("avg_r", 0.0)),
		"silver=%s avg=(%s,%s,%s)" % [
			blk_stats.get("silver", 0),
			blk_stats.get("avg_r", 0), blk_stats.get("avg_g", 0), blk_stats.get("avg_b", 0)
		]
	) or failed_local
	## Core chips present and loadable.
	for stem in ["kw_hp", "kw_keep", "kw_spin", "kw_defeated"]:
		var path := "res://assets/ui/keyword/%s.png" % stem
		failed_local = _check("%s_exists" % stem, ResourceLoader.exists(path) and (load(path) as Texture2D) != null) or failed_local
	return failed_local


func _png_color_stats(path: String) -> Dictionary:
	var out := {"orange": 0, "silver": 0, "dark": 0, "avg_r": 0.0, "avg_g": 0.0, "avg_b": 0.0, "opaque": 0}
	if not FileAccess.file_exists(path):
		return out
	var img := Image.new()
	if img.load(path) != OK:
		return out
	var sum_r := 0.0
	var sum_g := 0.0
	var sum_b := 0.0
	var n := 0
	var orange := 0
	var silver := 0
	var dark := 0
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.7:
				continue
			var r: int = int(round(c.r * 255.0))
			var g: int = int(round(c.g * 255.0))
			var b: int = int(round(c.b * 255.0))
			sum_r += float(r)
			sum_g += float(g)
			sum_b += float(b)
			n += 1
			if r > 180 and g >= 60 and g <= 200 and b < 120:
				orange += 1
			if absi(r - g) < 30 and absi(g - b) < 30 and r >= 120 and r <= 230:
				silver += 1
			if r + g + b < 120:
				dark += 1
	out["opaque"] = n
	out["orange"] = orange
	out["silver"] = silver
	out["dark"] = dark
	if n > 0:
		out["avg_r"] = sum_r / float(n)
		out["avg_g"] = sum_g / float(n)
		out["avg_b"] = sum_b / float(n)
	return out


func _check_font_arrow_stack() -> bool:
	var failed_local := false
	ARROWS.ensure()
	var body: Font = GameFonts.body()
	var title: Font = GameFonts.card_title()
	failed_local = _check("body_font", body != null) or failed_local
	failed_local = _check("card_title_font", title != null) or failed_local
	for code in [0x2190, 0x2192, 0x2194]:
		var ok_body: bool = ARROWS.stack_has(body, code)
		var ok_title: bool = ARROWS.stack_has(title, code)
		failed_local = _check(
			"body_has_%s" % String.chr(code),
			ok_body,
			"stack_has=%s covers=%s" % [ok_body, ARROWS.covers(code)]
		) or failed_local
		failed_local = _check("title_has_%s" % String.chr(code), ok_title) or failed_local
	## Shuriken strings must resolve with no missing gameplay arrows.
	var shuri := "Move →, then Attack 3"
	var miss: PackedStringArray = ARROWS.missing_from(body, shuri, true)
	failed_local = _check("shuriken_no_missing_arrows", miss.is_empty(), "missing=%s" % ",".join(miss)) or failed_local
	return failed_local


func _check_catalog_glyphs() -> bool:
	var failed_local := false
	var path := "res://data/catalog.json"
	if not FileAccess.file_exists(path):
		return _check("catalog_exists", false)
	var raw: String = FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(raw)
	if typeof(data) != TYPE_DICTIONARY:
		return _check("catalog_json", false)
	var body: Font = GameFonts.body()
	var title: Font = GameFonts.card_title()
	var tofu := PackedStringArray()
	for kind in ["items", "monsters"]:
		var rows: Array = (data as Dictionary).get(kind, [])
		for card in rows:
			if typeof(card) != TYPE_DICTIONARY:
				continue
			var id: String = str((card as Dictionary).get("id", "?"))
			for field in ["name", "ability", "explainer", "log_hint", "call_name", "reminder"]:
				var text: String = str((card as Dictionary).get(field, ""))
				if text.strip_edges() == "":
					continue
				## Gameplay arrows must be covered by the Nunito + ArrowGlyphs stack.
				var miss: PackedStringArray = ARROWS.missing_from(body, text, true)
				for m in miss:
					tofu.append("%s.%s:%s" % [id, field, m])
				## Any other BMP char the primary body face cannot draw and fallbacks miss.
				for i in text.length():
					var ch: int = text.unicode_at(i)
					if ch < 128:
						continue
					if ch in ARROWS.GAMEPLAY:
						continue
					if body.has_char(ch) or title.has_char(ch):
						continue
					## Walk body fallbacks (ThemeDB / ArrowGlyphs).
					var ok := false
					for f in body.fallbacks:
						if f is Font and (f as Font).has_char(ch):
							ok = true
							break
					if not ok:
						tofu.append("%s.%s:U+%04X" % [id, field, ch])
	failed_local = _check("catalog_zero_tofu", tofu.is_empty(), ",".join(tofu).substr(0, 240)) or failed_local
	return failed_local


func _check_hover_callout_height() -> void:
	var plate: PanelContainer = HOVER.new()
	plate.set("accept_clicks", false)
	plate.set("keyword_tips_delay", 0.0)
	## Measure the plaque alone — keyword capsules are top_level beside it.
	plate.set("keyword_tips_enabled", false)
	root.add_child(plate)
	await process_frame
	var samples: Array = [
		{
			"title": "Medallion",
			"value": "Block 4",
			"body": "1 Block, plus 1 for each HP you are missing",
			"look": {"tier": 1, "rank": "Common", "metal": Color("c0a060")},
		},
		{
			"title": "Helmet",
			"value": "Block 3",
			"body": "Gain 3 Block. Keep.",
			"look": {"tier": 1, "rank": "Common", "metal": Color("c0a060")},
		},
		{
			"title": "Throwing Knife",
			"value": "Attack 3",
			"body": "Attack 3, or Attack 1 and Keep this item",
			"look": {"tier": 1, "rank": "Common", "metal": Color("c0a060")},
		},
		{
			"title": "Shuriken",
			"value": "Move →, then Attack 3",
			"body": "Move →, then Attack 3.",
			"look": {"tier": 2, "rank": "Uncommon", "metal": Color("a8b0c0")},
		},
	]
	for sample in samples:
		var title: String = str(sample["title"])
		plate.show_rule(
			title,
			str(sample["value"]),
			"",
			str(sample["body"]),
			"",
			null,
			"item",
			title.to_lower().replace(" ", "_"),
			sample["look"],
			{}
		)
		await process_frame
		await process_frame
		## Force layout so size reflects the VBox min height.
		plate.reset_size()
		await process_frame
		failed = _check(
			"%s_callout_h>=100" % title.to_lower(),
			plate.size.y >= 100.0,
			"size=%s min=%s" % [plate.size, plate.custom_minimum_size]
		) or failed
		var root_n: Node = plate.get_node_or_null("ItemOptionB")
		failed = _check("%s_has_item_option_b" % title.to_lower(), root_n is VBoxContainer) or failed
		var ribbon: Control = plate.find_child("RarityRibbon", true, false) as Control
		failed = _check("%s_has_ribbon" % title.to_lower(), ribbon != null) or failed
		if ribbon != null:
			var plate_rect := Rect2(Vector2.ZERO, plate.size)
			var rib_rect := Rect2(ribbon.position, ribbon.size)
			## Ribbon is nested under title row — convert to plate-local.
			var rib_global: Vector2 = ribbon.global_position
			var plate_global: Vector2 = plate.global_position
			var rib_local := Rect2(rib_global - plate_global, ribbon.size)
			failed = _check(
				"%s_ribbon_inside" % title.to_lower(),
				plate_rect.grow(1.0).encloses(rib_local),
				"plate=%s ribbon=%s" % [plate_rect, rib_local]
			) or failed
			var name_lab: Control = plate.find_child("ItemName", true, false) as Control
			if name_lab != null:
				var name_local := Rect2(name_lab.global_position - plate_global, name_lab.size)
				## Ribbon must not sit on top of the title letters (side-by-side row).
				failed = _check(
					"%s_ribbon_not_over_title" % title.to_lower(),
					not name_local.intersects(rib_local) or name_local.position.x + name_local.size.x <= rib_local.position.x + 2.0,
					"name=%s ribbon=%s" % [name_local, rib_local]
				) or failed
		## Every direct descendant Control of the content root sits inside the plate.
		if root_n is Control:
			_assert_subtree_inside(plate, root_n as Control, title.to_lower())
	plate.queue_free()
	await process_frame


func _assert_subtree_inside(plate: Control, node: Control, tag: String) -> void:
	var plate_rect := Rect2(Vector2.ZERO, plate.size).grow(2.0)
	var local := Rect2(node.global_position - plate.global_position, node.size)
	## Ignore zero-size layout placeholders.
	if node.size.x > 1.0 and node.size.y > 1.0:
		failed = _check(
			"%s_child_inside_%s" % [tag, node.name],
			plate_rect.encloses(local) or plate_rect.intersects(local),
			"child=%s plate=%s" % [local, plate_rect]
		) or failed
	for c in node.get_children():
		if c is Control:
			_assert_subtree_inside(plate, c as Control, tag)
