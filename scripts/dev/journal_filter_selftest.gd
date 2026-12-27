extends SceneTree
## Journal filter + Apothecary Cabinet Index layout/style locks.
## Run: godot --headless --path . --script res://scripts/dev/journal_filter_selftest.gd
## Expect JOURNAL_FILTER_OK.

const F := preload("res://scripts/cabin/journal_filter.gd")
const JOURNAL := preload("res://scripts/cabin/journal_overlay.gd")
const COPY := preload("res://scripts/player_copy.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")

const VIEW := Vector2(1680, 1040)

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	_filter_contract()
	_theme_distinct()
	_rank_labels_never_tier()
	await process_frame
	await _cabinet_layout()
	print("JOURNAL_FILTER_FAIL" if failed else "JOURNAL_FILTER_OK")
	quit(1 if failed else 0)


func _filter_contract() -> void:
	var rows := [
		{"id": "wizard", "name": "Wizard", "tier": 2, "ability": "When you Spin me, Attack 2"},
		{"id": "goblin", "name": "Goblin", "tier": 1, "ability": "I Block Attack damage"},
		{"id": "dragon", "name": "Dragon", "tier": 3, "ability": "My Attack ignores Block"},
		{"id": "imp", "name": "Imp", "call_name": "Grumpy Imp", "tier": 1, "ability": "Flee when Defeated"},
		{"id": "odd", "name": "Odd Thing", "tier": null, "ability": "Keep this"},
	]
	_check("no search, book order keeps everything as it was", _ids(F.apply(rows, "", "book")) == ["wizard", "goblin", "dragon", "imp", "odd"])
	_check("search ignores case", _ids(F.apply(rows, "DRAG", "book")) == ["dragon"])
	_check("search reads the shown name", _ids(F.apply(rows, "grumpy", "book")) == ["imp"])
	_check("every word must match", _ids(F.apply(rows, "odd thing", "book")) == ["odd"] and F.apply(rows, "odd wizard", "book").is_empty())
	_check("spaces alone are no search", F.apply(rows, "   ", "book").size() == 5)
	_check("name sort is A to Z by the shown name", _ids(F.apply(rows, "", "name")) == ["dragon", "goblin", "imp", "odd", "wizard"])
	_check("rank sort is low to high, then by name", _ids(F.apply(rows, "", "rank")) == ["odd", "goblin", "imp", "wizard", "dragon"])
	_check("newest seen comes first, never seen last", _ids(F.apply(rows, "", "seen", ["goblin", "dragon", "wizard"])) == ["wizard", "dragon", "goblin", "imp", "odd"])
	_check("search and sort together", _ids(F.apply(rows, "i", "name")) == ["goblin", "imp", "odd", "wizard"])
	_check("the sort button goes round", F.next_sort("book") == "name" and F.next_sort("name") == "rank" and F.next_sort("rank") == "seen" and F.next_sort("seen") == "book")
	_check("an odd sort falls back to the first", F.next_sort("nonsense") == "book")
	_check("a string rank still counts", F.tier({"tier": "2"}) == 2 and F.tier({}) == 0)
	_check("rows that are not cards are dropped", F.apply(["x", null, rows[0]], "", "book").size() == 1)
	_check("rank filter keeps only Elites/Uncommons", _ids(F.apply(rows, "", "rank", [], 2, "")) == ["wizard"])
	_check("keyword filter keeps Spin rows", _ids(F.apply(rows, "", "book", [], 0, "spin")).has("wizard"))
	_check("keyword filter keeps Block rows", _ids(F.apply(rows, "", "book", [], 0, "block")).has("goblin") and _ids(F.apply(rows, "", "book", [], 0, "block")).has("dragon"))


func _theme_distinct() -> void:
	var items: Dictionary = F.theme_for("items")
	var mons: Dictionary = F.theme_for("bestiary")
	_check("item theme id is apothecary", str(items.get("id", "")) == "apothecary")
	_check("monster theme id is bestiary", str(mons.get("id", "")) == "bestiary")
	_check("Items vs Monsters themes are distinct", F.themes_distinct(items, mons))
	_check("item frame differs from monster frame", items.get("frame") != mons.get("frame"))
	_check("item bg differs from monster bg", items.get("bg") != mons.get("bg"))
	var cell_i: StyleBoxFlat = F.style_box("items", 3, false)
	var cell_m: StyleBoxFlat = F.style_box("bestiary", 3, false)
	_check("item rare rim is gold metal", cell_i.border_color == F.rank_metal(3))
	_check("monster boss rim is gold metal", cell_m.border_color == F.rank_metal(3))
	_check("item cell bg is warm well", cell_i.bg_color == items.get("well"))
	_check("monster cell bg is cool well", cell_m.bg_color == mons.get("well"))


func _rank_labels_never_tier() -> void:
	for t in [1, 2, 3]:
		var item_w: String = F.rank_label("items", t)
		var mon_w: String = F.rank_label("bestiary", t)
		_check("item rank %d has no Tier" % t, item_w.to_lower().find("tier") < 0 and item_w != "")
		_check("monster rank %d has no Tier" % t, mon_w.to_lower().find("tier") < 0 and mon_w != "")
		_check("item/monster ranks differ at %d" % t, item_w != mon_w)
		_check("no Weak/Tough/Deadly at %d" % t,
			mon_w.to_lower().find("weak") < 0 and mon_w.to_lower().find("tough") < 0 and mon_w.to_lower().find("deadly") < 0)
	_check("item ranks are Common/Uncommon/Rare",
		F.rank_label("items", 1) == COPY.item_rank_name(1)
		and F.rank_label("items", 2) == COPY.item_rank_name(2)
		and F.rank_label("items", 3) == COPY.item_rank_name(3))
	_check("monster ranks are Minion/Elite/Boss",
		F.rank_label("bestiary", 1) == COPY.monster_rank_name(1)
		and F.rank_label("bestiary", 2) == COPY.monster_rank_name(2)
		and F.rank_label("bestiary", 3) == COPY.monster_rank_name(3))
	_check("monster band is Minions not Commons", F.band_label("bestiary", 1).to_lower().find("common") < 0)
	_check("item band still Commons", F.band_label("items", 1).to_lower().find("common") >= 0)
	var src := FileAccess.get_file_as_string("res://scripts/cabin/journal_overlay.gd")
	## Player-facing string literals only — comments may say "never Tier".
	var tier_lit := false
	for line in src.split("\n"):
		var t: String = str(line).strip_edges()
		if t.begins_with("#") or t.begins_with("##"):
			continue
		if t.find('"Tier"') >= 0 or t.find("'Tier'") >= 0:
			tier_lit = true
			break
	_check("overlay never prints Tier to players", not tier_lit)
	_check("overlay uses CabinetIndex", src.find("CabinetIndex") >= 0)
	_check("overlay uses keyword capsules", src.find("chip_bbcode") >= 0 or src.find("KeywordFilters") >= 0)
	_check("titles use GameFonts.card_title / dress_card_title", src.find("dress_card_title") >= 0)
	_check("body uses Nunito via dress_rtl/dress_body", src.find("dress_rtl") >= 0 and src.find("dress_body") >= 0)
	_check("card title font path is Crimson Pro", GAME_FONTS.card_title_path().find("CrimsonPro-Bold") >= 0)
	_check("body font path is Nunito", GAME_FONTS.body_path().find("Nunito") >= 0)


func _cabinet_layout() -> void:
	var cabin := _FakeCabin.new()
	var overlay = JOURNAL.new()
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.custom_minimum_size = VIEW
	overlay.size = VIEW
	var cat := {
		"monsters": [
			{"id": "goblin", "name": "Goblin", "tier": 1, "ability": "I cannot take Attack damage", "status": "live"},
			{"id": "wizard", "name": "Wizard", "tier": 2, "ability": "When you Spin me, Attack 2", "status": "live"},
			{"id": "dragon", "name": "Dragon", "tier": 3, "ability": "My Attack ignores Block", "status": "live"},
		],
		"items": [
			{"id": "boot", "name": "The Boot", "tier": 1, "ability": "Defeat an enemy with less HP than you", "status": "live", "pool": 1},
			{"id": "net", "name": "Net", "tier": 2, "ability": "Flee. Keep.", "status": "live", "pool": 1},
			{"id": "sledge", "name": "Sledgehammer", "tier": 3, "ability": "Attack 8", "status": "live", "pool": 1},
		],
	}
	## Mark everything seen/met so the journal has rows.
	for m in cat.monsters:
		cabin.met_monsters[str(m.id)] = true
	for it in cat.items:
		cabin.seen[str(it.id)] = true
	overlay.setup(cabin, {}, {}, cat, null)
	## Open without cover texture path.
	overlay.tab = "bestiary"
	overlay.mode = "index"
	overlay.visible = true
	if overlay._cover != null:
		overlay._cover.visible = false
	overlay._refresh()
	await process_frame
	await process_frame
	## Force a resize pass so containers settle at 1680×1040.
	overlay.size = VIEW
	overlay.queue_redraw()
	await process_frame
	await process_frame
	_check("cabinet visible on bestiary", overlay._cabinet != null and overlay._cabinet.visible)
	_check("cabinet style is bestiary", overlay.cabinet_style_id() == "bestiary")
	var cab: Rect2 = overlay.cabinet_rect()
	_check("cabinet fits in 1680×1040",
		cab.position.x >= 0 and cab.position.y >= 0
		and cab.end.x <= VIEW.x + 0.5 and cab.end.y <= VIEW.y + 0.5,
		"cab=%s" % cab)
	_check("cabinet has positive size", cab.size.x > 400 and cab.size.y > 400)
	## Index + specimen must not overflow the cabinet.
	var idx_r: Rect2 = overlay.index_scroll_rect()
	var spec_r: Rect2 = overlay.specimen_rect()
	_check("index scroll inside view",
		idx_r.position.x >= 0 and idx_r.end.x <= VIEW.x + 1.0 and idx_r.end.y <= VIEW.y + 1.0,
		"idx=%s" % idx_r)
	_check("specimen inside view",
		spec_r.position.x >= 0 and spec_r.end.x <= VIEW.x + 1.0 and spec_r.end.y <= VIEW.y + 1.0,
		"spec=%s" % spec_r)
	_check("specimen title uses Crimson Pro",
		overlay._spec_title != null
		and overlay._spec_title.get_theme_font("font") == GAME_FONTS.card_title())
	_check("specimen body uses Nunito",
		overlay._spec_body != null
		and overlay._spec_body.get_theme_font("normal_font") == GAME_FONTS.body())
	_check("bestiary band uses Minions",
		F.band_label("bestiary", 1).to_lower().begins_with("minion"))
	## Keyword pills present on specimen for Attack/Block/Spin cards.
	_check("specimen keywords painted",
		overlay._spec_kw != null and str(overlay._spec_kw.text).find("[color=") >= 0 and str(overlay._spec_kw.text).find("[img=") >= 0)
	## Wave 3 (Nathan, 2026-12-26): no tinted highlight box behind a keyword.
	_check("specimen keywords have no highlight box",
		overlay._spec_kw != null and str(overlay._spec_kw.text).find("[bgcolor") < 0)
	_check("filter bar has rank chips",
		overlay._filter_rank_row != null and overlay._filter_rank_row.get_child_count() >= 4)
	_check("filter bar has keyword capsules",
		overlay._filter_kw_row != null and overlay._filter_kw_row.get_child_count() >= 1)
	## Clicking a rank chip rebuilds the bar while that Button is still emitting.
	## remove_child + queue_free (not free) so Godot does not error on a locked object.
	var elite: Button = overlay._filter_rank_row.get_node_or_null("RankChip_2") as Button
	if elite != null:
		elite.emit_signal("pressed")
	await process_frame
	_check("rank chip click sets Elite filter", overlay.rank_filter == 2)
	_check("rank chip rebuild does not double chips",
		overlay._filter_rank_row.get_child_count() == 4,
		"count=%d" % overlay._filter_rank_row.get_child_count())
	## Switch to Items — theme must swap.
	overlay.tab = "items"
	overlay.focus_id = ""
	overlay._refresh()
	await process_frame
	await process_frame
	overlay.size = VIEW
	await process_frame
	_check("cabinet style swaps to apothecary on items", overlay.cabinet_style_id() == "apothecary")
	_check("items vs monsters styles stay distinct after swap",
		F.themes_distinct(F.theme_for("items"), F.theme_for("bestiary")))
	## Clip/overflow: every IndexCell must stay inside the index scroll.
	var overflow := 0
	if overlay._index_host != null:
		for band_or_grid in overlay._index_host.get_children():
			for cell in band_or_grid.get_children():
				if not (cell is Control):
					continue
				if not str(cell.name).begins_with("IndexCell_"):
					continue
				var gr: Rect2 = Rect2((cell as Control).global_position, (cell as Control).size)
				if gr.end.x > VIEW.x + 1.0 or gr.end.y > VIEW.y + 1.0 or gr.position.x < -1.0:
					overflow += 1
	_check("zero index cell overflow/clip past 1680×1040", overflow == 0, "overflow=%d" % overflow)
	## Tabs stay inside the viewport.
	var tab_clip := 0
	for b in overlay._tab_buttons:
		if b is Control:
			var tr: Rect2 = Rect2((b as Control).position, (b as Control).size)
			if tr.end.x > VIEW.x - 8.0:
				tab_clip += 1
	_check("tabs stay inside right margin", tab_clip == 0, "clipped=%d" % tab_clip)
	overlay.queue_free()
	await process_frame


func _ids(a: Array) -> Array:
	var out: Array = []
	for r in a:
		out.append(str(r.get("id", "")))
	return out


func _check(label: String, ok: bool, detail: String = "") -> void:
	if not ok:
		failed = true
	var line := "%s %s" % ["PASS" if ok else "FAIL", label]
	if detail != "" and not ok:
		line += " | " + detail
	print(line)


class _FakeCabin:
	var met_monsters: Dictionary = {}
	var seen: Dictionary = {}
	var reduce_motion: bool = true
	var sfx = null
	var invert_scroll: bool = false
	var run_history: Array = []
	var dare_stamps: Dictionary = {}
	var bests: Dictionary = {}

	func is_swiped(_id: String) -> bool:
		return false

	func cabinet_progress() -> Vector2i:
		return Vector2i(seen.size(), seen.size())

	func mark_bestiary_read(_id: String) -> void:
		pass

	func monster_record_line(_id: String) -> String:
		return ""

	func item_record_line(_id: String) -> String:
		return ""

	func area_order() -> Array:
		return []

	func show_hover_tag(_a, _b, _c = {}, _d = "") -> void:
		pass

	func show_hover_tag_left(_a, _b, _c = {}, _d = "") -> void:
		pass

	func hide_hover_tag() -> void:
		pass
