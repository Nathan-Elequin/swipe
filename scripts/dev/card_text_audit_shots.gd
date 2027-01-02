extends SceneTree
## Card-text surface audit (annotated real frames). Dev-only; never preloaded by runtime.
##
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     -s res://scripts/dev/card_text_audit_shots.gd

const OUT_DIR := "res://design/visual/card-text-audit-2027-01-01"
const ARTIFACTS := "/opt/cursor/artifacts"
const MAIN_SCENE := "res://scenes/main.tscn"
const VIEW := Vector2i(1680, 1040)
const ITEM_WORDS := preload("res://scripts/item_words.gd")
const OVERLAY_SCR := preload("res://scripts/dev/card_text_audit_overlay.gd")
const KeywordDefs := preload("res://scripts/keyword_defs.gd")
const CHEATS := preload("res://scripts/cabin/cheat_codes.gd")
const RUN_COACH := preload("res://scripts/run_coach.gd")

## Friendly field names + colors (audit brief). Live numbers / extras = grey.
const FIELDS := {
	"ability": {"friendly": "The Sentence", "color": Color("3ECF6E"), "source": "ability"},
	"explainer": {"friendly": "The Fine Print", "color": Color("FF9A3C"), "source": "explainer"},
	"reminder": {"friendly": "The Shift Whisper", "color": Color("B070FF"), "source": "reminder"},
	"log_hint": {"friendly": "The Log Line", "color": Color("4AA8FF"), "source": "log_hint"},
	"special_text": {"friendly": "The Echo", "color": Color("FF6FB5"), "source": "special_text"},
	"call_name": {"friendly": "The Name Tag", "color": Color("FFD23C"), "source": "call_name"},
	"picture_row": {"friendly": "The Picture Row", "color": Color("FFFFFF"), "source": "hotbar_icons", "dashed": true},
	"item_words": {"friendly": "The Starter Whisper", "color": Color("E8D48A"), "source": "item_words"},
	"keyword_tip": {"friendly": "The Keyword Tip", "color": Color("2FD4C4"), "source": "keyword_defs"},
	"live_number": {"friendly": "The Live Number", "color": Color("888888"), "source": "live_value"},
	"card_title": {"friendly": "The Card Title", "color": Color("F0E6D8"), "source": "name"},
	"journal_tale": {"friendly": "The Journal Tale", "color": Color("C4A574"), "source": "lore.journal"},
	"warn_line": {"friendly": "The Warning", "color": Color("FF4444"), "source": "hardcoded_warn"},
	"unknown": {"friendly": "?", "color": Color("888888"), "source": "?"},
}

const ITEM_IDS := ["chakram", "shield", "throwing_knife"]
## Fairweather + Skeleton have reminder text that differs from ability (Shift Whisper).
## Dragon is the Boss.
const MONSTER_IDS := ["fairweather", "skeleton", "dragon"]

var main: Node
var overlay: CanvasLayer
var index: Dictionary = {
	"id": "card-text-audit-2027-01-01",
	"viewport": "1680x1040",
	"fields": {},
	"frames": [],
	"skipped": [],
	"notes": [],
	"rejected": [],
}
var _focus_ids: PackedStringArray = PackedStringArray()
var _focus_kind: String = ""
var _soup_draft_cards: Array = []


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	_seed_field_meta()
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	change_scene_to_file(MAIN_SCENE)
	for _i in 1200:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("items_by_id" in m):
			main = m
			break
	if main == null:
		push_error("main boot failed")
		quit(1)
		return
	for _w in 50:
		await process_frame
	paused = false
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	await _prep_tester_save()
	_hide_chrome()
	_silence_nib()
	overlay = OVERLAY_SCR.new()
	root.add_child(overlay)
	overlay.setup()

	await _shoot_item_surfaces()
	await _shoot_monster_surfaces()
	_write_index()
	_write_summary()
	print("CARD_TEXT_AUDIT_FRAMES=%d SKIPPED=%d REJECTED=%d" % [
		index["frames"].size(), index["skipped"].size(), index["rejected"].size()
	])
	print("CARD_TEXT_AUDIT_OK")
	quit(0)


func _seed_field_meta() -> void:
	for k in FIELDS.keys():
		var row: Dictionary = FIELDS[k]
		index["fields"][k] = {
			"friendly": row["friendly"],
			"color": "#%s" % row["color"].to_html(false),
			"source": row["source"],
			"dashed": bool(row.get("dashed", false)),
		}


## Past-tutorial tester save: Middle Progress + Everything cheat (15474) for full cabinets.
func _prep_tester_save() -> void:
	_hide_chrome()
	if main.home_cabin != null:
		main.home_cabin.stop_story()
		## Fill complete collection so journal/trophy have audit cards claimed.
		if main.home_cabin.has_method("fill_complete_save"):
			main.home_cabin.fill_complete_save()
		elif main.home_cabin.has_method("fill_middle_save"):
			main.home_cabin.fill_middle_save()
		main.home_cabin.tutorial_done = true
		main.home_cabin.tutorial_declined = true
		main.home_cabin.intro_seen = true
		main.home_cabin.nib_first_done = true
		main.home_cabin.counters["delves"] = 99
		## Mark rest/coach lessons so Nib stays quiet.
		for l in ["new_mark", "soup_pot", "extract_haul", "rope", "haul", "will", "rest_hello", "tutorial_return"]:
			main.home_cabin.lesson_flags[l] = true
		for h in RUN_COACH.REST_HINTS:
			main.home_cabin.lesson_flags["coach." + h] = true
	## Apply Everything cheat (lockbox 15474) into campaign state when available.
	if main._campaign != null and ReleaseConfig.developer_commands():
		var ctx := {
			"rules": main._campaign.rules,
			"state": main._campaign.state,
			"entries": main._campaign.state.get("entries", []),
			"shell": main._campaign,
			"main": main,
			"cabin": main.home_cabin,
			"report": {},
		}
		CHEATS.apply_id("everything", ctx)
		if main.home_cabin != null and main.home_cabin.has_method("bind_campaign"):
			main.home_cabin.bind_campaign(main._campaign)
		if main._campaign.has_method("write"):
			main._campaign.write()
	main.in_tutorial = false
	if main.has_method("_mark_playtest_intro_seen"):
		main._mark_playtest_intro_seen()
	for k in ["nib.lesson.will", "nib.lesson.soup_pot", "nib.lesson.rest_hello"]:
		if main.has_method("_mark_run_lesson_seen"):
			main._mark_run_lesson_seen(k)
	_silence_nib()
	for _f in 12:
		await process_frame


func _hide_chrome() -> void:
	for n in ["PlaytestHub", "FeedbackLayer", "Coach", "Toast", "BuildStamp", "TitleScreen", "PlaytestIntro"]:
		var node: Node = main.get_node_or_null(n)
		if node is CanvasItem:
			(node as CanvasItem).visible = false
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "playtest_fab", "playtest_voice"]:
		var n2 = main.get(key)
		if n2 is CanvasItem:
			(n2 as CanvasItem).visible = false
	if main._copy_stamp:
		main._copy_stamp.visible = false
	if main.has_method("_close_playtest_teaser"):
		main._close_playtest_teaser()


## Kill Nib dialogue / tutorial guide / cabin talk so hotbar and cards are not covered.
## keep_tips=true leaves fly_tip / cabin hover tags alone (needed for hover/rest shots).
func _silence_nib(keep_tips: bool = false) -> void:
	main.in_tutorial = false
	if main.tut != null:
		main.tut.visible = false
		if main.tut.has_method("hide"):
			main.tut.hide()
	if main.overlay_tut != null:
		main.overlay_tut.visible = false
	if main.playtest_intro != null:
		if main.playtest_intro.has_method("close_intro"):
			main.playtest_intro.close_intro()
		main.playtest_intro.visible = false
	var cabin = main.home_cabin
	if cabin != null:
		cabin.tutorial_done = true
		cabin.tutorial_declined = true
		cabin.nib_first_done = true
		cabin.intro_seen = true
		cabin._lesson_offer_asked = true
		if cabin._dialog != null:
			if cabin._dialog.has_method("dismiss"):
				cabin._dialog.dismiss()
			elif cabin._dialog.has_method("close"):
				cabin._dialog.close()
			if cabin._dialog is CanvasItem:
				(cabin._dialog as CanvasItem).visible = false
		if not keep_tips and cabin.has_method("hide_hover_tag"):
			cabin.hide_hover_tag()
	if not keep_tips and main.fly_tip != null and main.fly_tip.has_method("hide_plate"):
		main.fly_tip.hide_plate()
	if main.speech_box != null and main.speech_box.has_method("hide_speech"):
		main.speech_box.hide_speech()
	## Hide any leftover hearthside / lesson panels under Main.
	for child in main.get_children():
		var nm := str(child.name).to_lower()
		if child is CanvasItem and (nm.find("coach") >= 0 or nm.find("lesson") >= 0 or nm.find("talk") >= 0):
			if nm.find("audit") < 0:
				(child as CanvasItem).visible = false


func _leave_cabin() -> void:
	var cabin = main.home_cabin
	if cabin == null:
		return
	if cabin._journal and cabin._journal.has_method("close"):
		cabin._journal.close()
	if cabin._dialog != null and cabin._dialog.has_method("dismiss"):
		cabin._dialog.dismiss()
	if main.fly_tip:
		main.fly_tip.hide_plate()
	cabin.visible = false
	if cabin.has_method("close_cabin"):
		cabin.close_cabin()
	main.play_field.visible = true
	_silence_nib()


func _leave_rest() -> void:
	## Soup / rest chrome stays up after pick_downgrade unless we hide it.
	if main.rope_exit != null:
		if main.rope_exit.soup != null and main.rope_exit.soup.has_method("cancel"):
			main.rope_exit.soup.cancel()
		if main.rope_exit.has_method("hide_exit"):
			main.rope_exit.hide_exit()
		main.rope_exit.visible = false
	main._soup_cooking = false
	main._soup_done = false
	if main.play_field != null:
		main.play_field.visible = true
	if main.wheel_view != null:
		main.wheel_view.visible = true
	if main.hotbar_box != null:
		main.hotbar_box.visible = true


func _stage_fight(items: Array, monsters: Array, face: String) -> bool:
	_leave_cabin()
	_leave_rest()
	_hide_chrome()
	_silence_nib()
	var staged: String = str(main.qa_staging_fight(monsters, face, items, false))
	if not staged.begins_with("ok"):
		push_error("staging failed: " + staged)
		return false
	main.in_tutorial = false
	main.in_delve = true
	main.hp = 6
	main.blk = 2
	main.phase = "fighting"
	_leave_rest()
	if main.sfx != null and main.sfx.has_method("set_item_words"):
		main.sfx.set_item_words("off")
	if main.home_cabin != null and "counters" in main.home_cabin:
		main.home_cabin.counters["delves"] = 99
	main._refresh()
	main._layout_play_field()
	_silence_nib()
	for _f in 10:
		await process_frame
	_leave_rest()
	_silence_nib()
	## Sanity: rest chrome must not cover the wheel.
	if main.rope_exit != null and main.rope_exit.visible:
		main.rope_exit.visible = false
	return true


func _hot_card(card_id: String) -> Control:
	if main.hotbar_box == null:
		return null
	for c in main.hotbar_box.get_children():
		if c is Control and "uid" in c and str(c.get("uid")) != "":
			var it: Dictionary = main._find_item(int(c.uid))
			if str(it.get("card_id", "")) == card_id:
				return c
	for i in main.hotbar.size():
		if str(main.hotbar[i].get("card_id", "")) == card_id and i < main.hotbar_box.get_child_count():
			return main.hotbar_box.get_child(i) as Control
	return null


func _item_in_hand(card_id: String) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == card_id:
			return it
	return {}


func _set_words_mode(mode: String, delves: int) -> void:
	if main.sfx != null and main.sfx.has_method("set_item_words"):
		main.sfx.set_item_words(mode)
	if main.home_cabin != null and "counters" in main.home_cabin:
		main.home_cabin.counters["delves"] = delves
	main._hotbar_sig = ""
	main._refresh()
	_silence_nib()
	for _f in 8:
		await process_frame


func _frames_clean() -> bool:
	## Reject if Nib lesson / tutorial guide is still covering the lower third.
	if main.tut != null and main.tut.visible:
		return false
	var cabin = main.home_cabin
	if cabin != null and cabin.dialog_open():
		return false
	return true


func _shoot_item_surfaces() -> void:
	if not await _stage_fight(ITEM_IDS, ["goblin", "bandit", "ogre", "wizard"], "goblin"):
		_skip_all_items("fight staging failed")
		return

	## (1) hotbar default icon-only
	await _set_words_mode("off", 99)
	for iid in ITEM_IDS:
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_01_hotbar_default.png" % iid,
			"item.hotbar_default",
			iid,
			"Hotbar default (icon / glyph plate, starter words off)"
		)

	## (2) hotbar starter/helper words
	await _set_words_mode("on", 1)
	for iid in ITEM_IDS:
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_02_hotbar_starter_words.png" % iid,
			"item.hotbar_starter_words",
			iid,
			"Hotbar with The Starter Whisper on"
		)

	## (3) hotbar Shift (live: hotbar formula paint is off; document truth)
	await _set_words_mode("off", 99)
	main.set_meta("qa_force_shift", true)
	main._shift_held = true
	main.set_process(false)
	if main.wheel_view:
		main.wheel_view.show_shift = true
	main._sync_hotbar_formulas()
	_silence_nib()
	for _f in 6:
		await process_frame
	for iid in ITEM_IDS:
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_03_hotbar_shift.png" % iid,
			"item.hotbar_shift",
			iid,
			"Hotbar while Shift held (live: no formula paint on hotbar cards)"
		)
	main.set_meta("qa_force_shift", false)
	main._shift_held = false
	if main.wheel_view:
		main.wheel_view.show_shift = false
	main.set_process(true)

	## (4) hotbar hover
	for iid in ITEM_IDS:
		_focus(iid, "item")
		var card: Control = _hot_card(iid)
		var it: Dictionary = _item_in_hand(iid)
		if card == null or it.is_empty():
			_skip("item.%s.hotbar_hover" % iid, "hotbar card missing")
			continue
		_leave_cabin()
		_leave_rest()
		## Hide the facing monster plate so the item fly tip is the one on screen.
		if main.combat_stage:
			main.combat_stage.visible = false
		if main.face_box != null:
			main.face_box.visible = false
		if main.has_method("_inspect_item"):
			main._inspect_item(it, true)
		else:
			main._on_item_hovered(it, card)
		for _h in 16:
			await process_frame
		## If fly tip still empty, force show_rule from item rule.
		if main.fly_tip != null and (not main.fly_tip.visible) and main.has_method("_item_rule"):
			var rule: Dictionary = main._item_rule(it)
			main.fly_tip.show_rule(
				str(rule.get("title", "")),
				str(rule.get("value", "")),
				str(rule.get("equation", "")),
				str(rule.get("body", "")),
				str(rule.get("warn", "")),
				null,
				"item",
				iid,
				main._item_look(it) if main.has_method("_item_look") else {}
			)
			for _k in 8:
				await process_frame
		await _capture_frame(
			"item_%s_04_hotbar_hover.png" % iid,
			"item.hotbar_hover",
			iid,
			"Hotbar hover inspect plate"
		)
		main._on_item_unhovered()
		if main.combat_stage:
			main.combat_stage.visible = true
		if main.face_box != null:
			main.face_box.visible = true

	## (5) real pick-two core (delve_draft two relic slabs)
	await _shoot_item_draft_core()

	## (10) combat log + hover tooltip — shoot while still in a clean fight (before soup/rest)
	await _shoot_item_log_hover()

	## (9) unlock reveal
	await _shoot_item_unlock()

	## (7) Grandpa's Journal item page
	await _shoot_item_journal()

	## (8) trophy hover + click
	await _shoot_item_trophy()

	## (6) real soup pot item picker last among items (rest chrome)
	await _shoot_item_soup_picker()
	_leave_rest()


func _shoot_item_draft_core() -> void:
	## Real pick-two: delve_draft_ui with two showcase relic slabs.
	if not await _stage_fight(["net"], ["goblin", "bandit"], "goblin"):
		_skip("item.*.draft_core", "restage failed")
		return
	main.phase = "draft"
	main.in_delve = true
	_silence_nib()
	if main.delve_draft_ui == null:
		_skip("item.*.draft_core", "delve_draft_ui missing")
		return
	## Pair each audit item with a decoy so both cards show in the real picker.
	var decoys := {"chakram": "shield", "shield": "chakram", "throwing_knife": "shield"}
	for iid in ITEM_IDS:
		var decoy_id: String = str(decoys.get(iid, "net"))
		var take: Dictionary = main._make_item(iid)
		var decoy: Dictionary = main._make_item(decoy_id)
		var a: Control = main._delve_draft_card(take)
		var b: Control = main._delve_draft_card(decoy)
		main.delve_draft_ui.present("Loot", "Audit · pick two", a, b, take, decoy)
		main.delve_draft_ui.visible = true
		for _g in 16:
			await process_frame
		_silence_nib()
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_05_draft_core.png" % iid,
			"item.draft_core",
			iid,
			"Pick-two core delve draft (both relic slabs in the real picker)"
		)
		main.delve_draft_ui.hide_draft()
		for c in [a, b]:
			if is_instance_valid(c):
				c.queue_free()


func _shoot_item_soup_picker() -> void:
	## Soup pot's own delve_draft (pick_item path) — real Boss/Elite soup chrome context.
	_leave_cabin()
	main.phase = "rest"
	main.in_delve = true
	if main.has_method("_reset_soup_for_rest"):
		main._reset_soup_for_rest()
	main._refresh()
	_silence_nib()
	for _f in 12:
		await process_frame
	var pot = null
	if main.rope_exit != null:
		pot = main.rope_exit.soup
	if pot == null or pot.get("_draft") == null:
		_skip("item.*.draft_soup", "soup pot draft missing")
		return
	var draft = pot._draft
	for iid in ITEM_IDS:
		var decoy_id := "net" if iid != "net" else "boot"
		var take: Dictionary = main._make_item(iid)
		var decoy: Dictionary = main._make_item(decoy_id)
		var a: Control = main._delve_draft_card(take)
		var b: Control = main._delve_draft_card(decoy)
		## Keep refs so they aren't freed mid-shot.
		_soup_draft_cards = [a, b]
		if pot.has_method("_present_token"):
			pot._present_token(0)
		draft.present("Soup", "Pick one", a, b, take, decoy)
		draft.visible = true
		pot.visible = true
		for _g in 16:
			await process_frame
		_silence_nib()
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_06_draft_soup.png" % iid,
			"item.draft_soup",
			iid,
			"Soup pot item picker (real soup._draft two-card plate)"
		)
		draft.hide_draft()
		for c in _soup_draft_cards:
			if is_instance_valid(c):
				c.queue_free()
		_soup_draft_cards.clear()
	if pot.has_method("cancel"):
		pot.cancel()


func _open_cabin_hall() -> bool:
	var cabin = main.home_cabin
	if cabin == null:
		return false
	_silence_nib()
	## Keep collection flags after open_cabin / show_menu.
	cabin.tutorial_done = true
	cabin.tutorial_declined = true
	cabin.nib_first_done = true
	cabin.intro_seen = true
	cabin._lesson_offer_asked = true
	if cabin.has_method("_grant_all_rooms"):
		cabin._grant_all_rooms()
	elif cabin.get("rooms_unlocked") is Array:
		for r in ["main", "hall", "study", "workshop", "loft"]:
			if not cabin.rooms_unlocked.has(r):
				cabin.rooms_unlocked.append(r)
	cabin.visible = true
	main.play_field.visible = false
	## Hall owns the trophy board — never leave the Front Room and hope.
	if cabin.has_method("show_menu"):
		cabin.show_menu("hall")
	elif cabin.has_method("open_cabin"):
		cabin.open_cabin(main.items_by_id, main.tex_by_item, 5, false, "win", [], [])
		cabin.show_menu("hall")
	if cabin.has_method("_rebuild_shelves"):
		cabin._rebuild_shelves()
	_silence_nib()
	for _f in 24:
		await process_frame
	_silence_nib()
	return cabin._trophy_board != null or cabin.get("_current_room") == "hall"


func _force_journal_idle(cabin) -> void:
	if cabin == null or cabin._journal == null:
		return
	var j = cabin._journal
	## close() is async; a mid-close open_entry no-ops when _closing is true.
	j._closing = false
	j.visible = false
	if j.get("_cover") != null:
		j._cover.visible = false
		j._cover.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _shoot_item_journal() -> void:
	var cabin = main.home_cabin
	if cabin == null or not cabin.has_method("_open_journal_for_card"):
		_skip("item.*.journal", "home_cabin / journal missing")
		return
	if not await _open_cabin_hall():
		_skip("item.*.journal", "cabin open failed")
		return
	for iid in ITEM_IDS:
		cabin.seen[iid] = true
		cabin.swiped[iid] = true
		await _open_journal_entry(cabin, iid)
		_silence_nib(true)
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_07_journal.png" % iid,
			"item.journal",
			iid,
			"Grandpa's Journal item entry"
		)
		_force_journal_idle(cabin)
	_leave_cabin()


func _open_journal_entry(cabin, card_id: String) -> void:
	## open_entry shows the cover first; dismiss cover and refresh the specimen page.
	_force_journal_idle(cabin)
	if cabin._journal != null and cabin._journal.has_method("open_entry"):
		var kind := "bestiary" if main.monsters_by_id.has(card_id) else "items"
		if kind == "bestiary":
			cabin.met_monsters[card_id] = true
		else:
			cabin.seen[card_id] = true
			cabin.swiped[card_id] = true
		cabin._journal.open_entry(kind, card_id)
		for _a in 12:
			await process_frame
		if cabin._journal.get("_cover") != null:
			cabin._journal._cover.visible = false
			cabin._journal._cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if cabin._journal.has_method("open_spread"):
			cabin._journal.open_spread()
		if cabin._journal.has_method("_jump_to_entry"):
			cabin._journal._jump_to_entry(card_id)
		if cabin._journal.has_method("_refresh"):
			cabin._journal._refresh()
		for _b in 20:
			await process_frame
	elif cabin.has_method("_open_journal_for_card"):
		cabin._open_journal_for_card(card_id)
		for _g in 24:
			await process_frame
		if cabin._journal != null and cabin._journal.get("_cover") != null:
			cabin._journal._cover.visible = false
			if cabin._journal.has_method("open_spread"):
				cabin._journal.open_spread()
			if cabin._journal.has_method("_jump_to_entry"):
				cabin._journal._jump_to_entry(card_id)
			if cabin._journal.has_method("_refresh"):
				cabin._journal._refresh()
			for _h in 16:
				await process_frame


func _face_index_for_item(board, card_id: String) -> int:
	var faces: Array = board.get("_faces_data") if board.get("_faces_data") != null else []
	for i in faces.size():
		var raw = faces[i]
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var ids: Array = raw.get("ids", [])
		for id in ids:
			if str(id) == card_id:
				return i
	return 0


func _shoot_item_trophy() -> void:
	var cabin = main.home_cabin
	if cabin == null:
		_skip("item.*.trophy", "home_cabin missing")
		return
	if not await _open_cabin_hall():
		_skip("item.*.trophy", "cabin open failed")
		return
	var board = cabin._trophy_board
	if board == null:
		_skip("item.*.trophy", "trophy board missing")
		_leave_cabin()
		return
	for iid in ITEM_IDS:
		cabin.seen[iid] = true
		cabin.swiped[iid] = true
		if board.has_method("place_claimed"):
			board.place_claimed(iid, false)
		var fi: int = _face_index_for_item(board, iid)
		if board.has_method("slide_to"):
			board.slide_to(fi, true)
		for _w in 10:
			await process_frame
		var slot = board.slot_node(iid) if board.has_method("slot_node") else null
		## Hover: name tip on the live board (Wave 2).
		if board.has_method("_on_slot_hover"):
			board._on_slot_hover(iid, &"claimed")
		elif cabin.has_method("show_hover_tag") and slot != null:
			cabin.show_hover_tag("", slot, {}, str(main.items_by_id.get(iid, {}).get("name", iid)))
		for _h in 12:
			await process_frame
		_silence_nib(true)
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_08a_trophy_hover.png" % iid,
			"item.trophy_hover",
			iid,
			"Trophy cabinet item hover (name tip)"
		)
		if cabin.has_method("hide_hover_tag"):
			cabin.hide_hover_tag()
		## Click: parchment tag with ability (cabinet surface) — journal is also Wave 2.
		var anchor: Vector2 = board.slot_global_center(iid) if board.has_method("slot_global_center") else Vector2(900, 420)
		if board.has_method("show_item_tag"):
			board.show_item_tag(iid, anchor)
			for _t in 12:
				await process_frame
			_silence_nib(true)
			_focus(iid, "item")
			await _capture_frame(
				"item_%s_08b_trophy_click.png" % iid,
				"item.trophy_click",
				iid,
				"Trophy cabinet item click → parchment ability tag"
			)
			if board.has_method("hide_item_tag"):
				board.hide_item_tag()
		else:
			await _open_journal_entry(cabin, iid)
			_silence_nib(true)
			_focus(iid, "item")
			await _capture_frame(
				"item_%s_08b_trophy_click.png" % iid,
				"item.trophy_click",
				iid,
				"Trophy cabinet item click → Grandpa's Journal entry"
			)
			_force_journal_idle(cabin)
	_leave_cabin()


func _shoot_item_unlock() -> void:
	_leave_cabin()
	_silence_nib()
	for iid in ITEM_IDS:
		if not await _open_will_reveal(iid, "goblin"):
			_skip("item.%s.unlock_reveal" % iid, "will reveal play failed")
			continue
		await _advance_will_until_kind("item")
		_silence_nib()
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_09_unlock_reveal.png" % iid,
			"item.unlock_reveal",
			iid,
			"Unlock reveal item card (Will reveal)"
		)
		_close_will_reveal()


func _shoot_item_log_hover() -> void:
	if not await _stage_fight(ITEM_IDS, ["goblin", "bandit"], "goblin"):
		_skip("item.*.log_hover", "restage failed")
		return
	main._log_open = true
	if main.log_btn:
		main.log_btn.visible = true
		main.log_btn.text = main._log_btn_text(true)
	main._place_log_overlay()
	if main.log_label:
		main.log_label.visible = true
	for iid in ITEM_IDS:
		var it: Dictionary = _item_in_hand(iid)
		if it.is_empty():
			_skip("item.%s.log_hover" % iid, "not in hand")
			continue
		main._log_begin_item(it, false)
		for _f in 8:
			await process_frame
		var hint: String = ""
		if main.has_method("_log_hint_of"):
			hint = main._log_hint_of(it)
			if hint == "":
				hint = main._log_hint_of(main.items_by_id.get(iid, {}))
		main.set_process(false)
		if main.log_label and main.log_label.has_method("_on_hint"):
			main.log_label._on_hint(main.log_label, hint, {"item_uid": int(it.get("uid", -1)), "card_id": iid})
		for _h in 14:
			await process_frame
		_silence_nib(true)
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_10_log_hover.png" % iid,
			"item.log_hover",
			iid,
			"Combat log item name + hover tooltip (log_hint)"
		)
		main.set_process(true)
		if main.log_label and main.log_label.has_method("end_proc"):
			main.log_label.end_proc()


func _shoot_monster_surfaces() -> void:
	if not await _stage_fight(["shield", "net"], ["fairweather", "skeleton", "dragon", "goblin", "bandit", "ogre"], "fairweather"):
		_skip_all_monsters("fight staging failed")
		return

	## (1) wheel slice
	for mid in MONSTER_IDS:
		_face_monster(mid)
		_silence_nib()
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_01_wheel_slice.png" % mid,
			"monster.wheel_slice",
			mid,
			"Wheel slice label / facing callout"
		)

	## (2) wheel hover
	for mid in MONSTER_IDS:
		_face_monster(mid)
		if main.has_method("_fill_inspect_from_slice"):
			main._fill_inspect_from_slice(main.facing_index)
		for _f in 12:
			await process_frame
		_silence_nib()
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_02_wheel_hover.png" % mid,
			"monster.wheel_hover",
			mid,
			"Wheel hover inspect plate"
		)
		if main.fly_tip:
			main.fly_tip.hide_plate()

	## (3) wheel Shift — reminder must differ from ability (Fairweather/Skeleton).
	## Main._process clears show_shift unless Explain is held; pause Main process so
	## qa_force_shift / show_shift survive until the frame is saved (audit-only).
	main.set_meta("qa_force_shift", true)
	main._shift_held = true
	main.set_process(false)
	if main.wheel_view:
		main.wheel_view.show_shift = true
	## Ensure live seats carry catalog reminder (Shift Whisper source).
	for s in main.wheel:
		var cid := str(s.get("card_id", ""))
		if main.monsters_by_id.has(cid):
			var rem := str(main.monsters_by_id[cid].get("reminder", "")).strip_edges()
			if rem != "":
				s["reminder"] = rem
	if main.wheel_view:
		main.wheel_view.queue_redraw()
	for _rs in 6:
		await process_frame
	for mid in MONSTER_IDS:
		_face_monster(mid)
		if main.has_method("_fill_inspect_from_slice"):
			main._fill_inspect_from_slice(main.facing_index)
		main._shift_held = true
		if main.wheel_view:
			main.wheel_view.show_shift = true
			main.wheel_view.queue_redraw()
		if main.has_method("_refresh_monster_plates"):
			main._refresh_monster_plates()
		for _f in 10:
			await process_frame
		_silence_nib(true)
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_03_wheel_hover_shift.png" % mid,
			"monster.wheel_hover_shift",
			mid,
			"Wheel hover + Shift (reminder replaces call name on slice)"
		)
		if main.fly_tip:
			main.fly_tip.hide_plate()
	main.set_meta("qa_force_shift", false)
	main._shift_held = false
	if main.wheel_view:
		main.wheel_view.show_shift = false
	main.set_process(true)

	## (6) Boss preview — still in fight
	await _shoot_boss_preview()

	## (9) combat log hover — still in fight
	await _shoot_monster_log_hover()

	## (8) unlock reveal
	await _shoot_monster_unlock()

	## (7) postcard (no Nib)
	await _shoot_monster_postcard()

	## (10) journal
	await _shoot_monster_journal()

	## (11) trophy hover/click for monsters
	await _shoot_monster_trophy()

	## (4)/(5) rest-room + soup Boss/Elite picker last (rest chrome)
	await _shoot_monster_rest_and_soup()
	_leave_rest()

	## Drop held map — no ability text on that surface.
	_skip("monster.*.held_map", "held map shows no ability text; dropped per retake brief")


func _face_monster(mid: String) -> void:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == mid:
			main.facing_index = i
			if main.wheel_view and main.wheel_view.has_method("snap_to_index"):
				main.wheel_view.snap_to_index(i)
			main._refresh_face()
			main._refresh()
			return


func _enter_rest_room(defeated: Array) -> bool:
	_leave_cabin()
	main.phase = "rest"
	main.in_delve = true
	main.play_field.visible = false
	if main.wheel_view:
		main.wheel_view.visible = false
	if main.hotbar_box:
		main.hotbar_box.visible = false
	if typeof(main._outing) != TYPE_DICTIONARY:
		main._outing = {}
	main._outing["open"] = true
	main._outing["defeated_boss_ids"] = defeated.duplicate()
	if main.has_method("_reset_soup_for_rest"):
		main._reset_soup_for_rest()
	if main.rope_exit == null:
		return false
	main.rope_exit.visible = true
	if main.rope_exit.has_method("show_exit"):
		main.rope_exit.show_exit()
	elif main.rope_exit.has_method("open"):
		main.rope_exit.open()
	## Force mounts even if outing helpers disagree.
	var rows: Array = []
	for mid in defeated:
		var brief: Dictionary = main._monster_brief(str(mid))
		if not brief.is_empty():
			rows.append(brief)
	if main.rope_exit.has_method("set_defeated_boss_trophies"):
		main.rope_exit.set_defeated_boss_trophies(rows)
	main._refresh()
	_silence_nib()
	for _f in 16:
		await process_frame
	return true


func _shoot_monster_rest_and_soup() -> void:
	## Rest-room: real defeated mounts + Main rest_mount hover plate (keep fly_tip).
	if not await _enter_rest_room(["dragon", "fairweather", "skeleton"]):
		_skip("monster.*.rest_card", "rope_exit missing")
	else:
		var trophies = null
		if main.rope_exit.get("_defeated_trophies") != null:
			trophies = main.rope_exit._defeated_trophies
		for mid in MONSTER_IDS:
			var row: Dictionary = main._monster_brief(mid)
			var host: Control = null
			if trophies != null:
				host = trophies.get_node_or_null("Trophy_%s" % mid) as Control
				if host == null:
					for c in trophies.get_children():
						if c is Control and str(c.get_meta("boss_id", "")) == mid:
							host = c
							break
			if host == null:
				host = Control.new()
				host.name = "AuditRestHost_%s" % mid
				host.size = Vector2(64, 80)
				host.position = Vector2(180 + MONSTER_IDS.find(mid) * 72, 160)
				if trophies != null:
					trophies.add_child(host)
					trophies.visible = true
				else:
					main.rope_exit.add_child(host)
				host.set_meta("audit_temp_host", true)
				host.set_meta("boss_id", mid)
			## Pause Main process so _reconcile_hover_inspect cannot close the tip.
			main.set_process(false)
			var seat: Dictionary = main._make_monster(mid)
			var rule: Dictionary = main._monster_rule(seat)
			var look: Dictionary = main._monster_plate_look(seat, rule) if main.has_method("_monster_plate_look") else {}
			look["rest_mount"] = true
			look["fill"] = Color("2a1a10")
			look["metal"] = Color("c9a45c")
			main._fly_card = host
			main._inspect_pinned = true
			if main.has_method("_on_rest_defeated_boss_hovered"):
				main._on_rest_defeated_boss_hovered(row, host)
			if main.fly_tip == null or not main.fly_tip.visible:
				main.fly_tip.show_rule(
					str(rule.get("title", seat.get("name", mid))),
					str(rule.get("value", "")),
					str(rule.get("equation", "")),
					str(rule.get("speech", seat.get("ability", ""))),
					str(rule.get("warn", "")),
					main.art.monster_still(mid) if main.art else null,
					"monster",
					mid,
					look
				)
				if main.has_method("_place_fly"):
					main._place_fly(host)
			main.fly_tip.visible = true
			main.fly_tip.z_index = 240
			main.fly_tip.top_level = true
			## Park the plate on-screen even if place_fly put it off the rest chrome.
			var tip_sz: Vector2 = main.fly_tip.size
			if tip_sz.x < 8.0:
				tip_sz = Vector2(320, 220)
			main.fly_tip.global_position = Vector2(420, 180)
			for _k in 10:
				await process_frame
			_silence_nib(true)
			_focus(mid, "monster")
			await _capture_frame(
				"monster_%s_04_rest_card.png" % mid,
				"monster.rest_card",
				mid,
				"Rest-room monster mount hover plate"
			)
			main._inspect_pinned = false
			if main.has_method("_on_rest_defeated_boss_unhovered"):
				main._on_rest_defeated_boss_unhovered()
			elif main.fly_tip:
				main.fly_tip.hide_plate()
			main.set_process(true)
			if host != null and bool(host.get_meta("audit_temp_host", false)):
				host.queue_free()

	## Real Boss/Elite soup picker with RestMount monster cards.
	if main.rope_exit == null:
		_skip("monster.*.soup_picker", "rope_exit missing")
		return
	main.rope_exit.visible = true
	var pot = main.rope_exit.soup if main.rope_exit else null
	if pot == null or not pot.has_method("pick_downgrade"):
		_skip("monster.*.soup_picker", "soup pick_downgrade missing")
		return
	var death: Dictionary = main._monster_brief("dragon")
	var fair: Dictionary = main._monster_brief("fairweather")
	var skel: Dictionary = main._monster_brief("skeleton")
	var ogre: Dictionary = main._monster_brief("ogre")
	## Fire-and-forget pick so we can shoot while tiles are up.
	var runner := func() -> void:
		await pot.pick_downgrade(0, [{"from": death, "to": [fair, skel, ogre]}], main.hotbar)
	runner.call()
	for _i in 90:
		await process_frame
		if pot._trees != null and pot._trees.visible and pot._trees.get_child_count() > 0:
			break
	_silence_nib(true)
	## One soup picker frame covering Fairweather + Skeleton + Dragon source.
	_focus("fairweather", "monster")
	await _capture_frame(
		"monster_fairweather_05_soup_picker.png",
		"monster.soup_picker",
		"fairweather",
		"Soup Boss/Elite picker (RestMount tiles)"
	)
	_focus("skeleton", "monster")
	await _capture_frame(
		"monster_skeleton_05_soup_picker.png",
		"monster.soup_picker",
		"skeleton",
		"Soup Boss/Elite picker (RestMount tiles)"
	)
	_focus("dragon", "monster")
	await _capture_frame(
		"monster_dragon_05_soup_picker.png",
		"monster.soup_picker",
		"dragon",
		"Soup Boss/Elite picker (source Boss tile)"
	)
	if pot.has_method("cancel"):
		pot.cancel()
	for _c in 8:
		await process_frame


func _shoot_boss_preview() -> void:
	if not await _stage_fight(["shield"], ["dragon", "fairweather", "skeleton", "goblin"], "dragon"):
		_skip("monster.*.boss_preview", "restage failed")
		return
	_face_monster("dragon")
	if main.has_method("_fill_inspect_from_slice"):
		main._fill_inspect_from_slice(main.facing_index)
	for _f in 12:
		await process_frame
	_silence_nib()
	_focus("dragon", "monster")
	await _capture_frame(
		"monster_dragon_06_boss_preview.png",
		"monster.boss_preview",
		"dragon",
		"Boss preview (Dragon faced + inspect)"
	)
	## Non-bosses: facing preview for field parity.
	for mid in ["fairweather", "skeleton"]:
		_face_monster(mid)
		if main.has_method("_fill_inspect_from_slice"):
			main._fill_inspect_from_slice(main.facing_index)
		for _g in 8:
			await process_frame
		_silence_nib()
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_06_boss_preview.png" % mid,
			"monster.boss_preview",
			mid,
			"Facing preview plate (not a Boss; field parity)"
		)


func _shoot_monster_postcard() -> void:
	_leave_cabin()
	_silence_nib()
	var Postcard = load("res://scripts/ui/postcard_card.gd")
	if Postcard == null:
		_skip("monster.*.postcard", "postcard_card missing")
		return
	var card: Control = Postcard.new()
	main.add_child(card)
	if card.has_method("setup"):
		card.setup()
	var rec := {
		"bosses": ["dragon"],
		"beaten": ["fairweather", "skeleton", "dragon"],
		"items_home": [],
		"score": 12,
		"bests": [],
	}
	if card.has_method("open_postcard"):
		card.open_postcard(rec)
	else:
		_skip("monster.*.postcard", "open_postcard missing")
		card.queue_free()
		return
	card.visible = true
	_silence_nib()
	for _f in 16:
		await process_frame
	_silence_nib()
	_focus("dragon", "monster")
	await _capture_frame(
		"monster_dragon_07_postcard.png",
		"monster.postcard",
		"dragon",
		"Outing postcard (names/list; ability usually absent)"
	)
	for mid in ["fairweather", "skeleton"]:
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_07_postcard.png" % mid,
			"monster.postcard",
			mid,
			"Same postcard frame"
		)
	card.queue_free()


func _shoot_monster_unlock() -> void:
	for mid in MONSTER_IDS:
		if not await _open_will_reveal("shield", mid):
			_skip("monster.%s.unlock_reveal" % mid, "will reveal play failed")
			continue
		await _advance_will_until_kind("monster")
		_silence_nib()
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_08_unlock_reveal.png" % mid,
			"monster.unlock_reveal",
			mid,
			"Unlock reveal monster card"
		)
		_close_will_reveal()


func _will_cards_for(item_id: String, monster_id: String) -> Array:
	var cards: Array = []
	var icard: Dictionary = main.items_by_id.get(item_id, {})
	if not icard.is_empty():
		cards.append({
			"kind": "item",
			"id": item_id,
			"name": str(icard.get("name", item_id)),
			"line": str(icard.get("ability", "")),
			"tex": main.tex_by_item.get(item_id, null),
			"rank": int(icard.get("tier", 1)),
			"call": str(icard.get("call_name", "")).strip_edges(),
			"node": main._will_item_card(item_id) if main.has_method("_will_item_card") else null,
		})
	if main.has_method("_monster_brief"):
		var b: Dictionary = main._monster_brief(monster_id)
		if not b.is_empty():
			b["line"] = str(main.monsters_by_id[monster_id].get("ability", b.get("line", ""))).trim_prefix("---")
			b["kind"] = "monster"
			b["call"] = str(main.monsters_by_id[monster_id].get("call_name", "")).strip_edges()
			if main.art != null and main.art.has_method("monster_portrait_frames"):
				b["frames"] = main.art.monster_portrait_frames(monster_id)
			cards.append(b)
	return cards


func _open_will_reveal(item_id: String, mon_id: String) -> bool:
	var rich: Array = _will_cards_for(item_id, mon_id)
	if rich.is_empty():
		return false
	if main.will_card == null:
		var WillScr = load("res://scripts/ui/will_reveal_card.gd")
		if WillScr == null:
			return false
		main.will_card = WillScr.new()
		main.add_child(main.will_card)
	var wc = main.will_card
	wc.sfx_node = main.sfx
	if wc.has_method("close_card"):
		wc.close_card()
	for _f in 4:
		await process_frame
	main.set_meta("qa_instant", true)
	var runner := func() -> void:
		await wc.play(rich, {}, "audit", Callable(), {"n": 1, "total": 1, "left": -1, "area": "", "stirring": []})
	runner.call()
	for _g in 120:
		await process_frame
		if wc.visible:
			break
	if wc.has_method("skip_to"):
		wc.skip_to(2)
	elif wc.has_method("_snap_all"):
		wc._snap_all()
	for _h in 20:
		await process_frame
	_silence_nib()
	return wc.visible


func _advance_will_until_kind(kind: String) -> void:
	var wc = main.will_card
	if wc == null:
		return
	if wc.has_method("skip_to"):
		wc.skip_to(1 if kind == "item" else 2)
	for _f in 12:
		await process_frame
	_silence_nib()


func _close_will_reveal() -> void:
	var wc = main.will_card
	if wc != null and wc.has_method("close_card"):
		wc.close_card()
	for _f in 8:
		await process_frame


func _shoot_monster_log_hover() -> void:
	if not await _stage_fight(["shield"], ["fairweather", "skeleton", "dragon", "goblin"], "fairweather"):
		_skip("monster.*.log_hover", "restage failed")
		return
	main._log_open = true
	if main.log_label:
		main.log_label.visible = true
	main._place_log_overlay()
	for mid in MONSTER_IDS:
		_face_monster(mid)
		main._log_begin_monster(main.facing_index)
		for _f in 8:
			await process_frame
		var s: Dictionary = main.wheel[main.facing_index]
		var hint: String = main._log_hint_of(s)
		if hint == "":
			hint = main._log_hint_of(main.monsters_by_id.get(mid, {}))
		main.set_process(false)
		if main.log_label and main.log_label.has_method("_on_hint"):
			main.log_label._on_hint(main.log_label, hint, {"wheel": main.facing_index, "card_id": mid})
		for _h in 14:
			await process_frame
		_silence_nib(true)
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_09_log_hover.png" % mid,
			"monster.log_hover",
			mid,
			"Combat log Call-name hover (log_hint tooltip)"
		)
		main.set_process(true)
		if main.log_label and main.log_label.has_method("end_proc"):
			main.log_label.end_proc()


func _shoot_monster_journal() -> void:
	var cabin = main.home_cabin
	if cabin == null or not cabin.has_method("_open_journal_for_card"):
		_skip("monster.*.journal", "journal missing")
		return
	if not await _open_cabin_hall():
		_skip("monster.*.journal", "cabin open failed")
		return
	for mid in MONSTER_IDS:
		cabin.met_monsters[mid] = true
		await _open_journal_entry(cabin, mid)
		_silence_nib(true)
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_10_journal.png" % mid,
			"monster.journal",
			mid,
			"Grandpa's Journal monster entry"
		)
		_force_journal_idle(cabin)
	_leave_cabin()


func _shoot_monster_trophy() -> void:
	## Hall boss mounts for Dragon when present; journal click for ability text on all.
	var cabin = main.home_cabin
	if cabin == null:
		_skip("monster.*.trophy", "cabin missing")
		return
	if not await _open_cabin_hall():
		_skip("monster.*.trophy", "cabin open failed")
		return
	var board = cabin._trophy_board
	for mid in MONSTER_IDS:
		cabin.met_monsters[mid] = true
		var mount: Control = null
		if board != null:
			for face_n in board.get("_face_nodes") if board.get("_face_nodes") != null else []:
				if face_n == null:
					continue
				var nodes: Dictionary = face_n.get("_boss_nodes") if face_n.get("_boss_nodes") != null else {}
				if nodes.has(mid):
					mount = nodes[mid]
					## Slide to that face so the mount is on-screen.
					var faces: Array = board.get("_face_nodes")
					var fi: int = faces.find(face_n)
					if fi >= 0 and board.has_method("slide_to"):
						board.slide_to(fi, true)
					break
		if mount != null and cabin.has_method("show_hover_tag"):
			cabin.show_hover_tag("", mount, {}, str(main.monsters_by_id.get(mid, {}).get("name", mid)))
			for _h in 10:
				await process_frame
			_silence_nib(true)
			_focus(mid, "monster")
			await _capture_frame(
				"monster_%s_11a_trophy_hover.png" % mid,
				"monster.trophy_hover",
				mid,
				"Trophy hall boss-mount hover (name tip)"
			)
			cabin.hide_hover_tag()
		else:
			## Minions have no hall boss mount — journal specimen is the hover surface.
			await _open_journal_entry(cabin, mid)
			_silence_nib(true)
			_focus(mid, "monster")
			await _capture_frame(
				"monster_%s_11a_trophy_hover.png" % mid,
				"monster.trophy_hover",
				mid,
				"No hall boss mount — journal specimen (hover/inspect path)"
			)
		## Click → Grandpa's Journal entry (ability).
		await _open_journal_entry(cabin, mid)
		_silence_nib(true)
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_11b_trophy_click.png" % mid,
			"monster.trophy_click",
			mid,
			"Trophy/crest click → Grandpa's Journal monster entry"
		)
		_force_journal_idle(cabin)
	_leave_cabin()


func _focus(card_id: String, kind: String) -> void:
	_focus_ids = PackedStringArray([card_id])
	_focus_kind = kind


func _capture_frame(filename: String, surface: String, card_id: String, how: String) -> void:
	## Keep fly tips / hover tags on hover, rest, log, and journal surfaces.
	var keep := surface.find("hover") >= 0 or surface.find("rest") >= 0 \
		or surface.find("journal") >= 0 or surface.find("trophy") >= 0 \
		or surface.find("log_") >= 0 or surface.find("soup") >= 0 or surface.find("draft") >= 0
	_silence_nib(keep)
	if not _frames_clean():
		## One more hard dismiss, then reject if still covered.
		_silence_nib(keep)
		for _r in 6:
			await process_frame
		if not _frames_clean():
			index["rejected"].append({"file": filename, "surface": surface, "why": "Nib/tutorial overlay still visible"})
			print("REJECT %s — overlay" % filename)
			overlay.set_labels([])
			return
	var attributed: Array = _attribute_visible(card_id, _focus_kind, surface)
	overlay.set_labels(attributed, "%s — %s" % [surface, card_id])
	for _f in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var tex: ViewportTexture = root.get_viewport().get_texture()
	if tex == null:
		_skip(surface, "viewport texture missing")
		return
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		_skip(surface, "empty image")
		return
	## Blank / near-black reject.
	if _image_is_blank(img):
		index["rejected"].append({"file": filename, "surface": surface, "why": "blank frame"})
		print("REJECT %s — blank" % filename)
		overlay.set_labels([])
		return
	var abs_path: String = ProjectSettings.globalize_path(OUT_DIR).path_join(filename)
	var err: Error = img.save_png(abs_path)
	if err != OK:
		_skip(surface, "save_png %s" % err)
		return
	img.save_png("%s/%s" % [ARTIFACTS, filename])
	var labels_out: Array = []
	for row in attributed:
		var rect: Rect2 = row.get("rect", Rect2())
		labels_out.append({
			"field": row.get("source_field", row.get("key", "?")),
			"friendly": row.get("friendly", ""),
			"color": "#%s" % Color(row.get("color", Color("888888"))).to_html(false),
			"text_shown": row.get("text", ""),
			"bbox": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
			"fallback": bool(row.get("fallback", false)),
			"node": row.get("node", ""),
		})
	index["frames"].append({
		"file": filename,
		"path": "design/visual/card-text-audit-2027-01-01/%s" % filename,
		"surface": surface,
		"subject": card_id,
		"card": card_id,
		"kind": _focus_kind,
		"how": how,
		"labels": labels_out,
	})
	print("SHOT %s labels=%d" % [filename, labels_out.size()])
	overlay.set_labels([])


func _image_is_blank(img: Image) -> bool:
	## Sample a grid; reject if nearly all near-black.
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w < 8 or h < 8:
		return true
	var lit := 0
	var samples := 0
	for y in range(0, h, maxi(1, h / 12)):
		for x in range(0, w, maxi(1, w / 16)):
			var c: Color = img.get_pixel(x, y)
			samples += 1
			if c.r + c.g + c.b > 0.18:
				lit += 1
	return samples > 0 and float(lit) / float(samples) < 0.04


func _attribute_visible(card_id: String, kind: String, surface: String = "") -> Array:
	var catalog: Dictionary = {}
	if kind == "item":
		catalog = main.items_by_id.get(card_id, {})
	else:
		catalog = main.monsters_by_id.get(card_id, {})
	var candidates: Array = _candidates_for(card_id, kind, catalog, surface)
	var raw: Array = []
	_walk_text(root, candidates, raw, surface, card_id, kind)
	_collect_keyword_tips(root, raw)
	var out: Array = []
	for row in raw:
		var key := str(row.get("key", "unknown"))
		if key == "unknown":
			continue
		## Drop Echo when it is just ability copied into special_text.
		if key == "special_text":
			var ability: String = _norm(str(catalog.get("ability", "")))
			if ability != "" and _norm(str(row.get("text", ""))) == ability:
				row["key"] = "ability"
				row["source_field"] = "ability"
				row["friendly"] = FIELDS["ability"]["friendly"]
				row["color"] = FIELDS["ability"]["color"]
				row["tag"] = FIELDS["ability"]["friendly"]
		out.append(row)
	## Picture Row only on hotbar surfaces.
	if kind == "item" and surface.begins_with("item.hotbar"):
		var hc: Control = _hot_card(card_id)
		if hc != null:
			var icon: Node = hc.find_child("Icon", true, false)
			var rect: Rect2 = hc.get_global_rect()
			if icon is Control:
				rect = (icon as Control).get_global_rect()
			out.append(_label_row("picture_row", "hotbar_icons", false, "(icon / keyword glyph plate)", rect, str(hc.name)))
	## Combat-log hover tip: log_hint text often lives on a KeywordStack under Main.
	if surface.find("log_hover") >= 0:
		var hint_s: String = str(catalog.get("log_hint", "")).strip_edges()
		if hint_s != "":
			var tip_hit := false
			for row in out:
				if str(row.get("key", "")) in ["log_hint", "keyword_tip"] and _text_matches(_plain(str(row.get("text", ""))), hint_s):
					tip_hit = true
					break
			if not tip_hit:
				## Prefer a visible tip control; else park a label rect near the log.
				var tip_rect := Rect2(Vector2(220, 420), Vector2(280, 48))
				for n in root.find_children("*", "Control", true, false):
					if n == overlay or not (n as Control).is_visible_in_tree():
						continue
					var nm := str(n.name).to_lower()
					if nm.find("kw") < 0 and nm.find("hint") < 0 and nm.find("tip") < 0:
						continue
					var plain := ""
					if n is RichTextLabel:
						plain = _plain((n as RichTextLabel).get_parsed_text() if n.has_method("get_parsed_text") else (n as RichTextLabel).text)
					elif n is Label:
						plain = _plain((n as Label).text)
					if plain != "" and (_text_matches(plain, hint_s) or plain.length() >= 8):
						tip_rect = (n as Control).get_global_rect()
						hint_s = plain if _text_matches(plain, hint_s) else hint_s
						break
				out.append(_label_row("log_hint", "log_hint", false, hint_s, tip_rect, "log_hover_tip"))
	## Wheel Shift Whisper is canvas-drawn on the slice call line (reminder replaces call).
	if kind == "monster" and surface.find("shift") >= 0 and main.wheel_view != null:
		var reminder: String = str(catalog.get("reminder", "")).strip_edges()
		var fb := false
		var src := "reminder"
		if reminder == "" or reminder == "---":
			reminder = str(catalog.get("ability", "")).strip_edges()
			fb = true
			src = "ability"
		if reminder != "":
			var face_rect := Rect2()
			## Prefer title-plate metrics while show_shift is on (call line = reminder).
			if main.wheel_view.has_method("_title_metrics") and main.wheel_view.has_method("_spoke"):
				var font: Font = main.wheel_view.get_theme_default_font()
				if font == null:
					font = ThemeDB.fallback_font
				var sp: Dictionary = main.wheel_view._spoke(main.facing_index)
				var s: Dictionary = main.wheel[main.facing_index] if main.facing_index < main.wheel.size() else {}
				var laid: Dictionary = main.wheel_view._title_metrics(font, sp, s, true, false, true)
				if not laid.is_empty() and laid.has("rect"):
					var local_r: Rect2 = laid.rect
					## Call/reminder sits in the lower half of the title capsule.
					var call_local := Rect2(
						Vector2(local_r.position.x, local_r.position.y + local_r.size.y * 0.45),
						Vector2(local_r.size.x, local_r.size.y * 0.55)
					)
					var xf: Transform2D = main.wheel_view.get_global_transform()
					var p0: Vector2 = xf * call_local.position
					var p1: Vector2 = xf * call_local.end
					face_rect = Rect2(p0, p1 - p0)
			if face_rect.size.x < 4.0 and main.wheel_view.has_method("callout_ability_rect"):
				face_rect = main.wheel_view.callout_ability_rect(main.facing_index)
			if face_rect.size.x < 4.0 and main.wheel_view.has_method("call_name_global_rect"):
				face_rect = main.wheel_view.call_name_global_rect(main.facing_index)
			if face_rect.size.x < 4.0:
				face_rect = Rect2(Vector2(700, 520), Vector2(220, 48))
			out.append(_label_row("reminder", src, fb, reminder, face_rect, "wheel_shift_draw"))
	return out


func _candidates_for(card_id: String, kind: String, catalog: Dictionary, surface: String) -> Array:
	var rows: Array = []
	var ability: String = str(catalog.get("ability", "")).strip_edges()
	var explainer: String = str(catalog.get("explainer", "")).strip_edges()
	var reminder: String = str(catalog.get("reminder", "")).strip_edges()
	var log_hint: String = str(catalog.get("log_hint", "")).strip_edges()
	var special: String = str(catalog.get("special_text", "")).strip_edges()
	var call_name: String = str(catalog.get("call_name", "")).strip_edges()
	var name_s: String = str(catalog.get("name", "")).strip_edges()
	if kind == "monster":
		for s in main.wheel:
			if str(s.get("card_id", "")) == card_id:
				if str(s.get("call_name", "")).strip_edges() != "":
					call_name = str(s.get("call_name", "")).strip_edges()
				if str(s.get("reminder", "")).strip_edges() != "":
					reminder = str(s.get("reminder", "")).strip_edges()
				## Live seat special_text is usually ability copy — only keep if different.
				var seat_special: String = str(s.get("special_text", "")).strip_edges()
				var seat_ability: String = str(s.get("ability", ability)).strip_edges()
				if seat_special != "" and seat_special != seat_ability:
					special = seat_special
				else:
					special = ""
				break
	else:
		## Items: special_text rarely used; ignore ability copies.
		if special != "" and special == ability:
			special = ""
	if ability != "":
		rows.append({"key": "ability", "text": ability, "fallback": false})
	if explainer != "" and explainer != ability:
		rows.append({"key": "explainer", "text": explainer, "fallback": false, "min_len": 8})
	if reminder != "" and reminder != ability:
		rows.append({"key": "reminder", "text": reminder, "fallback": false})
	if log_hint != "":
		rows.append({"key": "log_hint", "text": log_hint, "fallback": false})
	if special != "" and special != ability:
		rows.append({"key": "special_text", "text": special, "fallback": false})
	if call_name != "":
		rows.append({"key": "call_name", "text": call_name, "fallback": false})
	if name_s != "":
		rows.append({"key": "card_title", "text": name_s, "fallback": false})
	if kind == "item":
		## Draft long ability (explainer → ability) for soup/core draft surfaces.
		if surface.find("draft") >= 0:
			var long_s: String = explainer
			var long_fb := false
			if long_s == "" or long_s == "---":
				long_s = ability
				long_fb = true
			if long_s != "":
				rows.append({
					"key": "explainer" if not long_fb else "ability",
					"text": long_s,
					"fallback": long_fb,
					"via": "item_draft_long_ability",
				})
		var words: String = ITEM_WORDS.line(catalog)
		if words != "":
			rows.append({"key": "item_words", "text": words, "fallback": false, "via": "item_words"})
		## Live equation / Block numbers — grey Live Number, never Fine Print.
		var it: Dictionary = _item_in_hand(card_id)
		if it.is_empty() and main.has_method("_make_item"):
			it = main._make_item(card_id)
		if not it.is_empty() and main.has_method("_item_rule"):
			var rule: Dictionary = main._item_rule(it)
			var eq: String = _plain(str(rule.get("equation", "")))
			var val: String = _plain(str(rule.get("value", "")))
			if eq != "":
				rows.append({"key": "live_number", "text": eq, "fallback": false, "via": "item_rule.equation"})
			if val != "" and val != ability and val != explainer:
				rows.append({"key": "live_number", "text": val, "fallback": false, "via": "item_rule.value"})
	if typeof(main.lore) == TYPE_DICTIONARY:
		var bucket: String = "items" if kind == "item" else "monsters"
		var entry: Dictionary = main.lore.get(bucket, {}).get(card_id, {})
		if typeof(entry) == TYPE_DICTIONARY:
			var j: String = str(entry.get("journal", "")).strip_edges()
			if j != "" and j.length() >= 12:
				rows.append({"key": "journal_tale", "text": j, "fallback": false, "exact_only": true})
	for kw in KeywordDefs.ids():
		var def_s: String = str(KeywordDefs.def_of(str(kw))).strip_edges()
		if def_s != "" and def_s.length() >= 12:
			rows.append({"key": "keyword_tip", "text": def_s, "fallback": false, "via": "kw:%s" % kw, "exact_only": true})
	rows.sort_custom(func(a, b): return str(a.get("text", "")).length() > str(b.get("text", "")).length())
	return rows


func _walk_text(n: Node, candidates: Array, out: Array, surface: String, card_id: String, kind: String) -> void:
	if n == overlay or (n is CanvasLayer and str(n.name) == "CardTextAuditOverlay"):
		return
	if n is Label or n is RichTextLabel or n is Button:
		var c: Control = n
		if c.is_visible_in_tree():
			var plain: String = _norm(_plain(_control_text(c)))
			if plain != "" and plain.length() >= 2:
				var hit: Dictionary = _match_candidate(plain, candidates, c, surface)
				var rect: Rect2 = c.get_global_rect()
				if rect.size.x >= 4.0 and rect.size.y >= 4.0:
					## Never outline Nib dialogue / chrome unrelated to the subject.
					var path_s := str(c.get_path())
					if path_s.find("TutorialGuide") >= 0 or path_s.find("CabinDialog") >= 0:
						pass
					else:
						out.append(_label_row(
							str(hit.get("key", "unknown")),
							str(hit.get("source_field", hit.get("key", "?"))),
							bool(hit.get("fallback", false)),
							_plain(_control_text(c)),
							rect,
							str(c.name),
							str(hit.get("via", ""))
						))
	for child in n.get_children():
		_walk_text(child, candidates, out, surface, card_id, kind)


func _collect_keyword_tips(n: Node, out: Array) -> void:
	if n == null:
		return
	if n.get_script() == preload("res://scripts/keyword_tip.gd") and n is Control and (n as Control).visible:
		var body: RichTextLabel = n.find_child("Def", true, false) as RichTextLabel
		if body == null:
			for c in n.find_children("*", "RichTextLabel", true, false):
				body = c
				break
		var name_l: Label = n.find_child("Name", true, false) as Label
		if body:
			out.append(_label_row("keyword_tip", "keyword_defs", false, _plain(body.get_parsed_text() if body.has_method("get_parsed_text") else body.text), body.get_global_rect(), "KeywordTip.Def"))
		if name_l:
			out.append(_label_row("keyword_tip", "keyword_defs.name", false, name_l.text, name_l.get_global_rect(), "KeywordTip.Name"))
	for child in n.get_children():
		_collect_keyword_tips(child, out)


func _match_candidate(plain: String, candidates: Array, node: Control, surface: String = "") -> Dictionary:
	var nname: String = str(node.name)
	if nname == "NewPlayerWords":
		return {"key": "item_words", "source_field": "item_words", "fallback": false, "via": "node:NewPlayerWords"}
	## Live Block / Attack numbers — grey, never Fine Print. Only when a live candidate matches.
	if _looks_like_live_number(plain):
		for cand in candidates:
			if str(cand.get("key", "")) == "live_number" and _text_matches(plain, str(cand.get("text", ""))):
				return {"key": "live_number", "source_field": "live_value", "fallback": false, "via": "live_number"}
		## Bare page numbers / random digits are not live values — leave unknown (dropped).
		return {"key": "unknown", "source_field": "?", "fallback": false}
	var prefer_fine: bool = surface.find("draft_soup") >= 0 or surface.find("draft_core") >= 0
	if nname in ["InspectBody", "Body", "AbilityBody", "Ability", "AbilityText", "ItemBody"] or prefer_fine:
		for cand in candidates:
			var ck: String = str(cand.get("key", ""))
			if prefer_fine and ck == "explainer" and _text_matches(plain, str(cand.get("text", ""))):
				return {
					"key": "explainer",
					"source_field": "explainer" if not bool(cand.get("fallback", false)) else "ability",
					"fallback": bool(cand.get("fallback", false)),
					"via": "draft_long_ability",
				}
			if ck in ["ability", "explainer", "special_text", "journal_tale"] and _text_matches(plain, str(cand.get("text", ""))):
				if prefer_fine and ck == "ability":
					for cand2 in candidates:
						if str(cand2.get("key", "")) == "explainer" and _text_matches(plain, str(cand2.get("text", ""))):
							return {
								"key": "explainer",
								"source_field": "explainer",
								"fallback": bool(cand2.get("fallback", false)),
								"via": "draft_long_ability",
							}
				## Prefer ability over special_text when both match.
				if ck == "special_text":
					continue
				return {
					"key": cand.get("key"),
					"source_field": cand.get("key"),
					"fallback": bool(cand.get("fallback", false)),
					"via": str(cand.get("via", "node:%s" % nname)),
				}
	if nname in ["InspectAbility", "CallName", "AbilityChip", "Call", "Title"]:
		for cand in candidates:
			if str(cand.get("key", "")) in ["call_name", "reminder", "card_title"] and _text_matches(plain, str(cand.get("text", ""))):
				return {
					"key": cand.get("key"),
					"source_field": cand.get("key"),
					"fallback": bool(cand.get("fallback", false)),
					"via": "node:%s" % nname,
				}
	for cand in candidates:
		var raw_t: String = str(cand.get("text", ""))
		var ck2: String = str(cand.get("key", ""))
		## Never let a short Fine Print like "(Block 4)" claim a live "Block 4" / "4".
		if ck2 == "explainer" and (_looks_like_live_number(plain) or plain.length() <= 12):
			## Require nearly full explainer body.
			if not (_norm(plain) == _norm(raw_t) or (plain.length() >= 16 and _text_matches(plain, raw_t))):
				continue
		if bool(cand.get("exact_only", false)):
			if _norm(plain) == _norm(raw_t):
				return {
					"key": cand.get("key"),
					"source_field": cand.get("key"),
					"fallback": bool(cand.get("fallback", false)),
					"via": str(cand.get("via", "")),
				}
			continue
		if _text_matches(plain, raw_t):
			## Prefer ability over special_text.
			if ck2 == "special_text":
				continue
			return {
				"key": cand.get("key"),
				"source_field": cand.get("key"),
				"fallback": bool(cand.get("fallback", false)),
				"via": str(cand.get("via", "")),
			}
	return {"key": "unknown", "source_field": "?", "fallback": false}


func _looks_like_live_number(plain: String) -> bool:
	var p := plain.strip_edges().to_lower()
	## Bare integers alone are too noisy (journal page counts, scores).
	if p.is_valid_int():
		return false
	var compact := _norm(p)
	if compact.begins_with("block") and compact.length() <= 14:
		return true
	if compact.begins_with("attack") and compact.length() <= 14:
		return true
	if compact.begins_with("atk") and compact.length() <= 10:
		return true
	return false


func _text_matches(a: String, b: String) -> bool:
	var pa := _norm(a)
	var pb := _norm(b)
	if pa == "" or pb == "":
		return false
	if pa == pb:
		return true
	if pa.length() >= 14 and pb.find(pa) >= 0:
		return true
	if pb.length() >= 14 and pa.find(pb) >= 0:
		return true
	if pa.length() >= 12 and pb.length() >= 12 and (pa.begins_with(pb.substr(0, 12)) or pb.begins_with(pa.substr(0, 12))):
		return true
	return false


func _norm(s: String) -> String:
	var t := _plain(s).to_lower()
	var out := ""
	for i in t.length():
		var ch: String = t[i]
		if ch >= "a" and ch <= "z":
			out += ch
		elif ch >= "0" and ch <= "9":
			out += ch
		elif ch == " ":
			if out != "" and not out.ends_with(" "):
				out += " "
	return out.strip_edges()


func _control_text(c: Control) -> String:
	if c is RichTextLabel:
		var rtl: RichTextLabel = c
		if rtl.has_method("get_parsed_text"):
			return str(rtl.get_parsed_text())
		return str(rtl.text)
	if c is Label:
		return str((c as Label).text)
	if c is Button:
		return str((c as Button).text)
	return ""


func _plain(s: String) -> String:
	var t := s.strip_edges()
	var out := ""
	var i := 0
	while i < t.length():
		if t[i] == "[":
			var close := t.find("]", i)
			if close < 0:
				out += t.substr(i)
				break
			i = close + 1
			continue
		out += t[i]
		i += 1
	return out.strip_edges()


func _label_row(key: String, source_field: String, fallback: bool, text: String, rect: Rect2, node_name: String, via: String = "") -> Dictionary:
	var meta: Dictionary = FIELDS.get(key, FIELDS["unknown"])
	var friendly: String = str(meta.get("friendly", "?"))
	if fallback:
		friendly = "%s (fallback)" % friendly
	return {
		"friendly": friendly,
		"source_field": source_field if not fallback else "%s+fallback" % source_field,
		"fallback": fallback,
		"text": text,
		"rect": rect,
		"color": meta.get("color", Color("888888")),
		"dashed": bool(meta.get("dashed", false)),
		"tag": friendly,
		"node": node_name,
		"via": via,
		"key": key,
	}


func _skip(surface: String, why: String) -> void:
	index["skipped"].append({"surface": surface, "why": why})
	print("SKIP %s — %s" % [surface, why])


func _skip_all_items(why: String) -> void:
	for iid in ITEM_IDS:
		for s in [
			"hotbar_default", "hotbar_starter_words", "hotbar_shift", "hotbar_hover",
			"draft_core", "draft_soup", "journal", "trophy_hover", "trophy_click", "unlock_reveal", "log_hover"
		]:
			_skip("item.%s.%s" % [iid, s], why)


func _skip_all_monsters(why: String) -> void:
	for mid in MONSTER_IDS:
		for s in [
			"wheel_slice", "wheel_hover", "wheel_hover_shift", "rest_card", "soup_picker",
			"boss_preview", "postcard", "unlock_reveal", "log_hover", "journal", "trophy_hover", "trophy_click", "held_map"
		]:
			_skip("monster.%s.%s" % [mid, s], why)


func _write_index() -> void:
	var path: String = ProjectSettings.globalize_path(OUT_DIR).path_join("index.json")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("could not write index.json")
		return
	f.store_string(JSON.stringify(index, "\t"))
	f.close()
	print("WROTE %s" % path)


func _write_summary() -> void:
	var by_surface: Dictionary = {}
	for fr in index["frames"]:
		var surf: String = str(fr.get("surface", ""))
		var fields: Dictionary = by_surface.get(surf, {})
		for lab in fr.get("labels", []):
			fields[str(lab.get("friendly", lab.get("field", "?")))] = true
		by_surface[surf] = fields
	var lines: PackedStringArray = PackedStringArray()
	lines.append("# Surface × field summary (retake)")
	lines.append("")
	lines.append("| Surface | Fields seen on frames |")
	lines.append("|---|---|")
	var keys: Array = by_surface.keys()
	keys.sort()
	for surf in keys:
		var flds: Array = by_surface[surf].keys()
		flds.sort()
		lines.append("| `%s` | %s |" % [surf, ", ".join(PackedStringArray(flds))])
	lines.append("")
	lines.append("## Skipped")
	lines.append("")
	if index["skipped"].is_empty():
		lines.append("- (none)")
	else:
		for s in index["skipped"]:
			lines.append("- `%s` — %s" % [s.get("surface", ""), s.get("why", "")])
	lines.append("")
	lines.append("## Rejected")
	lines.append("")
	if index["rejected"].is_empty():
		lines.append("- (none)")
	else:
		for s in index["rejected"]:
			lines.append("- `%s` — %s" % [s.get("file", ""), s.get("why", "")])
	var path: String = ProjectSettings.globalize_path(OUT_DIR).path_join("SUMMARY.md")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string("\n".join(lines) + "\n")
		f.close()
