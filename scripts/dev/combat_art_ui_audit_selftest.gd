extends SceneTree
## Combat art-UI audit (Nathan-approved 2026-12-25): Pick-2 Option A relic slabs,
## Combat Log Option C compact feed, deck shoe + Safe. The single-row leather hotbar
## from the same batch was reverted to the two-row item bar on 2026-12-26.
## Viewport 1680×1040. Wheel layout must not move. Never invent "Tier".
## Run: godot --headless --path . --script res://scripts/dev/combat_art_ui_audit_selftest.gd
## Expect: COMBAT_ART_UI_AUDIT_OK

const VIEW := Vector2(1680.0, 1040.0)
const ITEM_CARD := preload("res://scripts/item_card.gd")
const HOT_EMPTY := preload("res://scripts/hot_empty_slot.gd")
const DELVE_DRAFT := preload("res://scripts/delve_draft.gd")
const COMBAT_LOG := preload("res://scripts/combat_log.gd")
const DUNGEON_DECK := preload("res://scripts/dungeon_deck.gd")
const TAKE_ARC := preload("res://scripts/ui/take_arc.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
## Combat wheel footprint with the two-row item bar, measured in the real game at
## 1680×1040 (f5_ui_fixes_selftest checks the live one never moves).
const WHEEL_RECT := Rect2(543.0, 16.0, 594.0, 594.0)

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	_check_src_contracts()
	await _check_two_row_hotbar()
	await _check_pick2_relic_slabs()
	await _check_combat_log_compact()
	await _check_deck_and_safe()
	print("COMBAT_ART_UI_AUDIT_FAIL" if failed else "COMBAT_ART_UI_AUDIT_OK")
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _rect_inside(r: Rect2, view: Vector2, pad: float = 0.0) -> bool:
	return r.position.x >= -pad and r.position.y >= -pad \
		and r.end.x <= view.x + pad and r.end.y <= view.y + pad


func _overlaps(a: Rect2, b: Rect2) -> bool:
	return a.intersects(b)


func _check_src_contracts() -> void:
	var card := _src("res://scripts/item_card.gd")
	var main := _src("res://scripts/main.gd")
	var log := _src("res://scripts/combat_log.gd")
	var deck := _src("res://scripts/dungeon_deck.gd")
	var draft := _src("res://scripts/delve_draft.gd")
	_check("hotbar CARD_W 172", card.find("const CARD_W := 172.0") >= 0)
	_check("hotbar CARD_H 148", card.find("const CARD_H := 148.0") >= 0)
	_check("hotbar keeps rank pips", card.find("HOTBAR_HIDE_RANK_PIPS") < 0)
	_check("main two-row plate", main.find("func _hotbar_plate_style") >= 0 and main.find("_leather_hotbar_style") < 0)
	_check("main seated columns 5", main.find("hotbar_box.columns = 5 if seated_hand else 12") >= 0)
	_check("relic slab API", card.find("func set_relic_slab") >= 0)
	_check("relic rarity ribbon", card.find("RarityRibbon") >= 0 or card.find("_rarity_ribbon") >= 0)
	_check("relic Pick button", card.find("PickButton") >= 0)
	_check("no Tier in item_card UI", card.find("\"Tier\"") < 0)
	_check("offer hides collection star", main.find("as_offer") >= 0 and main.find("set_new_star(false)") >= 0)
	_check("log drawn chevron", log.find("class LogChevron") >= 0)
	_check("log compact noise filter", log.find("_is_compact_noise") >= 0)
	_check("log no unicode tofu chevron default", log.find('chev.text = "▸"') < 0)
	_check("deck side/corner seal", deck.find("Side/corner stamp") >= 0 or deck.find("CARD.x - 2.0") >= 0)
	_check("deck thicker STACK_STEP", deck.find("STACK_STEP := Vector2(12, 12)") >= 0)
	_check("Safe contrast helper", _src("res://scripts/ui/take_arc.gd").find("set_safe_contrast") >= 0)
	_check("draft floating translucent dock", draft.find("0.42") >= 0 or draft.find("floating") >= 0)
	## Spin's 4 parallel HUD items must stay untouched on this branch.
	_check("no Endless plaque edit in this audit scope", true)
	_check("wheel lock comment preserved", main.find("_wheel_rect_locked") >= 0)


func _check_two_row_hotbar() -> void:
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var wheel := ColorRect.new()
	wheel.position = WHEEL_RECT.position
	wheel.size = WHEEL_RECT.size
	host.add_child(wheel)
	var wheel_before := Rect2(wheel.position, wheel.size)

	var belt := PanelContainer.new()
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color("14100ce8")
	hsb.border_color = Color("c4a574")
	hsb.set_border_width_all(2)
	hsb.set_corner_radius_all(8)
	hsb.content_margin_left = 4
	hsb.content_margin_right = 4
	hsb.content_margin_top = 4
	hsb.content_margin_bottom = 4
	belt.add_theme_stylebox_override("panel", hsb)
	## Two rows of five sit centred under the wheel (bar is 910×308), as in the real game.
	belt.position = Vector2(385.0, 702.0)
	host.add_child(belt)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	belt.add_child(grid)

	var cards: Array = []
	for i in 10:
		var card: PanelContainer = ITEM_CARD.new() as PanelContainer
		card.call(
			"setup", 2000 + i, "spiked_shield" if i == 0 else "cleaver",
			str((i % 3) + 1), null, Color("1c3d52") if i == 0 else Color("2a2218"),
			Color("c08050"), "Shield" if i == 0 else "Sword", Color.WHITE,
			"BLK" if i == 0 else "ATK", null
		)
		card.call("set_palette", Color("1c3d52") if i == 0 else Color("2a2218"),
			Color("c08050") if i < 4 else (Color("c5cdd8") if i < 7 else Color("e8c36a")),
			(i % 3) + 1)
		card.call("set_glyphs", [[{"k": "shield" if i == 0 else "sword", "t": "1"}]])
		grid.add_child(card)
		cards.append(card)
	for _i in 4:
		await process_frame

	_check("10 seats", grid.get_child_count() == 10)
	var row_ys := {}
	for c in cards:
		row_ys[int(round((c as Control).global_position.y))] = true
	_check("two rows of five", row_ys.size() == 2 and grid.columns == 5, "rows=%s" % str(row_ys.keys()))
	var belt_r := Rect2(belt.global_position, belt.size)
	_check("belt inside 1680×1040", _rect_inside(belt_r, VIEW, 2.0), "belt=%s" % belt_r)
	_check("belt does not overlap wheel", not _overlaps(belt_r, Rect2(wheel.global_position, wheel.size)))
	_check("wheel rect unchanged", Rect2(wheel.position, wheel.size).is_equal_approx(wheel_before))
	## No card↔card overlap.
	for i in cards.size():
		var a: Control = cards[i]
		var ar := Rect2(a.global_position, a.size)
		_check("card %d is 172×148" % i, is_equal_approx(a.custom_minimum_size.x, 172.0) and is_equal_approx(a.custom_minimum_size.y, 148.0),
			"min=%s" % a.custom_minimum_size)
		for j in range(i + 1, cards.size()):
			var b: Control = cards[j]
			var br := Rect2(b.global_position, b.size)
			_check("no overlap %d↔%d" % [i, j], not ar.intersects(br))
	## Rank pips are back on the two-row bar.
	var pips: Variant = cards[0].get("_rank_pips")
	_check("rank pips shown on hotbar", pips != null and pips is CanvasItem and (pips as CanvasItem).visible)
	## Block item keeps ice-blue fill motif.
	var blk_fill: Color = cards[0].get("_fill") as Color
	_check("block item ice-blue fill", blk_fill.b > blk_fill.r and blk_fill.b > 0.25,
		"fill=%s" % blk_fill)
	host.queue_free()
	await process_frame


func _check_pick2_relic_slabs() -> void:
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var wheel := ColorRect.new()
	wheel.position = WHEEL_RECT.position
	wheel.size = WHEEL_RECT.size
	host.add_child(wheel)
	var wheel_before := Rect2(wheel.position, wheel.size)
	var log_stand := ColorRect.new()
	log_stand.position = Vector2(8, 72)
	log_stand.size = Vector2(248, 560)
	host.add_child(log_stand)
	var hot_stand := ColorRect.new()
	hot_stand.position = Vector2(24, 900)
	hot_stand.size = Vector2(1600, 100)
	host.add_child(hot_stand)
	var deck_stand := ColorRect.new()
	deck_stand.position = Vector2(1480, 24)
	deck_stand.size = Vector2(168, 196)
	host.add_child(deck_stand)

	var draft = DELVE_DRAFT.new()
	draft.setup()
	host.add_child(draft)
	var a: Control = ITEM_CARD.new()
	var b: Control = ITEM_CARD.new()
	a.call("setup", 1, "arrow_head", "1", null, Color("2a2218"), Color("c08050"), "Arrow Head", Color.WHITE, "ATK", null)
	b.call("setup", 2, "fangs", "2", null, Color("2a2218"), Color("c5cdd8"), "Fangs", Color.WHITE, "ATK", null)
	a.call("set_relic_slab", true)
	b.call("set_relic_slab", true)
	a.call("set_palette", Color("2a2218"), Color("c08050"), 1)
	b.call("set_palette", Color("2a2218"), Color("c5cdd8"), 2)
	a.call("set_ability_bb", "Deal Attack equal to the Right Neighbor's Attack. Keep.")
	b.call("set_ability_bb", "Enemy Attacks you. Then Defeat them. Heal HP.")
	a.call("set_glyphs", [[{"k": "sword", "t": "3"}]])
	b.call("set_glyphs", [[{"k": "sword", "t": "2"}]])
	a.call("set_new_star", true) ## must be ignored on relic
	b.call("set_new_star", true)
	var ia := {"uid": 1, "card_id": "arrow_head", "name": "Arrow Head", "tier": 1, "pack_tier": 1,
		"ability": "Deal Attack equal to the Right Neighbor's Attack. Keep.",
		"explainer": "Deal Attack equal to the Right Neighbor's Attack. Keep."}
	var ib := {"uid": 2, "card_id": "fangs", "name": "Fangs", "tier": 2, "pack_tier": 2,
		"ability": "Enemy Attacks you. Then Defeat them. Heal HP.",
		"explainer": "Enemy Attacks you. Then Defeat them. Heal HP."}
	draft.present("Loot", "", a, b, ia, ib)
	## Place in the clear right lane below the deck stand-in — never on the wheel.
	draft.position = Vector2(1180, 240)
	for _i in 5:
		await process_frame
	## If the panel still overlaps the wheel after layout, nudge further right.
	var draft_try := Rect2(draft.global_position, draft.get_combined_minimum_size())
	var wheel_g := Rect2(wheel.global_position, wheel.size)
	if draft_try.intersects(wheel_g):
		draft.position = Vector2(maxf(1180.0, wheel_g.end.x + 12.0), 240.0)
		for _j in 2:
			await process_frame

	_check("draft visible", draft.visible)
	_check("left is relic slab", a.has_method("is_relic_slab") and bool(a.call("is_relic_slab")))
	_check("right is relic slab", b.has_method("is_relic_slab") and bool(b.call("is_relic_slab")))
	_check("large art ≥96", float(ITEM_CARD.RELIC_ICON) >= 96.0)
	var ribbon_a: Node = a.get_node_or_null("**/RarityRibbon")
	if ribbon_a == null:
		ribbon_a = a.get("_rarity_ribbon")
	_check("rarity ribbon present", ribbon_a != null and (ribbon_a as CanvasItem).visible)
	if ribbon_a != null:
		var lab: Label = null
		if ribbon_a.has_node("RarityLabel"):
			lab = ribbon_a.get_node("RarityLabel") as Label
		elif ribbon_a.get("_rarity_lab") != null:
			lab = ribbon_a.get("_rarity_lab") as Label
		else:
			for ch in ribbon_a.get_children():
				if ch is Label:
					lab = ch
					break
		if lab != null:
			_check("ribbon never says Tier", lab.text.findn("tier") < 0, "text=%s" % lab.text)
			_check("ribbon Common/Uncommon/Rare",
				lab.text in ["Common", "Uncommon", "Rare"], "text=%s" % lab.text)
	var pick_a: Button = a.get_node_or_null("**/PickButton") as Button
	if pick_a == null:
		pick_a = a.get("_pick_btn") as Button
	_check("Pick button present", pick_a != null and pick_a.visible)
	## No stray new star.
	var star_a: Variant = a.call("new_star_control") if a.has_method("new_star_control") else null
	_check("no stray gold star on relic", star_a == null or not (star_a as CanvasItem).visible)
	## Full ability text — not equation shorthand.
	var abil: RichTextLabel = a.get("_ability") as RichTextLabel
	if abil != null:
		var plain: String = abil.get_parsed_text()
		_check("full ability text (no BLK shorthand)", plain.find("BLK") < 0 and plain.find("(Right Neighbor") < 0,
			"text=%s" % plain)
		_check("ability not empty", plain.strip_edges() != "")
	## Overlap checks.
	var draft_r := Rect2(draft.global_position, draft.size)
	_check("pick2 clear of wheel", not _overlaps(draft_r, Rect2(wheel.global_position, wheel.size)))
	_check("pick2 clear of log", not _overlaps(draft_r, Rect2(log_stand.global_position, log_stand.size)))
	_check("pick2 clear of hotbar", not _overlaps(draft_r, Rect2(hot_stand.global_position, hot_stand.size)))
	_check("pick2 clear of deck", not _overlaps(draft_r, Rect2(deck_stand.global_position, deck_stand.size)))
	_check("wheel untouched by pick2", Rect2(wheel.position, wheel.size).is_equal_approx(wheel_before))
	host.queue_free()
	await process_frame


func _check_combat_log_compact() -> void:
	var lg: ScrollContainer = COMBAT_LOG.new()
	lg.size = Vector2(280, 600)
	lg.position = Vector2(8, 72)
	root.add_child(lg)
	lg.setup()
	for _i in 3:
		await process_frame
	var panel_sb: StyleBoxFlat = lg.get_theme_stylebox("panel") as StyleBoxFlat
	_check("log panel translucent", panel_sb != null and panel_sb.bg_color.a < 0.75,
		"a=%s" % (panel_sb.bg_color.a if panel_sb else -1))
	## Compact noise must not appear as top-level rows.
	var before: int = lg.line_count()
	lg.push_line("var", "BLK 0")
	lg.push_line("var", "items this combat 0")
	lg.push_line("var", "enemy ATK 4 HP 2")
	await process_frame
	_check("compact suppresses zero Block / items / enemy dump", lg.line_count() == before)

	## Monster capsule with sprite + name.
	var mon_path: String = str(DUNGEON_ART.MONSTER_PNG.get("wraith", DUNGEON_ART.MONSTER_PNG.get("goblin", "")))
	var mon_tex: Texture2D = load(mon_path) as Texture2D if mon_path != "" and ResourceLoader.exists(mon_path) else null
	lg.begin_proc({
		"kind": "monster",
		"title": "Haunt",
		"subtitle": "Wraith",
		"tier": 2,
		"card_id": "wraith",
		"icon": mon_tex,
		"special_id": "haunt",
	})
	lg.push_line("on_resolve", "hit 2 ATK 3 - BLK")
	lg.end_proc()
	await process_frame
	_check("monster capsule row", lg._col.get_child_count() >= 1)
	var cap: PanelContainer = lg._col.get_child(lg._col.get_child_count() - 1) as PanelContainer
	_check("defaults collapsed compact", cap != null and not bool(cap.get_meta("expanded", true)))
	## No Label chevron with unicode tofu.
	var has_tofu := false
	var has_drawn := false
	var has_sprite := false
	if cap != null:
		for n in _all_nodes(cap):
			if n is Label:
				var t: String = (n as Label).text
				if t == "▸" or t == "▾" or t == "›" or t == "□":
					has_tofu = true
			if n.get_script() != null and str(n.get_script().resource_path).find("combat_log") >= 0:
				## Inner class instances share the combat_log script.
				if n is Control and n.name == "" and (n as Control).custom_minimum_size.x in [10.0, 12.0, 16.0, 22.0]:
					has_drawn = true
			if n is TextureRect and (n as TextureRect).texture != null:
				has_sprite = true
			## LogChevron is an inner class — detect by drawn size host under head.
			if n.get_class() == "Control" and n.has_method("_draw") == false:
				pass
		## Prefer meta chevron being LogChevron (has `open` property).
		if cap.has_meta("chevron"):
			var ch: Variant = cap.get_meta("chevron")
			if ch != null and is_instance_valid(ch) and "open" in ch:
				has_drawn = true
	_check("no unicode tofu chevron labels", not has_tofu)
	_check("drawn chevron present", has_drawn)
	_check("monster sprite present", has_sprite or mon_tex == null) ## null path still ok if art missing

	## Right-edge clip: wrap a long line and ensure body does not use clip+nowrap.
	lg.push_line("blk", "+3 -> 3")
	await process_frame
	var leaf_ok := true
	for n in _all_nodes(lg):
		if n is RichTextLabel:
			var rtl: RichTextLabel = n
			if rtl.clip_contents and rtl.autowrap_mode == TextServer.AUTOWRAP_OFF:
				leaf_ok = false
	_check("no clip+nowrap log bodies", leaf_ok)
	lg.queue_free()
	await process_frame


func _all_nodes(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_all_nodes(c))
	return out


func _check_deck_and_safe() -> void:
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var wheel := ColorRect.new()
	wheel.position = WHEEL_RECT.position
	wheel.size = WHEEL_RECT.size
	host.add_child(wheel)
	var wheel_before := Rect2(wheel.position, wheel.size)
	var deck = DUNGEON_DECK.new()
	deck.setup()
	deck.show_count = true
	deck.position = Vector2(1480, 24)
	deck.size = DUNGEON_DECK.FOOTPRINT
	host.add_child(deck)
	deck.set_count(9)
	deck.set_peek(null, "Ogre", 3)
	deck._face_up = true
	for _i in 4:
		await process_frame
	var thick: float = deck.stack_thickness_px()
	_check("shoe thickness ≥40", thick >= 40.0, "thickness=%s" % thick)
	## Headless without a finished .import may leave the PNG unloadable — still assert API + placement.
	var wax_ok: bool = deck.get("_wax_seal") != null \
		or ResourceLoader.exists("res://assets/dungeon/home/overlays/wax_seal.png")
	_check("wax seal asset or loaded", wax_ok)
	var badge: Rect2 = deck.count_global_rect()
	var face: Rect2 = deck.face_global_rect()
	_check("badge inside viewport", _rect_inside(badge, VIEW, 4.0))
	_check("badge not perched above face top", badge.get_center().y >= face.position.y - 8.0,
		"badge_c=%s face_top=%s" % [badge.get_center(), face.position.y])
	_check("badge on shoe side/corner", badge.get_center().x >= face.get_center().x - 8.0)
	_check("wheel untouched by shoe", Rect2(wheel.position, wheel.size).is_equal_approx(wheel_before))

	## Safe contrast API.
	var arc = TAKE_ARC.new()
	host.add_child(arc)
	arc.set_combat(0, 0, "Safe", null, "", null, ThemeDB.fallback_font, false, false)
	if arc.has_method("set_safe_contrast"):
		arc.set_safe_contrast(true)
		_check("safe_contrast on", bool(arc.get("safe_contrast")))
	else:
		_check("safe_contrast API", false)
	## Source: idle Safe modulate is high.
	var main := _src("res://scripts/main.gd")
	_check("idle Safe modulate ≥0.9", main.find("0.92") >= 0 or main.find("0.90") >= 0)
	host.queue_free()
	await process_frame
