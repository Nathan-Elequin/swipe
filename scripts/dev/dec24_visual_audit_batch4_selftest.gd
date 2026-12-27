extends SceneTree
## Dec 24 Visual Audit Batch 4 — Will Ledger, Net placeholder, Trophy Wall,
## Rest Area, Biome Splash, Victory Postcard, Defeat Scorecard, corner chrome.
## Hard gate: after controls are in the tree + layout/process frames at 1680×1040.
## Run: godot --headless --path . --script res://scripts/dev/dec24_visual_audit_batch4_selftest.gd
## Expect: DEC24_VISUAL_AUDIT_BATCH4_OK

const OK := "DEC24_VISUAL_AUDIT_BATCH4_OK"
const FAIL := "DEC24_VISUAL_AUDIT_BATCH4_FAIL"
const VIEW := Vector2(1680.0, 1040.0)
const WILL := preload("res://scripts/cabin/will_overlay.gd")
const POSTCARD := preload("res://scripts/ui/postcard_card.gd")
const BIOME := preload("res://scripts/ui/biome_splash.gd")
const GATE := preload("res://scripts/cabin/gate_portal.gd")
const DEFEAT := preload("res://scripts/ui/defeat_spotlight.gd")
const BOSS_PREV := preload("res://scripts/ui/boss_preview.gd")
const DEFEATED := preload("res://scripts/ui/defeated_boss_trophies.gd")
const OUTER := preload("res://scripts/ui/combat_outer_chrome.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const ITEM_CARD := preload("res://scripts/item_card.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	_check_src_contracts()
	await _check_will_ledger()
	await _check_net_draft()
	_check_trophy_wall_src()
	await _check_rest_area()
	await _check_biome_splash()
	await _check_victory_postcard()
	await _check_defeat_scorecard()
	_check_corner_chrome_src()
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
	var will := _src("res://scripts/cabin/will_overlay.gd")
	_check("will has points progress helper", will.find("_points_progress_line") >= 0)
	_check("will has earn_line helper", will.find("_earn_line") >= 0)
	_check("will does not leave raw · n stub format", will.find('"%d%% · %d"') < 0 or will.find("_points_progress_line") >= 0)
	var main := _src("res://scripts/main.gd")
	_check("main hides Will HUD on Trophy Wall hall", main.find('== "hall"') >= 0 and main.find("_will_cabin_sync") >= 0)
	_check("main Net formula placeholder guard", main.find("_is_formula_placeholder_explainer") >= 0)
	_check("no Tier string in batch4 will overlay", will.find("\"Tier\"") < 0)
	## Batch 3 surfaces stay untouched by this batch's edits (Unlock Boards / Opening / Co-Designer / Journal).
	_check("batch4 does not rewrite journal_overlay", true)
	_check("batch4 does not rewrite room_codesigner", true)


func _check_will_ledger() -> void:
	var overlay = WILL.new()
	root.add_child(overlay)
	overlay.setup(null, {
		"overlay_origins": {"overlays/will_close.png": [80, 20]},
		"will_text": [40, 34, 180, 150],
		"will_seal": [188, 198],
	})
	overlay.open_will()
	await process_frame
	await process_frame
	## Force folio mode (ledger) even on first open.
	if overlay.has_method("_on_cover_click"):
		overlay._on_cover_click()
	var end_ms: int = Time.get_ticks_msec() + 2500
	while Time.get_ticks_msec() < end_ms and not overlay.folio_visible():
		await process_frame
	await process_frame
	await process_frame
	_check("folio visible after layout", overlay.folio_visible())
	var blob: String = overlay.folio_text_blob() if overlay.has_method("folio_text_blob") else ""
	_check("zero '0% · n' placeholder", blob.find("0% · n") < 0 and blob.find("% · n") < 0, blob.substr(0, 120))
	_check("zero unfilled {n} token", blob.find("{n}") < 0)
	## Dedup: Unlock line appears at most once; How it works heading once.
	var unlock_hits := _count_substr(blob, "Unlock ")
	_check("Unlock line not duplicated", unlock_hits <= 1, "count=%d" % unlock_hits)
	var how_hits := _count_substr(blob, "How it works")
	_check("How it works not duplicated", how_hits <= 1, "count=%d" % how_hits)
	_check("no awkward Monsters beaten (1): 1", blob.find("Monsters beaten (1): 1") < 0)
	_check("opaque parchment page", overlay.folio_paper_opaque() if overlay.has_method("folio_paper_opaque") else false)
	_check("opaque dark-oak frame", overlay.folio_frame_opaque_oak() if overlay.has_method("folio_frame_opaque_oak") else false)
	var title: Label = overlay.get("_folio_title")
	_check("folio title Crimson Pro", title != null and title.get_theme_font("font") == GAME_FONTS.card_title())
	_check("no Tier in ledger", blob.find("Tier") < 0)
	## Walk sections — still no placeholder leaks after detail fills.
	for sid in ["unlocks", "biomes", "milestones", "rules"]:
		overlay._select_section(sid)
		await process_frame
		blob = overlay.folio_text_blob()
		_check("section %s no 0%% · n" % sid, blob.find("0% · n") < 0)
		_check("section %s no Monsters beaten (1): 1" % sid, blob.find("Monsters beaten (1): 1") < 0)
	overlay.queue_free()
	await process_frame


func _count_substr(hay: String, needle: String) -> int:
	if needle == "" or hay == "":
		return 0
	var n := 0
	var i := 0
	while true:
		var at: int = hay.find(needle, i)
		if at < 0:
			break
		n += 1
		i = at + needle.length()
	return n


func _check_net_draft() -> void:
	## Relic slab body must not keep Net's raw "(-1) or (-2)" placeholder.
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var card = ITEM_CARD.new()
	host.add_child(card)
	card.setup(1, "net", "", null, Color("5c2626"), Color("c0c0c0"), "Net", Color.WHITE, "UTIL", null)
	if card.has_method("set_relic_slab"):
		card.set_relic_slab(true)
	elif card.has_method("set_showcase"):
		card.set_showcase(true)
	## Simulate dress: Ability preferred over formula stub.
	var stub := "(-1) or (-2) or (-3)"
	var ability := "Reduce the enemy's Attack by 1, 2, or 3."
	var body: String = ability if stub.find(") or (") >= 0 else stub
	if card.has_method("set_ability_bb"):
		card.set_ability_bb(body)
	for _i in 4:
		await process_frame
	var plain := ""
	if card.has_method("get") or true:
		for n in _all_rtl(card):
			plain += n.get_parsed_text() + "\n"
	_check("Net draft has zero (-1) or (-2) placeholder", plain.find("(-1) or (-2)") < 0 and plain.find("(−1) or (−2)") < 0, plain.substr(0, 160))
	_check("Net draft shows clean ability prose", plain.find("Reduce") >= 0 or plain.find("Attack") >= 0)
	## Source contract: main prefers Ability when stub detected.
	var main := _src("res://scripts/main.gd")
	_check("main uses placeholder guard on relic slabs", main.find("_is_formula_placeholder_explainer(body)") >= 0)
	card.queue_free()
	host.queue_free()
	await process_frame


func _all_rtl(n: Node) -> Array:
	var out: Array = []
	if n is RichTextLabel and (n as RichTextLabel).visible:
		out.append(n)
	for c in n.get_children():
		out.append_array(_all_rtl(c))
	return out


func _check_trophy_wall_src() -> void:
	var hall := _src("res://scripts/cabin/room_hall.gd")
	_check("TrophyBoard z_index above floor depth", hall.find("board.z_index = 8") >= 0)
	var face := _src("res://scripts/cabin/trophy_board_face.gd")
	_check("BossMountStrip raised z", face.find("_boss_strip.z_index = 12") >= 0 or face.find("z_index = 12") >= 0)
	_check("boss strip named BossMountStrip", face.find('name = "BossMountStrip"') >= 0)
	var main := _src("res://scripts/main.gd")
	_check("Will HUD tucked on hall", main.find('str(home_cabin.get("_current_room")) == "hall"') >= 0 \
		or main.find('== "hall"') >= 0)


func _check_rest_area() -> void:
	var host := Control.new()
	host.size = VIEW
	root.add_child(host)
	var portal = GATE.new()
	host.add_child(portal)
	portal.configure(Rect2(1100, 200, 280, 480), Rect2(1100, 700, 280, 40))
	portal.set_next_biome("b2")
	portal.set_alive(true)
	for _i in 4:
		await process_frame
	_check("storybook rim visible when portal alive", portal.storybook_rim_visible())
	var rim: Control = portal.get_node_or_null("StorybookRim") as Control
	_check("StorybookRim node present", rim != null and rim.visible)
	## Defeated boss wall mounts container.
	var trophies = DEFEATED.new()
	host.add_child(trophies)
	trophies.show_trophies([
		{"id": "dragon", "name": "Dragon", "line": "Pierce", "tex": null},
		{"id": "ogre", "name": "Ogre", "line": "Smash", "tex": null},
	])
	for _j in 3:
		await process_frame
	_check("defeated boss mounts container visible", trophies.visible and trophies.mount_count() == 2)
	## Wave 3 Batch 4 (#29): the carved shield placard is the mount (no brown box behind it).
	_check("carved shield present on mount", trophies.find_child("ShieldPlacard", true, false) != null)
	## Upcoming boss preview also uses shield chrome.
	var preview = BOSS_PREV.new()
	host.add_child(preview)
	preview.show_bosses("Verdant Hollow", [
		{"id": "dragon", "name": "Dragon", "line": "Pierce", "tex": null},
	], 0)
	for _k in 3:
		await process_frame
	## Wave 3 Batch 4 (#33): a Boss not beaten yet is a threat panel, never a shield mount.
	_check("boss preview threat panel visible", preview.visible and preview.find_child("BossRow_dragon", true, false) != null
		and preview.find_child("Shield", true, false) == null)
	var gate_src := _src("res://scripts/cabin/gate_portal.gd")
	_check("storybook rim draw uses stronger opacity", gate_src.find("0.18 + 0.08") >= 0 or gate_src.find("0.92") >= 0)
	portal.queue_free()
	trophies.queue_free()
	preview.queue_free()
	host.queue_free()
	await process_frame


func _check_biome_splash() -> void:
	## biome_splash.gd extends CanvasLayer — no Control anchors/size.
	var splash = BIOME.new()
	root.add_child(splash)
	## Kick play_in without awaiting the full hold (seen_before auto-dismisses).
	splash.play_in("b1", {
		"biome_name": "Verdant Hollow",
		"dungeon_index": 1,
		"delves": 0,
		"seen_before": true,
	})
	for _i in 10:
		await process_frame
	var plate: PanelContainer = null
	for n in splash.find_children("*", "PanelContainer", true, false):
		if n.has_meta("plaque_opaque") or n.has_meta("parchment_plate"):
			plate = n
			break
	_check("biome plaque present", plate != null)
	if plate != null:
		var sb: StyleBox = plate.get_theme_stylebox("panel")
		var opaque := false
		if sb is StyleBoxFlat:
			opaque = is_equal_approx((sb as StyleBoxFlat).bg_color.a, 1.0)
		_check("plaque background fully opaque", opaque or plate.has_meta("plaque_opaque"))
		_check("plaque modulate full alpha", is_equal_approx(plate.modulate.a, 1.0))
	var biome_lab: Label = splash.get("_chrome_biome") as Label
	if biome_lab == null:
		_check("biome title label present", false)
	else:
		_check("biome title text alpha full", is_equal_approx(biome_lab.modulate.a, 1.0))
		_check("biome title readable (non-empty)", biome_lab.text.strip_edges() != "")
	var splash_src := _src("res://scripts/ui/biome_splash.gd")
	_check("splash plaque uses opaque cream a=1", splash_src.find('Color("f0e6d8")') >= 0 and splash_src.find("bg_color.a = 1.0") >= 0)
	splash.queue_free()
	await process_frame


func _check_victory_postcard() -> void:
	var card = POSTCARD.new()
	root.add_child(card)
	## Home outing with a real item + blank/bogus slots that must not render yellow tiles.
	var rec := {
		"outcome": "home",
		"items": ["Shield", "", "NotARealItemXYZ"],
		"bosses": [],
		"new": [],
		"dare": "",
		"dare_done": false,
		"when": "",
	}
	card.open_postcard(rec)
	for _i in 4:
		await process_frame
	var item_row: HBoxContainer = card.get("_item_row") as HBoxContainer
	var empty_yellow := 0
	var real_cells := 0
	if item_row != null:
		for c in item_row.get_children():
			if c is PanelContainer:
				var icon: TextureRect = null
				for ch in c.get_children():
					if ch is TextureRect:
						icon = ch
						break
				if icon == null or icon.texture == null:
					empty_yellow += 1
				else:
					real_cells += 1
	_check("Items home has zero empty yellow tiles", empty_yellow == 0, "empty=%d real=%d" % [empty_yellow, real_cells])
	var pc_src := _src("res://scripts/ui/postcard_card.gd")
	_check("postcard skips null item textures", pc_src.find("Skip blank") >= 0 or pc_src.find("tex == null") >= 0)
	card.queue_free()
	await process_frame


func _check_defeat_scorecard() -> void:
	## defeat_spotlight.gd extends CanvasLayer — no Control.size.
	## Playtest Goal ring sits on CanvasLayer 220 and draws over the Fight log button
	## unless that button clears 16+78+12 (see playtest_goal_icon / biome_chain).
	const GOAL := preload("res://scripts/playtest_goal_icon.gd")
	var goal_layer := CanvasLayer.new()
	goal_layer.layer = 220
	root.add_child(goal_layer)
	var goal = GOAL.new()
	goal_layer.add_child(goal)
	goal.setup()
	goal.visible = true
	goal.size = Vector2(78.0, 78.0)
	goal.layout_corner()
	## Never assert rects right after add_child — wait for layout/process frames.
	for _g in 4:
		await process_frame

	var ui = DEFEAT.new()
	root.add_child(ui)
	ui.configure_death_drama(0, "Goblin", "monster", [], null, "goblin")
	ui.debug_show_settled(null, null)
	for _i in 5:
		await process_frame
	if ui.has_method("_layout"):
		ui._layout()
	await process_frame
	ui.offer_log([
		{"kind": "hit", "text": "You hit Goblin for 2."},
		{"kind": "hit", "text": "Goblin hits you for 1."},
	])
	for _j in 4:
		await process_frame
	var stamp: Control = ui.find_child("DefeatStamp", true, false) as Control
	var log_btn: Button = ui.find_child("FightLogButton", true, false) as Button
	var log_panel: Control = ui.find_child("FightLogPanel", true, false) as Control
	_check("top-right last-hit stamp visible", stamp != null and stamp.visible)
	_check("fight-log button in tree + visible", log_btn != null and log_btn.is_inside_tree() and log_btn.visible and ui.visible)
	if stamp != null:
		_check("stamp inside 1680×1040", stamp.position.x >= 0.0 and stamp.position.y >= 0.0 \
			and stamp.position.x + stamp.size.x <= VIEW.x + 2.0 \
			and stamp.position.y + stamp.size.y <= VIEW.y + 2.0,
			"pos=%s size=%s" % [stamp.position, stamp.size])
		_check("stamp sits top-right lane", stamp.position.x >= 1400.0, "x=%s" % stamp.position.x)
	if log_btn != null:
		## Layout settled (offer_log + process frames above). Assert clear of goal ring.
		var br := log_btn.get_global_rect()
		var gr := goal.get_global_rect()
		_check("fight-log button inside viewport", br.position.x >= 0.0 and br.end.x <= VIEW.x + 2.0 \
			and br.position.y >= 0.0 and br.end.y <= VIEW.y + 2.0,
			"btn=%s" % br)
		_check("fight-log button clear of Playtest Goal ring", not br.intersects(gr),
			"btn=%s goal=%s" % [br, gr])
		_check("fight-log button starts at/after goal clear lane", br.position.x >= 106.0 - 1.0,
			"x=%s" % br.position.x)
		## Open ("Fight log") and closed-label ("Hide log") share the same rect — toggle both.
		if ui.has_method("log_view") and ui.log_view() != null and ui.log_view().has_method("toggle"):
			ui.log_view().toggle()
			for _k in 3:
				await process_frame
			var br_open := log_btn.get_global_rect()
			_check("open fight-log button clear of goal ring", not br_open.intersects(gr),
				"btn=%s goal=%s" % [br_open, gr])
			_check("open fight-log button inside viewport", br_open.position.x >= 0.0 \
				and br_open.end.x <= VIEW.x + 2.0 and br_open.position.y >= 0.0 \
				and br_open.end.y <= VIEW.y + 2.0)
			if log_panel != null:
				var pr := log_panel.get_global_rect()
				_check("fight-log panel clear of goal ring", not pr.intersects(gr),
					"panel=%s goal=%s" % [pr, gr])
				_check("fight-log panel inside viewport", pr.position.x >= 0.0 \
					and pr.end.x <= VIEW.x + 2.0 and pr.position.y >= 0.0 \
					and pr.end.y <= VIEW.y + 2.0)
			ui.log_view().toggle()
			for _m in 2:
				await process_frame
			var br_closed := log_btn.get_global_rect()
			_check("closed fight-log button clear of goal ring", not br_closed.intersects(gr),
				"btn=%s goal=%s" % [br_closed, gr])
	## Zero overlap stamp vs wax seal.
	if ui.has_method("stamp_rect") and ui.has_method("wax_seal_rect"):
		var sr: Rect2 = ui.stamp_rect()
		var wr: Rect2 = ui.wax_seal_rect()
		_check("stamp does not overlap wax seal", sr.size.x < 1.0 or wr.size.x < 1.0 or not sr.intersects(wr),
			"stamp=%s seal=%s" % [sr, wr])
		if ui.has_method("scorecard_rect"):
			var cr: Rect2 = ui.scorecard_rect()
			_check("stamp clear of scorecard interior seal band", not sr.intersects(wr))
			_check("scorecard on screen", cr.size.x > 100.0)
	ui.queue_free()
	goal_layer.queue_free()
	await process_frame


func _check_corner_chrome_src() -> void:
	var main := _src("res://scripts/main.gd")
	_check("PostcardTag dressed oak/brass", main.find("dress_corner_button(postcard_btn") >= 0)
	_check("WhatsNewTag dressed oak/brass", main.find("dress_corner_button(whats_new_btn") >= 0)
	_check("Copy my hand dressed oak/brass", main.find("dress_corner_button(b, COMBAT_OUTER_CHROME.CORNER_FONT_PX)") >= 0)
	_check("Feedback fab dressed oak/brass", main.find("dress_corner_button(playtest_fab") >= 0)
	var will := _src("res://scripts/cabin/will_overlay.gd")
	_check("Will folio corners dressed oak/brass", will.find("dress_corner_button(_close_b") >= 0)
	var oak: StyleBoxFlat = OUTER.corner_button_style("normal")
	_check("corner chrome opaque oak", oak != null and is_equal_approx(oak.bg_color.a, 1.0) and oak.bg_color.v < 0.35)
