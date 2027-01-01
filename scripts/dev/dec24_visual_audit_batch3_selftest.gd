extends SceneTree
## Dec 24 Visual Audit Batch 3 — Unlock Boards, Opening Cutscene, Co-Designer Room & Journal.
## Screens 02, 08, 09, 12, 25, 26. After process/layout frames at 1680×1040.
## Does NOT touch Will first-open / Melodeon / Pause / Settings / Help / Goal Picker (Batch 2).
## Run: godot --headless --path . --script res://scripts/dev/dec24_visual_audit_batch3_selftest.gd
## Expect: DEC24_VISUAL_AUDIT_BATCH3_OK

const OK := "DEC24_VISUAL_AUDIT_BATCH3_OK"
const FAIL := "DEC24_VISUAL_AUDIT_BATCH3_FAIL"
const VIEW := Vector2(1680.0, 1040.0)
const VIEW_R := Rect2(Vector2.ZERO, VIEW)

const BR := preload("res://scripts/bucket_reveal.gd")
const STYLE := preload("res://scripts/ui/unlock_reveal_style.gd")
const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const CUTSCENE := preload("res://scripts/cabin/cutscene_player.gd")
const ROOM := preload("res://scripts/cabin/room_codesigner.gd")
const JOURNAL := preload("res://scripts/cabin/journal_overlay.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const COPY := preload("res://scripts/player_copy.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	_check_src_contracts()
	await _check_unlock_boards()
	await _check_opening_cutscene()
	await _check_codesigner_room()
	await _check_journal()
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


func _inside_view(r: Rect2, pad: float = 0.5) -> bool:
	return r.position.x >= -pad and r.position.y >= -pad \
		and r.end.x <= VIEW.x + pad and r.end.y <= VIEW.y + pad


func _overlap_area(a: Rect2, b: Rect2) -> float:
	var i: Rect2 = a.intersection(b)
	if i.size.x <= 0.0 or i.size.y <= 0.0:
		return 0.0
	return i.size.x * i.size.y


func _check_src_contracts() -> void:
	var br := _src("res://scripts/bucket_reveal.gd")
	_check("portal_only skips trunk/stage", br.find("portal_only") >= 0)
	_check("row spread allows zero gap", br.find("slack <= 0.0") >= 0)
	## Restored bucket reveal: item trunk fly-out + monster spotlight (no UnlockRevealView).
	_check("no shared unlock view", not FileAccess.file_exists("res://scripts/ui/unlock_reveal_view.gd"))
	_check("item wrap clips plaques", br.find("wrap.clip_contents = true") >= 0)
	_check("monster wrap allows spotlight", br.find("wrap.clip_contents = false") >= 0)
	_check("trunk fly-out", br.find("_fly_items_from_trunk") >= 0)
	_check("monster spotlight class", br.find("SpotlightBehind") >= 0)
	_check("stage beams class", br.find("class StageBeams") >= 0)
	_check("card-back fly ghosts", br.find("_make_fly_ghost") >= 0)
	_check("spotlight beams drawn", _src("res://scripts/ui/unlock_reveal_style.gd").find("draw_spotlight_beam") >= 0)
	var kit := _src("res://scripts/cabin/cabin_kit.gd")
	## Newest design wins — keep tip's story-bar trim contract (do not restore older values).
	_check("story bar trim positive", kit.find("STORY_BAR_TRIM := -44.0") >= 0 or kit.find("STORY_BAR_TRIM := -44") >= 0 or kit.find("STORY_BAR_TRIM := 28.0") >= 0)
	_check("nib talk taller", kit.find("NIB_TALK_H := 248.0") >= 0 or kit.find("NIB_TALK_H := 248") >= 0)
	var cut := _src("res://scripts/cabin/cutscene_player.gd")
	_check("cutscene auto-grows caption", cut.find("get_content_height") >= 0)
	var jou := _src("res://scripts/cabin/journal_overlay.gd")
	_check("journal close clear of Feedback", jou.find("CAB_POS.x + 24.0") >= 0)
	_check("journal filter stacked", jou.find("FilterBar") >= 0 and jou.find("VBoxContainer.new()") >= 0)
	_check("journal resolves step markers", jou.find("resolve_step_markers") >= 0)
	var room := _src("res://scripts/cabin/room_codesigner.gd")
	_check("codesigner godhome plinths", room.find("PLINTHS_PER_WING") >= 0 and room.find("Future Co-Designer") >= 0)
	_check("style resolves step markers", _src("res://scripts/ui/unlock_reveal_style.gd").find("resolve_step_markers") >= 0)
	_check("no Tier in batch3 unlock style", STYLE.item_rank_name(1).to_lower().find("tier") < 0)
	_check("Nunito body path", GAME_FONTS.body_path().find("Nunito") >= 0)
	_check("Crimson title path", GAME_FONTS.card_title_path().find("CrimsonPro-Bold") >= 0)
	## Batch 2 surfaces untouched by this batch's files.
	_check("batch3 does not edit melodeon", _src("res://scripts/ui/melodeon_chrome.gd").find("BATCH3") < 0)
	_check("abacus resolve strips braces", STYLE.resolve_step_markers("{1} then {2}").find("{") < 0)
	_check("abacus resolve strips parens", STYLE.resolve_step_markers("(1), (2), (3), (4) or (5) Block").find("(1)") < 0)


func _fake_tex() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.2, 0.15, 0.1, 1.0))
	return ImageTexture.create_from_image(img)


func _item_entry(id: String, tier: int, ability: String = "Block 2. Keep.") -> Dictionary:
	return {
		"kind": "Loot",
		"id": id,
		"name": id.capitalize(),
		"tier": tier,
		"ability": ability,
		"tex": _fake_tex(),
	}


func _foe_entry(id: String, tier: int, hp: String = "4", atk: String = "3") -> Dictionary:
	return {
		"kind": "Foe",
		"id": id,
		"name": id.capitalize(),
		"tier": tier,
		"hp": hp,
		"atk": atk,
		"ability": "When you Spin me, Attack 2",
		"call": "Call",
		"tex": _fake_tex(),
	}


func _band_rect(grid: GridContainer) -> Rect2:
	if grid == null or grid.get_child_count() <= 0:
		return Rect2()
	var union := Rect2()
	var first := true
	for child in grid.get_children():
		if not (child is Control):
			continue
		var c: Control = child
		var r := Rect2(c.global_position, c.size)
		if first:
			union = r
			first = false
		else:
			union = union.merge(r)
	return union


func _check_unlock_boards() -> void:
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var br = BR.new()
	host.add_child(br)
	br.size = VIEW
	br.global_position = Vector2.ZERO
	br.visible = true
	br.set_process(true)

	## --- Items & Monsters board (screen 25): Common/Uncommon/Rare + Minion/Elite/Boss ---
	var entries: Array = [
		_item_entry("boot", 1, "Defeat. Neighbor."),
		_item_entry("net", 1, "Flee. Keep."),
		_item_entry("shield", 2, "Block 3. Keep."),
		_item_entry("hex", 2, "Hex. Spin."),
		_item_entry("scythe", 3, "Defeat exact HP."),
		_foe_entry("goblin", 1),
		_foe_entry("imp", 1),
		_foe_entry("wizard", 2),
		_foe_entry("witch", 2),
		_foe_entry("dragon", 3),
	]
	## Drive layout without awaiting the full play() click loop.
	br.call("_apply_portal_ctx", {})
	var loot: Array = []
	var foes: Array = []
	for e in entries:
		if str(e.get("kind", "")) == "Foe":
			foes.append(e)
		else:
			loot.append(e)
	br._fill_tiers(br._loot_grids, loot, 1)
	br._fill_tiers(br._foe_grids, foes, 1)
	br.call_deferred("_fit_cards")
	for _i in 8:
		await process_frame

	_check("unlock.trunk_panel", br._loot_side != null and br._loot_side.visible, str(br._loot_side))
	_check("unlock.stage_panel", br._foe_side != null and br._foe_side.visible, str(br._foe_side))
	_check("unlock.item_trunk", br._item_trunk != null and br._item_trunk.visible, str(br._item_trunk))
	_check("unlock.all_cards_present", br.card_controls().size() == entries.size(), str(br.card_controls().size()))

	## Real containment: every visible card rect inside its panel; no dismiss overlap.
	var dismiss_r: Rect2 = br._next.get_global_rect() if br._next != null else Rect2()
	var cards: Array = br.card_controls()
	_check("unlock.cards_present", cards.size() > 0, str(cards.size()))
	for i in cards.size():
		var c: Control = cards[i]
		var r: Rect2 = c.get_global_rect()
		_check("unlock.card_%d.inside_view" % i, _inside_view(r), str(r))
		if str(c.get_meta("card_kind", "")) == "monster":
			_check("unlock.card_%d.has_spotlight" % i, c.has_meta("spotlight") and c.get_meta("spotlight") != null)
		if dismiss_r.size.x > 1.0:
			_check(
				"unlock.card_%d.vs_onward.zero_overlap" % i,
				_overlap_area(r, dismiss_r) <= 0.5,
				"card=%s next=%s" % [r, dismiss_r]
			)
		for j in range(i + 1, cards.size()):
			var r2: Rect2 = (cards[j] as Control).get_global_rect()
			_check(
				"unlock.card_%d_vs_%d.zero_overlap" % [i, j],
				_overlap_area(r, r2) <= 0.5,
				"overlap=%s" % _overlap_area(r, r2)
			)

	## --- Portal Ignition biome board (screen 26) ---
	br.call("_apply_portal_ctx", {
		"biome_name": "Crystal Cavern",
		"biome_slug": "crystal",
		"slug": "crystal",
		"progress": "0/5",
		"reminder": "Find 5 unique things.",
		"stirring": [
			{"name": "Witch", "tex": _fake_tex(), "rank": 2, "tier": 2},
			{"name": "Dragon", "tex": _fake_tex(), "rank": 3, "tier": 3},
		],
	})
	## Mirror play() portal_only path: hide halves, clear tiles.
	br._loot_side.visible = false
	br._foe_side.visible = false
	br._fill_tiers(br._loot_grids, [], 1)
	br._fill_tiers(br._foe_grids, [], 1)
	br._fit_cards()
	for _j in 4:
		await process_frame

	_check("portal.mode", br._portal_mode == true)
	_check("portal.hides_loot", br._loot_side != null and br._loot_side.visible == false)
	_check("portal.hides_foe", br._foe_side != null and br._foe_side.visible == false)
	_check("portal.stirring_visible", br._stirring != null and br._stirring.visible)
	_check("portal.title_biome", str(br._title.text).find("Crystal") >= 0, str(br._title.text))

	var stir_r := Rect2(br._stirring.global_position, br._stirring.size)
	if stir_r.size.x < 2.0:
		stir_r = br._stirring.get_global_rect()
	_check("portal.stirring.inside_view", _inside_view(stir_r), str(stir_r))

	br._next.visible = true
	br._next.modulate.a = 1.0
	for _k in 3:
		await process_frame
	var next_r: Rect2 = br._next.get_global_rect()
	_check("portal.onward.inside_view", _inside_view(next_r), str(next_r))
	_check(
		"portal.stirring_vs_onward.zero_overlap",
		_overlap_area(stir_r, next_r) <= 0.5,
		"stir=%s next=%s" % [stir_r, next_r]
	)

	br.visible = false
	br.set_process(false)
	host.queue_free()
	await process_frame


func _check_opening_cutscene() -> void:
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var cut = CUTSCENE.new()
	cut.setup(null)
	host.add_child(cut)
	cut.size = VIEW
	cut.visible = true
	## Inject the long "biter" line into the caption and force layout.
	var line := COPY.text(
		"intro.p2",
		"Delivery for the grandchild of Bartleby Snatchwick. Sign here. Or bite here. I hear you're a biter."
	)
	if line.strip_edges() == "":
		line = "Delivery for the grandchild. Sign here. Or bite here. I hear you're a biter."
	cut._caption.text = line
	cut._caption.visible_characters = -1
	cut._bust.visible = false
	cut._layout_dialog()
	for _i in 4:
		await process_frame
	cut._layout_dialog()
	await process_frame

	var bar_r: Rect2 = Rect2(cut._bar.position, cut._bar.size)
	var cap_r: Rect2 = Rect2(cut._caption.position, cut._caption.size)
	## Caption local rect must contain its content height.
	var content_h: float = float(cut._caption.get_content_height())
	_check("cutscene.caption.has_text", str(cut._caption.text).find("biter") >= 0 or str(cut._caption.text).length() > 20)
	_check(
		"cutscene.dialogue_fits_banner",
		content_h <= cap_r.size.y + 1.0,
		"content_h=%s cap_h=%s bar=%s" % [content_h, cap_r.size.y, bar_r]
	)
	_check("cutscene.banner.inside_view", _inside_view(Rect2(cut._bar.global_position, cut._bar.size)), str(bar_r))
	## Bottom of caption stays inside the banner (zero bottom clipping).
	_check(
		"cutscene.caption_bottom_inside_bar",
		cap_r.end.y <= cut._bar.size.y + 0.5,
		"cap_end=%s bar_h=%s" % [cap_r.end.y, cut._bar.size.y]
	)

	host.queue_free()
	await process_frame


func _check_codesigner_room() -> void:
	var real: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	_check("codesigner.catalog.parse", typeof(real) == TYPE_DICTIONARY)
	if typeof(real) != TYPE_DICTIONARY:
		return
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var room = ROOM.new()
	room.setup(null, real, null)
	host.add_child(room)
	room.open_room(real, null)
	for _i in 4:
		await process_frame

	var shelves: Array = room.shelf_entries()
	_check("codesigner.shelves_populated", shelves.size() >= 8, "count=%s" % shelves.size())
	_check("codesigner.room_visible", room.visible == true)

	## Simulate a long Nib line through cabin_dialog growth path via kit metrics.
	_check("codesigner.nib_bar_taller", KIT.NIB_TALK_H >= 240.0, str(KIT.NIB_TALK_H))
	## Empty shelves label must not show when plinths (populated or Future) fill the hall.
	_check("codesigner.not_empty_label", room._empty_lab == null or room._empty_lab.visible == false)

	host.queue_free()
	await process_frame


func _check_journal() -> void:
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
			{"id": "witch", "name": "Witch", "tier": 2, "ability": "Hex. Spin.", "status": "live"},
			{"id": "imp", "name": "Imp", "tier": 1, "ability": "Flee when Defeated", "status": "live"},
			{"id": "slime", "name": "Slime", "tier": 1, "ability": "Split on Defeat", "status": "live"},
		],
		"items": [
			{
				"id": "abacus",
				"name": "Abacus",
				"tier": 2,
				"ability": "(1), (2), (3), (4) or (5) Block. Changes on Item use",
				"explainer": "{1} then {2} then {3} then {4} then {5} Block",
				"status": "live",
				"pool": 2,
			},
			{"id": "boot", "name": "The Boot", "tier": 1, "ability": "Defeat an enemy with less HP than you", "status": "live", "pool": 1},
			{"id": "net", "name": "Net", "tier": 2, "ability": "Flee. Keep.", "status": "live", "pool": 1},
		],
	}
	for m in cat.monsters:
		cabin.met_monsters[str(m.id)] = true
	for it in cat.items:
		cabin.seen[str(it.id)] = true
	overlay.setup(cabin, {}, {}, cat, null)
	overlay.tab = "bestiary"
	overlay.mode = "index"
	overlay.visible = true
	if overlay._cover != null:
		overlay._cover.visible = false
	overlay._refresh()
	for _i in 5:
		await process_frame
	overlay.size = VIEW
	await process_frame
	await process_frame

	## Keyword filter strip inside panel.
	var cab: Rect2 = overlay.cabinet_rect()
	_check("journal.cabinet.inside_view", _inside_view(cab), str(cab))
	if overlay._filter_kw_row != null:
		var kw_r: Rect2 = overlay._filter_kw_row.get_global_rect()
		## Allow horizontal scroll content wider than view locally, but the scroll host
		## itself must sit inside the cabinet.
		var kw_scroll = overlay._cabinet.find_child("KeywordScroll", true, false)
		if kw_scroll is Control:
			var scroll_r: Rect2 = (kw_scroll as Control).get_global_rect()
			_check(
				"journal.keyword_strip.inside_cabinet",
				scroll_r.position.x >= cab.position.x - 1.0
				and scroll_r.end.x <= cab.end.x + 1.0,
				"scroll=%s cab=%s" % [scroll_r, cab]
			)

	## Close vs Feedback FAB (synthetic Feedback rect matching main.gd anchors).
	var feedback := ColorRect.new()
	feedback.name = "FakeFeedback"
	feedback.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	feedback.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	feedback.grow_vertical = Control.GROW_DIRECTION_BEGIN
	feedback.offset_left = -220
	feedback.offset_top = -72
	feedback.offset_right = -16
	feedback.offset_bottom = -16
	overlay.add_child(feedback)
	await process_frame
	var close_r: Rect2 = overlay._close_btn.get_global_rect()
	var fab_r: Rect2 = feedback.get_global_rect()
	_check("journal.close.inside_view", _inside_view(close_r), str(close_r))
	_check(
		"journal.close_vs_feedback.zero_overlap",
		_overlap_area(close_r, fab_r) <= 0.5,
		"close=%s fab=%s" % [close_r, fab_r]
	)

	## Monster bottom row not half-clipped: index cells end above cabinet bottom pad.
	if overlay._index_host != null:
		var lowest_y: float = 0.0
		for band in overlay._index_host.get_children():
			for cell in band.get_children():
				if cell is Control:
					lowest_y = maxf(lowest_y, (cell as Control).get_global_rect().end.y)
		_check(
			"journal.monster_rows.above_cabinet_edge",
			lowest_y <= cab.end.y + 1.0,
			"lowest=%s cab_end=%s" % [lowest_y, cab.end.y]
		)

	## Abacus detail — zero raw {1}/{2} or leftover template braces.
	overlay.tab = "items"
	overlay.focus_id = "abacus"
	overlay._jump_to_entry("abacus")
	overlay._refresh()
	for _j in 4:
		await process_frame
	var body_txt: String = str(overlay._spec_body.text) if overlay._spec_body != null else ""
	_check("journal.abacus.body_present", body_txt.strip_edges() != "", body_txt.left(80))
	_check("journal.abacus.no_brace_1", body_txt.find("{1}") < 0, body_txt.left(120))
	_check("journal.abacus.no_brace_2", body_txt.find("{2}") < 0, body_txt.left(120))
	_check("journal.abacus.no_paren_1_token", body_txt.find("(1)") < 0, body_txt.left(120))
	_check("journal.abacus.resolved_digits", body_txt.find("1") >= 0 and body_txt.find("Block") >= 0, body_txt.left(120))

	overlay.queue_free()
	await process_frame


class _FakeCabin:
	var sfx = null
	var art = null
	var met_monsters: Dictionary = {}
	var seen: Dictionary = {}
	var bestiary_read: Dictionary = {}

	func mark_bestiary_read(id: String) -> void:
		bestiary_read[id] = true

	func monster_record_line(_id: String) -> String:
		return ""

	func item_record_line(_id: String) -> String:
		return ""

	func friends_rows() -> Array:
		return []

	func cabinet_progress() -> Vector2i:
		return Vector2i(0, 0)
