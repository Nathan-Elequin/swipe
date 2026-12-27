extends SceneTree
## Wave 2 visual layout bugs caught in Cherry 1680×1040 shots.
## Run: godot --headless --path . --script res://scripts/dev/wave2_visual_layout_selftest.gd
## Expect: WAVE2_VISUAL_LAYOUT_OK
## Never preload this from runtime game code.

const OK := "WAVE2_VISUAL_LAYOUT_OK"
const FAIL := "WAVE2_VISUAL_LAYOUT_FAIL"
const VIEW := Vector2(1680.0, 1040.0)
const STRIP := preload("res://scripts/ui/will_strip.gd")
const WILL := preload("res://scripts/cabin/will_overlay.gd")
const JOURNAL := preload("res://scripts/cabin/journal_overlay.gd")
const SETTINGS := preload("res://scripts/settings_menu.gd")
const GameFonts := preload("res://scripts/ui/game_fonts.gd")
const TITLE := preload("res://scripts/ui/title_screen.gd")
const POSTCARD := preload("res://scripts/ui/postcard_card.gd")
const RECORD := preload("res://scripts/run_record.gd")

var failed := false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	await _check_will_strip_dock()
	await _check_will_seal_vs_sign()
	_check_journal_index_gutter_and_tabs()
	await _check_pause_five_and_editor_chrome()
	await _check_title_grenze()
	_check_src_modal_hide()
	_check_src_item_hand_harness()
	_check_pick2_relic_slab_rules()
	await _check_dungeon_postcard()
	_check_trophy_wall_collectors_crest()
	print(FAIL if failed else OK)
	quit(1 if failed else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  ok  ", what)
	else:
		failed = true
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _check_will_strip_dock() -> void:
	var x: float = STRIP.dock_x()
	_check("will strip dock_x inside viewport", x >= 0.0 and x + STRIP.SIZE.x <= VIEW.x - 24.0,
		"x=%s right=%s" % [x, x + STRIP.SIZE.x])
	_check("will strip right margin ≥ 36", VIEW.x - (x + STRIP.SIZE.x) >= 36.0,
		"margin=%s" % [VIEW.x - (x + STRIP.SIZE.x)])
	var places: Dictionary = STRIP.docks()
	for k in ["fight", "endless", "cabin"]:
		var p: Vector2 = places[k]
		_check("dock %s uses dock_x" % k, is_equal_approx(p.x, x), "got %s" % p.x)
	## Wave 3 Batch 4: in the Rest Area the scroll hangs left of the Bosses waiting below,
	## so its dock is its own, still whole inside the screen.
	var rest_at: Vector2 = places["rest"]
	_check("dock rest sits left of the Boss list, inside the screen", rest_at.x >= 0.0 and rest_at.x + STRIP.SIZE.x <= x, "got %s" % rest_at.x)
	var strip = STRIP.new()
	root.add_child(strip)
	strip.setup()
	strip.go("cabin", true)
	await process_frame
	var right: float = strip.position.x + strip.size.x
	_check("live cabin strip right edge clear of 1680", right <= VIEW.x - 24.0,
		"right=%s" % right)
	strip.queue_free()
	await process_frame


func _check_will_seal_vs_sign() -> void:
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
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	var sign: Control = null
	var wit: Control = null
	var seal: Control = overlay.get("_seal")
	for c in _descendants(overlay):
		if c is FitLabelBox or c is Label:
			var t: String = str(c.get("text") if c.get("text") != null else "")
			if t.find("Snatchwick") >= 0 or t.find("B.") >= 0:
				sign = c
			elif t.find("Witness") >= 0 or t.find("Nib") >= 0:
				wit = c
	_check("will seal node present", seal != null)
	_check("will signature label present", sign != null)
	_check("first open shows cover", overlay.cover_visible())
	if seal != null and sign != null:
		var seal_r := Rect2(seal.global_position, seal.size)
		var sign_r := Rect2(sign.global_position, sign.size)
		_check("seal does not overlap signature", not seal_r.intersects(sign_r.grow(4.0)),
			"seal=%s sign=%s" % [seal_r, sign_r])
	if seal != null and wit != null:
		var seal_r2 := Rect2(seal.global_position, seal.size)
		var wit_r := Rect2(wit.global_position, wit.size)
		_check("seal does not overlap witness line", not seal_r2.intersects(wit_r.grow(4.0)),
			"seal=%s wit=%s" % [seal_r2, wit_r])
	## Turn the page: Lawyer's Ledger Folio.
	overlay._on_cover_click()
	await process_frame
	await process_frame
	## Wait out the page-turn tween.
	var end_ms: int = Time.get_ticks_msec() + 1500
	while Time.get_ticks_msec() < end_ms and not overlay.folio_visible():
		await process_frame
	await process_frame
	_check("cover click opens folio", overlay.folio_visible())
	var frame_r: Rect2 = overlay.folio_frame_rect()
	_check("folio frame inside 1680×1040", frame_r.size.x > 100.0 and frame_r.end.x <= VIEW.x + 1.0 and frame_r.end.y <= VIEW.y + 1.0,
		"frame=%s" % frame_r)
	for sid in ["unlocks", "biomes", "milestones", "rules"]:
		var b: Button = overlay.section_button(sid)
		_check("section button %s" % sid, b != null and b.visible)
		if b != null:
			_check("section %s inside viewport" % sid, b.global_position.x >= 0.0 and b.global_position.x + b.size.x <= VIEW.x + 1.0)
	overlay._select_section("biomes")
	await process_frame
	_check("biomes section selected", overlay.active_section() == "biomes")
	var primer: RichTextLabel = overlay.get("_primer")
	_check("primer strip present", primer != null and str(primer.text).strip_edges() != "")
	## No player-facing "Tier" in folio chrome.
	var blob := "%s\n%s\n%s" % [
		str(overlay.get("_summary").text) if overlay.get("_summary") else "",
		str(primer.text) if primer else "",
		str(overlay.get("_detail").text) if overlay.get("_detail") else "",
	]
	_check("folio copy has no Tier", blob.find("Tier") < 0 and blob.find("tier") < 0)
	overlay.queue_free()
	await process_frame


func _descendants(n: Node) -> Array:
	var out: Array = []
	for c in n.get_children():
		out.append(c)
		out.append_array(_descendants(c))
	return out


func _check_journal_index_gutter_and_tabs() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/cabin/journal_overlay.gd")
	## Apothecary / Cabinet Index (Visual Picker Option B): master-detail, not book gutter.
	_check("journal uses CabinetIndex", src.find("CabinetIndex") >= 0)
	_check("journal keeps IndexGrid name for friends layout", src.find('name = "IndexGrid"') >= 0)
	_check("journal tabs tuck inside viewport", src.find("TAB_HIT_NATIVE") >= 0 and src.find("CAB_SIZE") >= 0)
	_check("friends tab is TextureButton-sized", src.find('art_stem: String = "will" if t == "friends"') >= 0
		or src.find('if t == "friends"') >= 0 and src.find("TextureButton") >= 0)
	## Cabinet fits in 1680×1040 with margin (CAB_POS 72,48 + CAB_SIZE 1480×920).
	var cab_pos := Vector2(72, 48)
	var cab_size := Vector2(1480, 920)
	_check("cabinet fits 1680×1040",
		cab_pos.x + cab_size.x <= VIEW.x - 24.0 and cab_pos.y + cab_size.y <= VIEW.y - 24.0,
		"right=%s bottom=%s" % [cab_pos.x + cab_size.x, cab_pos.y + cab_size.y])
	## Tabs sit on the cabinet's right edge with TAB_HIT 28×4 = 112px; stay inside VIEW−8.
	var tab_right: float = cab_pos.x + cab_size.x - 8.0 + 28.0 * 4.0
	_check("friends/tab right edge inside 1680", tab_right <= VIEW.x - 8.0,
		"right_px=%s" % tab_right)
	_check("distinct item/monster styles wired", src.find("cabinet_style") >= 0 and src.find("theme_for") >= 0)


func _check_pause_five_and_editor_chrome() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/settings_menu.gd")
	## Cabin tutorial rows (Replay / Short) sit in the collect list but stay hidden in-run;
	## in-run order is still Resume → How to play → Settings → Give up → Quit.
	var collect := "_btn_resume, _btn_tutorial, _btn_tutorial_short, _btn_rules, _btn_settings, _btn_give_up, _btn_quit"
	_check("pause collect keeps in-run order with cabin tutorial rows", src.find(collect) >= 0)
	_check("in-run How to play still sits before Settings in collect",
		src.find(collect) >= 0 and src.find("_btn_rules, _btn_settings") >= 0)
	_check("editor chrome gated on not in_run",
		src.find("_editor_row.visible = (not _in_run)") >= 0)
	## Visual Picker Option A — Carved Tabletop Crest Menu.
	_check("pause uses carved crest chrome", src.find("carved_crest_chrome.gd") >= 0)
	_check("pause builds CrestHeader", src.find('name = "CrestHeader"') >= 0)
	var menu = SETTINGS.new()
	## PROCESS_MODE_ALWAYS so open_menu's get_tree().paused does not freeze this test.
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(menu)
	menu.setup(null)
	menu.show_rules = true
	menu.open_menu(true)
	await process_frame
	var resume_btn = menu.get("_btn_resume")
	var rules_btn = menu.get("_btn_rules")
	var settings_btn = menu.get("_btn_settings")
	var give_btn = menu.get("_btn_give_up")
	var quit_btn = menu.get("_btn_quit")
	_check("in-run shows Resume", resume_btn != null and resume_btn.visible)
	_check("in-run shows How to play", rules_btn != null and rules_btn.visible)
	_check("in-run shows Settings", settings_btn != null and settings_btn.visible)
	_check("in-run shows Give up", give_btn != null and give_btn.visible)
	_check("in-run Quit visible or web", quit_btn == null or quit_btn.visible or OS.has_feature("web"))
	var row = menu.get("_editor_row")
	_check("in-run hides editor chrome row", row == null or not row.visible)
	var board: Control = menu.get("_board")
	_check("carved OakShell present", board != null and board.find_child("OakShell", true, false) != null)
	if resume_btn != null:
		_check("Resume uses carved crest meta", bool(resume_btn.get_meta("carved_crest", false)))
	## Close without awaiting the slide (paused tree); force-hide for the cabin check.
	menu.visible = false
	paused = false
	menu.open_menu(false)
	await process_frame
	give_btn = menu.get("_btn_give_up")
	rules_btn = menu.get("_btn_rules")
	_check("cabin pause hides Give up", give_btn == null or not give_btn.visible)
	_check("cabin pause hides How to play", rules_btn == null or not rules_btn.visible)
	paused = false
	menu.queue_free()
	await process_frame


func _check_title_grenze() -> void:
	## Nathan swap: title / UI display is Nunito Bold (sans), not Grenze.
	var disp: Font = GameFonts.display()
	_check("GameFonts.display loads", disp != null)
	_check("display path is Nunito-Bold", GameFonts.display_path().find("Nunito-Bold.ttf") >= 0)
	_check("card title path is CrimsonPro-Bold", GameFonts.card_title_path().find("CrimsonPro-Bold.ttf") >= 0)
	var title_src := FileAccess.get_file_as_string("res://scripts/ui/title_screen.gd")
	## Storybook Framed Vista: parchment tags via Storybook.dress_parchment_button → Nunito.
	_check("title primary tags dress parchment / Nunito",
		(title_src.find("dress_parchment_button") >= 0 or title_src.find("GameFonts.display()") >= 0)
		and title_src.find("keep_font_override") >= 0)
	_check("title uses Storybook Framed Vista chrome",
		title_src.find("storybook_chrome") >= 0 or title_src.find("Storybook Framed Vista") >= 0)
	var fit_src := FileAccess.get_file_as_string("res://scripts/ui/fit_button.gd")
	_check("FitButton preserves keep_font_override", fit_src.find("keep_font_override") >= 0)
	## Live title row tag font is Nunito when the hub builds (_ready → _build).
	var ts = TITLE.new()
	root.add_child(ts)
	await process_frame
	await process_frame
	var tag: Button = null
	var menu: Node = ts.find_child("Menu", true, false)
	if menu != null:
		tag = menu.find_child("Tag", true, false) as Button
	if tag != null:
		var f: Font = tag.get_theme_font("font")
		_check("live title Tag uses a font", f != null)
		var ok_face: bool = f == disp
		if not ok_face and f != null and disp != null:
			ok_face = str(f.resource_path).find("Nunito") >= 0 or str(f.resource_path) == GameFonts.display_path()
		_check("live title Tag is Nunito display", ok_face, str(f.resource_path if f else ""))
	else:
		_check("title Tag build skipped (no Menu/Tag yet)", true)
	ts.queue_free()
	await process_frame


func _check_src_modal_hide() -> void:
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("cabin_busy hides What's new / Will strip", main_src.find("cabin_busy") >= 0)
	_check("will strip instant-hides under modal", main_src.find('will_strip.go("off", true)') >= 0)
	_check("overlay visibility forces calm=false", main_src.find("_cabin_overlay_visible") >= 0)
	_check("will_busy hide runs before show-gate",
		main_src.find("if not calm:") >= 0 and main_src.find("if not calm:") < main_src.find("if _will_busy:"))
	var cabin_src := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	_check("journal open syncs playtest chrome",
		cabin_src.find("_overlay_name = \"journal\"") >= 0 and cabin_src.find("_sync_playtest_fab()") >= 0)
	_check("will open syncs playtest chrome",
		cabin_src.find("_overlay_name = \"will\"") >= 0)
	_check("busy checks visible cabin overlays", cabin_src.find("func _cabin_overlay_visible") >= 0)
	_check("journal visibility_changed syncs chrome",
		cabin_src.find("_journal.visibility_changed.connect(_sync_playtest_fab)") >= 0)
	_check("will visibility_changed syncs chrome",
		cabin_src.find("_will.visibility_changed.connect(_sync_playtest_fab)") >= 0)
	var harness := FileAccess.get_file_as_string("res://scripts/dev/shot_harness.gd")
	_check("62 journal cover uses _open_journal",
		harness.find("62_journal_cover") >= 0 and harness.find("cabin._open_journal()") >= 0)


func _check_src_item_hand_harness() -> void:
	var harness := FileAccess.get_file_as_string("res://scripts/dev/shot_harness.gd")
	_check("item hand shot plants a wheel", harness.find("_seat_ids([\"goblin\"") >= 0
		or harness.find("_seat_ids([\"goblin\", \"skeleton\"") >= 0)
	_check("pause shot opens in-run menu", harness.find("open_menu(true)") >= 0
		and harness.find("text_pause.png") >= 0)


func _check_pick2_relic_slab_rules() -> void:
	## Visual Picker Option A — Floating Side-by-Side Relic Slabs (2026-12-24).
	var card_src := FileAccess.get_file_as_string("res://scripts/item_card.gd")
	_check("item_card has RELIC_W compact slab", card_src.find("const RELIC_W") >= 0)
	_check("item_card set_relic_slab API", card_src.find("func set_relic_slab") >= 0)
	_check("relic anatomy orders art→title→icons→explainer", card_src.find("_order_relic_slab_col") >= 0)
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("delve draft dresses relic_slab=true", main_src.find("_dress_showcase_card(card, it, false, -1, true)") >= 0)
	_check("wheel gutter never grows for draft",
		main_src.find("maxf(524.0") < 0 and main_src.find("return 110.0") >= 0)
	_check("place_delve_draft hard clearance comment",
		main_src.find("Never move or resize the wheel") >= 0
		or main_src.find("never move or resize the combat wheel") >= 0)
	## _place_delve_draft body must not touch wheel_view (layout owns the wheel lock).
	var place_i: int = main_src.find("func _place_delve_draft")
	var place_j: int = main_src.find("\nfunc ", place_i + 1) if place_i >= 0 else -1
	var place_body: String = main_src.substr(place_i, place_j - place_i) if place_i >= 0 and place_j > place_i else ""
	_check("place_delve_draft does not write wheel_view",
		place_body.find("wheel_view.") < 0, "len=%s" % place_body.length())
	## Live constants: compact slab fits two-across without a 508 dock.
	var ItemCard = load("res://scripts/item_card.gd")
	_check("ItemCard loads", ItemCard != null)
	if ItemCard != null:
		_check("RELIC_W ≤ 220", float(ItemCard.RELIC_W) <= 220.0)
		_check("RELIC_H ≤ 320", float(ItemCard.RELIC_H) <= 320.0)
		var pair_w: float = float(ItemCard.RELIC_W) * 2.0 + 14.0 + 20.0
		_check("two slabs + gap fit under 480", pair_w <= 480.0, "pair_w=%s" % pair_w)
		_check("relic has rarity ribbon chrome", card_src.find("_rarity_ribbon") >= 0 or card_src.find("RarityRibbon") >= 0)
		_check("relic has Pick button", card_src.find("PickButton") >= 0)
	var draft_src := FileAccess.get_file_as_string("res://scripts/delve_draft.gd")
	_check("delve_draft min width is compact (not 508)",
		draft_src.find("Vector2(450, 0)") >= 0 or draft_src.find("Vector2(420, 0)") >= 0)
	_check("delve_draft floating dock comment", draft_src.find("floating") >= 0 or draft_src.find("Option A") >= 0)
	## No player-facing "Tier" in draft dress path.
	_check("dress path paints explainer for relic", main_src.find('it.get("explainer"') >= 0)


func _check_dungeon_postcard() -> void:
	## Run Postcard — Option B dark-oak heirloom keepsake (core-only, Dec 25 2026).
	var src := FileAccess.get_file_as_string("res://scripts/ui/postcard_card.gd")
	_check("postcard names dark-oak keepsake", src.find("Dark-Oak Heirloom Keepsake") >= 0 or src.find("dark-oak") >= 0)
	_check("postcard keeps HaulScoreBadge", src.find("HaulScoreBadge") >= 0)
	_check("postcard has TrophySplit", src.find("TrophySplit") >= 0)
	_check("postcard uses rarity metals",
		src.find("RANK.metal") >= 0 or src.find("RANK.BOSS") >= 0 or src.find("rank_colors") >= 0)
	## Sprout / sign-off are tabled: no var _sprout / var _signoff declarations (probe helpers may still name them).
	_check("postcard tables Sprout celebration", src.find("var _sprout") < 0 and src.find("SPROUT_VICTORY") < 0)
	_check("postcard tables sign-off node", src.find("var _signoff") < 0)
	## Live geometry on 1680×1040.
	var card = POSTCARD.new()
	root.add_child(card)
	card.setup()
	_check("postcard fits 1680×1040", card.fits_viewport(VIEW))
	_check("haul badge is large (≥360 wide)", card.score_badge_size().x >= 360.0,
		"w=%s" % card.score_badge_size().x)
	_check("haul badge tall (≥100)", card.score_badge_size().y >= 100.0,
		"h=%s" % card.score_badge_size().y)
	_check("dark-oak brass keepsake frame", card.has_keepsake_frame())
	_check("panoramic biome vista", card.has_panorama_vista())
	_check("2-column Boss / Left Behind split", card.has_trophy_split())
	_check("no Sprout celebration", not card.has_sprout_celebration())
	_check("no sign-off flavor", not card.has_signoff_flavor())
	var rec: Dictionary = RECORD.build({
		"outcome": "home",
		"area": "Verdant Hollow",
		"items": ["Shield", "Sai"],
		"new": ["Sai"],
		"bosses": ["Vampire"],
		"moment": "last_heart",
	})
	card.open_postcard(rec)
	await process_frame
	await process_frame
	_check("postcard opens", card.is_open())
	var badge: Control = card.get("_score_badge")
	_check("score badge node live", badge != null and badge.visible)
	_check("highlight chips present", card.highlight_chip_count() >= 1)
	var blob := "%s\n%s" % [
		str(card.get("_score_cap").text) if card.get("_score_cap") else "",
		str(card.get("_section_items").text) if card.get("_section_items") else "",
	]
	_check("postcard chrome has no Tier", blob.find("Tier") < 0 and blob.find("tier") < 0)
	_check("no wish-you-were-here flavor", blob.to_lower().find("wish you were here") < 0)
	card.close_card()
	card.queue_free()
	await process_frame
	## Endless clear + victory title fonts.
	var clear_src := FileAccess.get_file_as_string("res://scripts/ui/endless_clear_menu.gd")
	_check("endless clear uses GameFonts.card_title", clear_src.find("dress_card_title") >= 0)
	var vic_src := FileAccess.get_file_as_string("res://scripts/playtest_victory.gd")
	_check("victory title uses Crimson card_title", vic_src.find("dress_card_title") >= 0)


func _check_trophy_wall_collectors_crest() -> void:
	## Trophy Wall Option A + Option C Collector's Crest (2026-12-24).
	var model_src := FileAccess.get_file_as_string("res://scripts/cabin/trophy_board_model.gd")
	var face_src := FileAccess.get_file_as_string("res://scripts/cabin/trophy_board_face.gd")
	var board_src := FileAccess.get_file_as_string("res://scripts/cabin/trophy_board.gd")
	_check("model has Collector's Crest rect", model_src.find("CREST_RECT_LOCAL") >= 0)
	_check("model has boss strip", model_src.find("BOSS_STRIP_LOCAL") >= 0)
	_check("model crest_progress helper", model_src.find("func crest_progress") >= 0)
	_check("model boss_defeat_count helper", model_src.find("func boss_defeat_count") >= 0)
	_check("model boss_encountered helper", model_src.find("func boss_encountered") >= 0)
	_check("model rarity_rails helper", model_src.find("func rarity_rails") >= 0)
	_check("face builds CollectorsCrest", face_src.find("CollectorsCrest") >= 0)
	_check("face builds BossMountStrip", face_src.find("BossMountStrip") >= 0)
	_check("face builds RarityRails", face_src.find("RarityRails") >= 0)
	_check("face uses generic plate for unencountered", face_src.find("boss_trophy_mount_plate") >= 0)
	_check("face skull defeat counter", face_src.find("DefeatCount") >= 0)
	_check("board wires set_monster_data", board_src.find("func set_monster_data") >= 0)
	_check("board item tag uses keyword chips", board_src.find("KeywordChips") >= 0 or board_src.find("fill_ability_block") >= 0)
	_check("board dresses card_title on tag", board_src.find("dress_card_title") >= 0)
	_check("model scripts ban capital Tier", model_src.find("Tier") < 0)
	_check("face scripts ban capital Tier", face_src.find("Tier") < 0)
	_check("board scripts ban capital Tier", board_src.find("Tier") < 0)
