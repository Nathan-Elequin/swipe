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

## Friendly field names + colors (exact palette from the audit brief).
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
	"live_math": {"friendly": "The Live Math", "color": Color("FF6A6A"), "source": "item_rule.equation"},
	"card_title": {"friendly": "The Card Title", "color": Color("F0E6D8"), "source": "name"},
	"journal_tale": {"friendly": "The Journal Tale", "color": Color("C4A574"), "source": "lore.journal"},
	"warn_line": {"friendly": "The Warning", "color": Color("FF4444"), "source": "hardcoded_warn"},
	"stat_pips": {"friendly": "The Stat Pips", "color": Color("A0C4FF"), "source": "hp_atk_live"},
	"unknown": {"friendly": "?", "color": Color("888888"), "source": "?"},
}

const ITEM_IDS := ["chakram", "shield", "throwing_knife"]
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
}
var _focus_ids: PackedStringArray = PackedStringArray()
var _focus_kind: String = ""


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
	for _w in 40:
		await process_frame
	paused = false
	Engine.time_scale = 1.0
	Engine.max_fps = 60
	_hide_chrome()
	overlay = OVERLAY_SCR.new()
	root.add_child(overlay)
	overlay.setup()

	await _shoot_item_surfaces()
	await _shoot_monster_surfaces()
	_write_index()
	print("CARD_TEXT_AUDIT_FRAMES=%d SKIPPED=%d" % [index["frames"].size(), index["skipped"].size()])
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


func _hide_chrome() -> void:
	for n in ["PlaytestHub", "FeedbackLayer", "Coach", "Toast", "BuildStamp", "TitleScreen", "PlaytestIntro"]:
		var node: Node = main.get_node_or_null(n)
		if node is CanvasItem:
			(node as CanvasItem).visible = false
	if main.playtest_fab:
		main.playtest_fab.visible = false
	if main.playtest_voice:
		main.playtest_voice.visible = false
	if main.playtest_feedback:
		main.playtest_feedback.visible = false
	if main._copy_stamp:
		main._copy_stamp.visible = false
	if main.playtest_hub:
		main.playtest_hub.visible = false
	if main.has_method("_close_playtest_teaser"):
		main._close_playtest_teaser()


func _leave_cabin() -> void:
	var cabin = main.home_cabin
	if cabin == null:
		return
	if cabin._journal and cabin._journal.has_method("close"):
		cabin._journal.close()
	if main.fly_tip:
		main.fly_tip.hide_plate()
	cabin.visible = false
	## Ensure item hover is not blocked by `_cabin_up()`.
	if cabin.has_method("close_cabin"):
		cabin.close_cabin()
	main.play_field.visible = true


func _stage_fight(items: Array, monsters: Array, face: String) -> bool:
	_leave_cabin()
	_hide_chrome()
	var staged: String = str(main.qa_staging_fight(monsters, face, items, false))
	if not staged.begins_with("ok"):
		push_error("staging failed: " + staged)
		return false
	main.in_tutorial = false
	main.in_delve = true
	main.hp = 6
	main.blk = 2
	main.phase = "fighting"
	if main.sfx != null and main.sfx.has_method("set_item_words"):
		main.sfx.set_item_words("off")
	if main.home_cabin != null and "counters" in main.home_cabin:
		main.home_cabin.counters["delves"] = 99
	main._refresh()
	main._layout_play_field()
	if main.fly_tip:
		main.fly_tip.hide_plate()
	for _f in 8:
		await process_frame
	return true


func _hot_card(card_id: String) -> Control:
	if main.hotbar_box == null:
		return null
	for c in main.hotbar_box.get_children():
		if c is Control and str(c.get("uid")) != "" and "uid" in c:
			var it: Dictionary = main._find_item(int(c.uid))
			if str(it.get("card_id", "")) == card_id:
				return c
	## Fallback: order matches hotbar.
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
	for _f in 6:
		await process_frame


func _shoot_item_surfaces() -> void:
	## Shared fight with all three audit items + a quiet cast.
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

	## (2) hotbar with starter/helper words
	await _set_words_mode("on", 1)
	for iid in ITEM_IDS:
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_02_hotbar_starter_words.png" % iid,
			"item.hotbar_starter_words",
			iid,
			"Hotbar with The Starter Whisper on (Settings item words = on)"
		)

	## (3) hotbar holding Shift — current code clears formula; document live truth
	await _set_words_mode("off", 99)
	main.set_meta("qa_force_shift", true)
	main._shift_held = true
	if main.wheel_view:
		main.wheel_view.show_shift = true
	main._sync_hotbar_formulas()
	main._refresh()
	for _f in 6:
		await process_frame
	for iid in ITEM_IDS:
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_03_hotbar_shift.png" % iid,
			"item.hotbar_shift",
			iid,
			"Hotbar while Shift held (live: formula paint disabled on hotbar cards)"
		)
	main.set_meta("qa_force_shift", false)
	main._shift_held = false
	if main.wheel_view:
		main.wheel_view.show_shift = false

	## (4) hotbar hover card
	for iid in ITEM_IDS:
		_focus(iid, "item")
		var card: Control = _hot_card(iid)
		var it: Dictionary = _item_in_hand(iid)
		if card == null or it.is_empty():
			_skip("item.%s.hotbar_hover" % iid, "hotbar card missing")
			continue
		_leave_cabin()
		## Prefer the item fly tip; hide the facing monster stage plate for a clean read.
		if main.combat_stage:
			main.combat_stage.visible = false
		if main.has_method("_inspect_item"):
			main._inspect_item(it, true)
		else:
			main._on_item_hovered(it, card)
		for _h in 12:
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

	## (5) pick-two draft (core / draft gate)
	await _shoot_item_draft_gate()

	## (6) soup / delve draft pick-two (relic slab = Fine Print)
	await _shoot_item_soup_draft()

	## (7) Grandpa's Journal
	await _shoot_item_journal()

	## (8) trophy cabinet / shelf hover
	await _shoot_item_trophy()

	## (9) unlock reveal item
	await _shoot_item_unlock()

	## (10) combat log hover
	await _shoot_item_log_hover()

	## (11) rest-room soup hover (if distinct from draft)
	## covered with soup draft when available


func _shoot_item_draft_gate() -> void:
	_prep_draft_gate("shield", "goblin")
	for _f in 12:
		await process_frame
	for iid in ["chakram", "shield", "throwing_knife"]:
		if not main.items_by_id.has(iid):
			_skip("item.%s.draft_core" % iid, "missing catalog")
			continue
		main.pending_item = main._make_item(iid)
		main._stamp_pack(main.pending_item, 1, "draft")
		main._present_gate(2)
		for _g in 12:
			await process_frame
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_05_draft_core.png" % iid,
			"item.draft_core",
			iid,
			"Pick-two draft gate (core gameplay)"
		)
	if main.draft_gate:
		main.draft_gate.hide_gate()


func _prep_draft_gate(item_id: String, lure: String) -> void:
	main.qa_staging_fight(["goblin", "skeleton", "wizard", "bandit", "ogre", "hornet_swarm"], lure, [item_id], false)
	main.phase = "draft"
	main.draft_action = "ask"
	main.pending_monster = main._make_monster(lure)
	main._stamp_pack(main.pending_monster, 1, "draft")
	main.pending_item = main._make_item(item_id)
	main._stamp_pack(main.pending_item, 1, "draft")
	main._refresh()
	main._layout_play_field()
	main._present_gate(2)
	if main.draft_gate and main.wheel_view:
		main.draft_gate.dock(main.wheel_view)


func _shoot_item_soup_draft() -> void:
	## Relic-slab dress uses Fine Print via _item_draft_long_ability.
	if not await _stage_fight(["shield"], ["goblin", "bandit"], "goblin"):
		_skip("item.*.draft_soup", "restage failed")
		return
	main.phase = "draft"
	if not main.has_method("_spawn_item_card"):
		_skip("item.*.draft_soup", "_spawn_item_card missing")
		return
	for iid in ITEM_IDS:
		var it: Dictionary = main._make_item(iid)
		var card: Control = main._spawn_item_card(it, false)
		if card.get_parent() == null:
			main.add_child(card)
		main._dress_showcase_card(card, it, false, 1, true)
		card.visible = true
		card.z_index = 80
		card.global_position = Vector2(620, 180)
		for _f in 8:
			await process_frame
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_06_draft_soup.png" % iid,
			"item.draft_soup",
			iid,
			"Soup / pick-two relic slab (Long ability = Fine Print, ability fallback)"
		)
		card.queue_free()


func _shoot_item_journal() -> void:
	var cabin = main.home_cabin
	if cabin == null or not cabin.has_method("_open_journal_for_card"):
		_skip("item.*.journal", "home_cabin / journal missing")
		return
	## Put cabin up so journal can open.
	if cabin.has_method("open_cabin"):
		cabin.open_cabin(main.items_by_id, main.tex_by_item, 1, false, "win", [], [])
	cabin.visible = true
	main.play_field.visible = false
	for _f in 20:
		await process_frame
	for iid in ITEM_IDS:
		if cabin.has_method("_open_journal_for_card"):
			cabin._open_journal_for_card(iid)
		elif cabin._journal and cabin._journal.has_method("open_card"):
			cabin._journal.open_card(iid)
		for _g in 16:
			await process_frame
		## Also trigger cabin item hover tip if journal exposes a slot.
		if main.has_method("_on_cabin_item_hovered"):
			main._on_cabin_item_hovered(iid, null)
			for _h in 8:
				await process_frame
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_07_journal.png" % iid,
			"item.journal",
			iid,
			"Grandpa's Journal item entry (+ cabin hover tip when shown)"
		)
		if cabin._journal:
			cabin._journal.close()
		if main.fly_tip:
			main.fly_tip.hide_plate()
	_leave_cabin()


func _shoot_item_trophy() -> void:
	var cabin = main.home_cabin
	if cabin == null:
		_skip("item.*.trophy", "home_cabin missing")
		return
	cabin.visible = true
	main.play_field.visible = false
	if cabin.has_method("show_menu"):
		cabin.show_menu("main")
	for _f in 16:
		await process_frame
	## Hall / cabinet hover: drive cabin item hover for each id (same tip stack as shelf).
	var any := false
	for iid in ITEM_IDS:
		if not main.items_by_id.has(iid):
			continue
		main._on_cabin_item_hovered(iid, null)
		for _h in 10:
			await process_frame
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_08_trophy_hover.png" % iid,
			"item.trophy_hover",
			iid,
			"Trophy / cabinet item hover tip (cabin item hover path)"
		)
		any = true
		if main.fly_tip:
			main.fly_tip.hide_plate()
	if not any:
		_skip("item.*.trophy", "no hover tip reachable")
	_leave_cabin()


func _shoot_item_unlock() -> void:
	for iid in ITEM_IDS:
		if not await _open_will_reveal([{"kind": "item", "id": iid}, {"kind": "monster", "id": "goblin"}]):
			_skip("item.%s.unlock_reveal" % iid, "will reveal play failed")
			continue
		await _advance_will_until_kind("item")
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
		## Force the hint path the same way a hover would.
		if main.log_label and main.log_label.has_method("_on_hint"):
			var hint: String = main._log_hint_of(it)
			if hint == "":
				hint = main._log_hint_of(main.items_by_id.get(iid, {}))
			main.log_label._on_hint(main.log_label, hint, {"item_uid": int(it.get("uid", -1)), "card_id": iid})
		for _h in 10:
			await process_frame
		_focus(iid, "item")
		await _capture_frame(
			"item_%s_10_log_hover.png" % iid,
			"item.log_hover",
			iid,
			"Combat log name hover (log_hint → keyword tip stack)"
		)
		if main.log_label and main.log_label.has_method("end_proc"):
			main.log_label.end_proc()


func _shoot_monster_surfaces() -> void:
	if not await _stage_fight(["shield", "net"], ["fairweather", "skeleton", "dragon", "goblin", "bandit", "ogre"], "fairweather"):
		_skip_all_monsters("fight staging failed")
		return

	## (1) wheel slice label (facing callout / title plate)
	for mid in MONSTER_IDS:
		_face_monster(mid)
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_01_wheel_slice.png" % mid,
			"monster.wheel_slice",
			mid,
			"Wheel slice label / facing callout"
		)

	## (2) wheel hover card
	for mid in MONSTER_IDS:
		_face_monster(mid)
		var idx: int = main.facing_index
		if main.has_method("_fill_inspect_from_slice"):
			main._fill_inspect_from_slice(idx)
		for _f in 10:
			await process_frame
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_02_wheel_hover.png" % mid,
			"monster.wheel_hover",
			mid,
			"Wheel hover inspect plate"
		)
		if main.fly_tip:
			main.fly_tip.hide_plate()

	## (3) wheel hover holding Shift
	main.set_meta("qa_force_shift", true)
	main._shift_held = true
	if main.wheel_view:
		main.wheel_view.show_shift = true
	for mid in MONSTER_IDS:
		_face_monster(mid)
		if main.has_method("_fill_inspect_from_slice"):
			main._fill_inspect_from_slice(main.facing_index)
		main._refresh()
		for _f in 10:
			await process_frame
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_03_wheel_hover_shift.png" % mid,
			"monster.wheel_hover_shift",
			mid,
			"Wheel hover / slice with Shift (reminder replaces call name on plate)"
		)
		if main.fly_tip:
			main.fly_tip.hide_plate()
	main.set_meta("qa_force_shift", false)
	main._shift_held = false
	if main.wheel_view:
		main.wheel_view.show_shift = false

	## (4) rest-room monster card
	await _shoot_monster_rest()

	## (5) soup picker monster — often N/A (soup picks items); note if missing
	_skip("monster.*.soup_picker", "soup pot drafts items, not monster cards (no monster soup plate in live UI)")

	## (6) Boss preview
	await _shoot_boss_preview()

	## (7) postcard
	await _shoot_monster_postcard()

	## (8) unlock reveal monster
	await _shoot_monster_unlock()

	## (9) combat log hover
	await _shoot_monster_log_hover()

	## (10) journal monster
	await _shoot_monster_journal()

	## (11) held map / matchup
	await _shoot_monster_map_matchup()


func _face_monster(mid: String) -> void:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == mid:
			main.facing_index = i
			if main.wheel_view and main.wheel_view.has_method("snap_to_index"):
				main.wheel_view.snap_to_index(i)
			main._refresh_face()
			main._refresh()
			return


func _shoot_monster_rest() -> void:
	## Pose rest and hover a defeated-boss / rest mount if available.
	main.phase = "rest"
	main._refresh()
	for _f in 8:
		await process_frame
	for mid in MONSTER_IDS:
		var m: Dictionary = main.monsters_by_id.get(mid, {})
		if m.is_empty():
			_skip("monster.%s.rest_card" % mid, "missing")
			continue
		## Build a wheel seat dict and feed rest hover path when present.
		var seat: Dictionary = main._make_monster(mid)
		if main.has_method("_on_rest_defeated_boss_hovered") or main.has_method("_show_rest_monster_tip"):
			var host := Control.new()
			host.size = Vector2(120, 160)
			host.global_position = Vector2(700, 200)
			main.add_child(host)
			if main.has_method("_show_rest_monster_tip"):
				main._show_rest_monster_tip(seat, host, false)
			elif main.fly_tip:
				var rule: Dictionary = main._monster_rule(seat)
				main.fly_tip.show_rule(
					str(rule.get("title", "")),
					str(rule.get("value", "")),
					str(rule.get("equation", "")),
					str(rule.get("speech", "")),
					str(rule.get("warn", "")),
					main.art.monster_still(mid) if main.art else null,
					"monster",
					mid,
					main._monster_plate_look(seat, rule) if main.has_method("_monster_plate_look") else {"rest_mount": true, "call_chip": str(seat.get("call_name", ""))}
				)
			for _h in 10:
				await process_frame
			_focus(mid, "monster")
			await _capture_frame(
				"monster_%s_04_rest_card.png" % mid,
				"monster.rest_card",
				mid,
				"Rest-room monster card / mount hover"
			)
			if main.fly_tip:
				main.fly_tip.hide_plate()
			host.queue_free()
		else:
			_skip("monster.%s.rest_card" % mid, "rest hover helper missing")
	## Return to fight pose for later shots.
	await _stage_fight(["shield", "net"], ["fairweather", "skeleton", "dragon", "goblin", "bandit", "ogre"], "dragon")


func _shoot_boss_preview() -> void:
	_face_monster("dragon")
	if main.has_method("_fill_inspect_from_slice"):
		main._fill_inspect_from_slice(main.facing_index)
	for _f in 10:
		await process_frame
	_focus("dragon", "monster")
	await _capture_frame(
		"monster_dragon_06_boss_preview.png",
		"monster.boss_preview",
		"dragon",
		"Boss preview (Dragon faced + inspect)"
	)
	## Fairweather / Skeleton are not Bosses — still shoot a facing preview plate for parity.
	for mid in ["fairweather", "skeleton"]:
		_face_monster(mid)
		if main.has_method("_fill_inspect_from_slice"):
			main._fill_inspect_from_slice(main.facing_index)
		for _g in 8:
			await process_frame
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_06_boss_preview.png" % mid,
			"monster.boss_preview",
			mid,
			"Facing preview plate (not a Boss; included for field parity)"
		)


func _shoot_monster_postcard() -> void:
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
	for _f in 14:
		await process_frame
	_focus("dragon", "monster")
	await _capture_frame(
		"monster_dragon_07_postcard.png",
		"monster.postcard",
		"dragon",
		"Outing postcard (bosses / beaten list)"
	)
	## Postcard rarely reprints ability text — still capture once for the cast.
	for mid in ["fairweather", "skeleton"]:
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_07_postcard.png" % mid,
			"monster.postcard",
			mid,
			"Same postcard frame (ability text usually absent; names/list only)"
		)
	card.queue_free()


func _shoot_monster_unlock() -> void:
	for mid in MONSTER_IDS:
		var cards: Array = [
			{"kind": "item", "id": "shield"},
			{"kind": "monster", "id": mid},
		]
		if not await _open_will_reveal(cards):
			_skip("monster.%s.unlock_reveal" % mid, "will reveal play failed")
			continue
		await _advance_will_until_kind("monster")
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_08_unlock_reveal.png" % mid,
			"monster.unlock_reveal",
			mid,
			"Unlock reveal monster card (Will reveal)"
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


func _open_will_reveal(cards: Array) -> bool:
	## Normalize thin {kind,id} rows into the rich dicts Will reveal expects.
	var item_id := ""
	var mon_id := ""
	for c in cards:
		if str(c.get("kind", "")) == "item":
			item_id = str(c.get("id", ""))
		elif str(c.get("kind", "")) == "monster":
			mon_id = str(c.get("id", ""))
	if item_id == "":
		item_id = "shield"
	if mon_id == "":
		mon_id = "goblin"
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
	## Reduce motion so skip_to lands on readable faces quickly.
	if main.has_method("set_meta"):
		main.set_meta("qa_instant", true)
	var runner := func() -> void:
		await wc.play(rich, {}, "audit", Callable(), {"n": 1, "total": 1, "left": -1, "area": "", "stirring": []})
	runner.call()
	for _g in 120:
		await process_frame
		if wc.visible:
			break
		if wc.has_method("is_open") and wc.is_open():
			break
	if wc.has_method("skip_to"):
		wc.skip_to(2)
	elif wc.has_method("_snap_all"):
		wc._snap_all()
	for _h in 20:
		await process_frame
	return wc.visible


func _advance_will_until_kind(kind: String) -> void:
	var wc = main.will_card
	if wc == null:
		return
	if wc.has_method("skip_to"):
		## 1 = first face (item), 2 = item+monster faces depending on internal counting.
		wc.skip_to(1 if kind == "item" else 2)
	for _f in 12:
		await process_frame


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
		if main.log_label and main.log_label.has_method("_on_hint"):
			main.log_label._on_hint(main.log_label, hint, {"wheel": main.facing_index, "card_id": mid})
		for _h in 10:
			await process_frame
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_09_log_hover.png" % mid,
			"monster.log_hover",
			mid,
			"Combat log Call-name hover (log_hint → keyword tip stack)"
		)
		if main.log_label and main.log_label.has_method("end_proc"):
			main.log_label.end_proc()


func _shoot_monster_journal() -> void:
	var cabin = main.home_cabin
	if cabin == null or not cabin.has_method("_open_journal_for_card"):
		_skip("monster.*.journal", "journal missing")
		return
	cabin.visible = true
	main.play_field.visible = false
	for _f in 12:
		await process_frame
	for mid in MONSTER_IDS:
		cabin._open_journal_for_card(mid)
		for _g in 16:
			await process_frame
		_focus(mid, "monster")
		await _capture_frame(
			"monster_%s_10_journal.png" % mid,
			"monster.journal",
			mid,
			"Grandpa's Journal monster entry"
		)
		if cabin._journal:
			cabin._journal.close()
	_leave_cabin()


func _shoot_monster_map_matchup() -> void:
	## Held map / matchup mode: try illuminated map or matchup catalog surfaces.
	var shot := false
	if main.has_method("_open_campaign_map") or main.has_method("_toggle_held_map"):
		if main.has_method("_toggle_held_map"):
			main._toggle_held_map()
		elif main.has_method("_open_campaign_map"):
			main._open_campaign_map()
		for _f in 16:
			await process_frame
		_focus("dragon", "monster")
		await _capture_frame(
			"monster_dragon_11_held_map.png",
			"monster.held_map",
			"dragon",
			"Held map / campaign map (monster ability text if any)"
		)
		shot = true
	var Matchup = load("res://scripts/matchup/matchup_catalog.gd")
	if Matchup != null:
		## Matchup is often a separate flow; capture a static note frame if UI isn't mountable.
		index["notes"].append("matchup_catalog.gd exists; full matchup UI not mounted in this audit runner")
	if not shot:
		_skip("monster.*.held_map", "held map / matchup UI not reachable from this staging path")
		_skip("monster.fairweather.held_map", "see monster.*.held_map")
		_skip("monster.skeleton.held_map", "see monster.*.held_map")


func _focus(card_id: String, kind: String) -> void:
	_focus_ids = PackedStringArray([card_id])
	_focus_kind = kind


func _capture_frame(filename: String, surface: String, card_id: String, how: String) -> void:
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
	var abs_path: String = ProjectSettings.globalize_path(OUT_DIR).path_join(filename)
	var err: Error = img.save_png(abs_path)
	if err != OK:
		_skip(surface, "save_png %s" % err)
		return
	## Also copy a handful to artifacts for PR chat.
	img.save_png("%s/%s" % [ARTIFACTS, filename])
	var labels_out: Array = []
	for row in attributed:
		labels_out.append({
			"friendly": row.get("friendly", ""),
			"source_field": row.get("source_field", ""),
			"fallback": bool(row.get("fallback", false)),
			"text": row.get("text", ""),
			"node": row.get("node", ""),
			"rect": [row["rect"].position.x, row["rect"].position.y, row["rect"].size.x, row["rect"].size.y] if row.has("rect") else [],
		})
	index["frames"].append({
		"file": filename,
		"path": "design/visual/card-text-audit-2027-01-01/%s" % filename,
		"surface": surface,
		"card": card_id,
		"kind": _focus_kind,
		"how": how,
		"labels": labels_out,
	})
	print("SHOT %s labels=%d" % [filename, labels_out.size()])
	overlay.set_labels([])


func _attribute_visible(card_id: String, kind: String, surface: String = "") -> Array:
	var catalog: Dictionary = {}
	if kind == "item":
		catalog = main.items_by_id.get(card_id, {})
	else:
		catalog = main.monsters_by_id.get(card_id, {})
	var candidates: Array = _candidates_for(card_id, kind, catalog)
	var raw: Array = []
	_walk_text(root, candidates, raw, surface)
	## Keyword tip bodies currently on screen.
	_collect_keyword_tips(root, raw)
	## Keep attributed hits only (drop chrome `?`).
	var out: Array = []
	for row in raw:
		if str(row.get("key", "unknown")) == "unknown":
			continue
		out.append(row)
	## Picture Row only on hotbar surfaces (icon plate).
	if kind == "item" and surface.begins_with("item.hotbar"):
		var hc: Control = _hot_card(card_id)
		if hc != null:
			var icon: Node = hc.find_child("Icon", true, false)
			var rect: Rect2 = hc.get_global_rect()
			if icon is Control:
				rect = (icon as Control).get_global_rect()
			out.append(_label_row("picture_row", "hotbar_icons", false, "(icon / keyword glyph plate)", rect, str(hc.name)))
	## Wheel Shift Whisper is canvas-drawn (boss_wheel), not a Control — synthesize from reminder.
	if kind == "monster" and surface.find("shift") >= 0 and main.wheel_view != null:
		var reminder: String = str(catalog.get("reminder", "")).strip_edges()
		var fb := false
		if reminder == "" or reminder == "---":
			reminder = str(catalog.get("ability", "")).strip_edges()
			fb = true
		if reminder != "":
			var face_rect := Rect2(Vector2(700, 520), Vector2(220, 48))
			if main.wheel_view.has_method("callout_ability_rect"):
				var rr: Rect2 = main.wheel_view.callout_ability_rect(main.facing_index)
				if rr.size.x > 4.0:
					face_rect = rr
			out.append(_label_row("reminder", "reminder" if not fb else "ability", fb, reminder, face_rect, "wheel_shift_draw"))
	return out


func _candidates_for(card_id: String, kind: String, catalog: Dictionary) -> Array:
	## Ordered longest-first matching against plain text.
	var rows: Array = []
	var ability: String = str(catalog.get("ability", "")).strip_edges()
	var explainer: String = str(catalog.get("explainer", "")).strip_edges()
	var reminder: String = str(catalog.get("reminder", "")).strip_edges()
	var log_hint: String = str(catalog.get("log_hint", "")).strip_edges()
	var special: String = str(catalog.get("special_text", "")).strip_edges()
	var call_name: String = str(catalog.get("call_name", "")).strip_edges()
	var name_s: String = str(catalog.get("name", "")).strip_edges()
	if kind == "monster" and main.has_method("_make_monster"):
		## Live seat may carry MONSTER_LINES resolutions.
		for s in main.wheel:
			if str(s.get("card_id", "")) == card_id:
				if str(s.get("call_name", "")).strip_edges() != "":
					call_name = str(s.get("call_name", "")).strip_edges()
				if str(s.get("reminder", "")).strip_edges() != "":
					reminder = str(s.get("reminder", "")).strip_edges()
				if str(s.get("special_text", "")).strip_edges() != "":
					special = str(s.get("special_text", "")).strip_edges()
				break
	if ability != "":
		rows.append({"key": "ability", "text": ability, "fallback": false})
	if explainer != "":
		rows.append({"key": "explainer", "text": explainer, "fallback": false})
	if reminder != "":
		rows.append({"key": "reminder", "text": reminder, "fallback": false})
	elif ability != "" and kind == "monster":
		rows.append({"key": "reminder", "text": ability, "fallback": true, "via": "ability"})
	if log_hint != "":
		rows.append({"key": "log_hint", "text": log_hint, "fallback": false})
	if special != "" and special != ability:
		rows.append({"key": "special_text", "text": special, "fallback": false})
	elif special != "" and special == ability:
		rows.append({"key": "special_text", "text": special, "fallback": false})
	if call_name != "":
		rows.append({"key": "call_name", "text": call_name, "fallback": false})
	if name_s != "":
		rows.append({"key": "card_title", "text": name_s, "fallback": false})
	## Draft long ability fallback chain.
	if kind == "item":
		var long_s: String = explainer
		var long_fb := false
		if long_s == "" or long_s == "---":
			long_s = ability
			long_fb = true
		if long_s != "":
			rows.append({"key": "explainer" if not long_fb else "ability", "text": long_s, "fallback": long_fb, "via": "item_draft_long_ability"})
		var words: String = ITEM_WORDS.line(catalog)
		if words != "":
			var via := "item_words"
			var src_key := "item_words"
			## Prefer attributing upstream when the line equals log_hint / choose-built.
			if log_hint != "" and ITEM_WORDS._plain(log_hint) == words:
				via = "item_words←log_hint"
			rows.append({"key": src_key, "text": words, "fallback": false, "via": via})
		## Live equation from _item_rule (ops-derived).
		var it: Dictionary = _item_in_hand(card_id)
		if it.is_empty() and main.has_method("_make_item"):
			it = main._make_item(card_id)
		if not it.is_empty() and main.has_method("_item_rule"):
			var rule: Dictionary = main._item_rule(it)
			var eq: String = _plain(str(rule.get("equation", "")))
			var body: String = _plain(str(rule.get("body", "")))
			if eq != "":
				rows.append({"key": "live_math", "text": eq, "fallback": false})
			if body != "" and body != ability:
				## body usually mirrors ability; if different, still Sentence when equal after paint strip.
				pass
	## Journal lore body (exact match only later via long text).
	if typeof(main.lore) == TYPE_DICTIONARY:
		var bucket: String = "items" if kind == "item" else "monsters"
		var entry: Dictionary = main.lore.get(bucket, {}).get(card_id, {})
		if typeof(entry) == TYPE_DICTIONARY:
			var j: String = str(entry.get("journal", "")).strip_edges()
			if j != "" and j.length() >= 12:
				rows.append({"key": "journal_tale", "text": j, "fallback": false, "exact_only": true})
	## Keyword tip definitions (match tip bodies if a tip is open).
	for kw in KeywordDefs.ids():
		var def_s: String = str(KeywordDefs.def_of(str(kw))).strip_edges()
		if def_s != "" and def_s.length() >= 12:
			rows.append({"key": "keyword_tip", "text": def_s, "fallback": false, "via": "kw:%s" % kw, "exact_only": true})
	## Sort longest text first for greedy match.
	rows.sort_custom(func(a, b): return str(a.get("text", "")).length() > str(b.get("text", "")).length())
	return rows


func _walk_text(n: Node, candidates: Array, out: Array, surface: String = "") -> void:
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
					out.append(_label_row(
						str(hit.get("key", "unknown")),
						str(hit.get("source_field", hit.get("key", "?"))),
						bool(hit.get("fallback", false)),
						plain,
						rect,
						str(c.name),
						str(hit.get("via", ""))
					))
	for child in n.get_children():
		_walk_text(child, candidates, out, surface)


func _collect_keyword_tips(n: Node, out: Array) -> void:
	if n == null:
		return
	if n.get_script() == preload("res://scripts/keyword_tip.gd") and n is Control and (n as Control).visible:
		var def_n: Node = n.find_child("*", true, false)
		## Prefer the definition RTL.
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
	## Strong node-name hints first.
	if nname == "NewPlayerWords":
		return {"key": "item_words", "source_field": "item_words", "fallback": false, "via": "node:NewPlayerWords"}
	## Draft / soup / unlock ability bodies prefer Fine Print when that surface dresses Long ability.
	var prefer_fine: bool = surface.find("draft_soup") >= 0 or surface.find("draft_core") >= 0
	if nname in ["InspectBody", "Body", "AbilityBody", "Ability", "AbilityText"] or prefer_fine:
		for cand in candidates:
			var ck: String = str(cand.get("key", ""))
			if prefer_fine and ck == "explainer" and _text_matches(plain, str(cand.get("text", ""))):
				return {
					"key": "explainer",
					"source_field": "explainer" if not bool(cand.get("fallback", false)) else "ability+fallback",
					"fallback": bool(cand.get("fallback", false)),
					"via": "draft_long_ability",
				}
			if ck in ["ability", "explainer", "special_text", "journal_tale"] and _text_matches(plain, str(cand.get("text", ""))):
				## On soup relic slabs, ability text that equals Fine Print source should stay Fine Print.
				if prefer_fine and ck == "ability":
					## Prefer explainer candidate when present and equal-ish.
					for cand2 in candidates:
						if str(cand2.get("key", "")) == "explainer" and _text_matches(plain, str(cand2.get("text", ""))):
							return {
								"key": "explainer",
								"source_field": "explainer",
								"fallback": bool(cand2.get("fallback", false)),
								"via": "draft_long_ability",
							}
				return {
					"key": cand.get("key"),
					"source_field": cand.get("key"),
					"fallback": bool(cand.get("fallback", false)),
					"via": str(cand.get("via", "node:%s" % nname)),
				}
	if nname in ["InspectAbility", "CallName", "AbilityChip", "Call"]:
		for cand in candidates:
			if str(cand.get("key", "")) in ["call_name", "reminder"] and _text_matches(plain, str(cand.get("text", ""))):
				return {
					"key": cand.get("key"),
					"source_field": cand.get("key"),
					"fallback": bool(cand.get("fallback", false)),
					"via": "node:%s" % nname,
				}
	for cand in candidates:
		var raw_t: String = str(cand.get("text", ""))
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
			return {
				"key": cand.get("key"),
				"source_field": cand.get("key"),
				"fallback": bool(cand.get("fallback", false)),
				"via": str(cand.get("via", "")),
			}
	return {"key": "unknown", "source_field": "?", "fallback": false}


func _text_matches(a: String, b: String) -> bool:
	var pa := _norm(a)
	var pb := _norm(b)
	if pa == "" or pb == "":
		return false
	if pa == pb:
		return true
	## Allow painted/truncated lines only when one clearly contains the other as a long stem.
	if pa.length() >= 14 and pb.find(pa) >= 0:
		return true
	if pb.length() >= 14 and pa.find(pb) >= 0:
		return true
	## Prefix match for ellipsized labels.
	if pa.length() >= 12 and pb.length() >= 12 and (pa.begins_with(pb.substr(0, 12)) or pb.begins_with(pa.substr(0, 12))):
		return true
	return false


func _norm(s: String) -> String:
	var t := _plain(s).to_lower()
	## Collapse whitespace / punctuation noise from keyword icon paint.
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
	## Strip simple BBCode.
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
	var tag: String = friendly
	if via != "":
		tag = friendly
	return {
		"friendly": friendly,
		"source_field": source_field if not fallback else "%s+fallback" % source_field,
		"fallback": fallback,
		"text": text,
		"rect": rect,
		"color": meta.get("color", Color("888888")),
		"dashed": bool(meta.get("dashed", false)),
		"tag": tag,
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
			"draft_core", "draft_soup", "journal", "trophy_hover", "unlock_reveal", "log_hover"
		]:
			_skip("item.%s.%s" % [iid, s], why)


func _skip_all_monsters(why: String) -> void:
	for mid in MONSTER_IDS:
		for s in [
			"wheel_slice", "wheel_hover", "wheel_hover_shift", "rest_card", "soup_picker",
			"boss_preview", "postcard", "unlock_reveal", "log_hover", "journal", "held_map"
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
