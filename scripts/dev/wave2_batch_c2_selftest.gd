extends SceneTree
## Wave 2 Batch C Part 2 — combat UI / FX / sequencing contracts.
## Run: godot --headless --path . -s res://scripts/dev/wave2_batch_c2_selftest.gd
## Never preload this from runtime (web export excludes scripts/dev/*).

const FAIL := "WAVE2_BATCH_C2_FAIL"
const PASS := "WAVE2_BATCH_C2_PASS"

var _fails: PackedStringArray = PackedStringArray()


func _init() -> void:
	_check_font_revert()
	_check_nib_bold_undim()
	_check_imp_arrow_guard()
	_check_keyword_left_dock()
	_check_callout_lift_and_rules()
	_check_reroll_and_deck()
	_check_draft_number_layer()
	_check_choice_near_anchor()
	_check_combat_log_capsules()
	_check_hornet_once()
	_check_collector_leap()
	_check_will_sparkle_after_defeat()
	_check_hold_tab()
	_check_slash_tier_and_2x()
	_check_courier_face_suppress()
	_check_input_queue_pulse()
	_check_no_dev_preload()
	if _fails.is_empty():
		print(PASS)
	else:
		for f in _fails:
			print("%s: %s" % [FAIL, f])
		print("%s: %d" % [FAIL, _fails.size()])
	quit(0 if _fails.is_empty() else 1)


func _fail(msg: String) -> void:
	_fails.append(msg)


func _src(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		_fail("missing %s" % path)
		return ""
	return f.get_as_text()


func _has(hay: String, needle: String, label: String) -> void:
	if hay.find(needle) < 0:
		_fail("%s: expected `%s`" % [label, needle])


func _lacks(hay: String, needle: String, label: String) -> void:
	if hay.find(needle) >= 0:
		_fail("%s: must not contain `%s`" % [label, needle])


func _check_font_revert() -> void:
	## Wave 2 Priority 1 (Nathan swap): Nunito sans UI; Crimson Pro Bold only on card titles.
	for path in [
		"res://scripts/hover_panel.gd",
		"res://scripts/keyword_tip.gd",
		"res://scripts/keys/key_play.gd",
		"res://scripts/keys/key_tag.gd",
	]:
		var s := _src(path)
		_lacks(s, "OpenSans", "font pair %s" % path)
		_lacks(s, "Garamond", "font pair %s" % path)
		_lacks(s, "open_sans", "font pair %s" % path)
		_lacks(s, "eb_garamond", "font pair %s" % path)
	var hp := _src("res://scripts/hover_panel.gd")
	_has(hp, "game_fonts.gd", "item callout fonts")
	_has(hp, "_fill_item_option_b", "item callout Option B")
	_has(hp, "dress_card_title", "item name uses serif card title")
	var gf := _src("res://scripts/ui/game_fonts.gd")
	_has(gf, "Nunito-Regular.ttf", "GameFonts Nunito body")
	_has(gf, "Nunito-Bold.ttf", "GameFonts Nunito display")
	_has(gf, "CrimsonPro-Bold.ttf", "GameFonts card-title serif")
	_has(gf, "dress_card_title", "GameFonts card title helper")
	_lacks(gf, "ACTIVE_PAIR", "GameFonts no longer uses ACTIVE_PAIR")
	_lacks(gf, "EBGaramond", "GameFonts not Wave 1")
	## Combat draw paths for hearts / block / attack keep a font fallback.
	var bw := _src("res://scripts/boss_wheel.gd")
	_has(bw, "ThemeDB.fallback_font", "wheel fonts")
	_has(bw, "card_title", "wheel monster names use serif")
	var ic := _src("res://scripts/item_card.gd")
	_has(ic, "ThemeDB.fallback_font", "item card fonts")


func _check_nib_bold_undim() -> void:
	var ux := _src("res://scripts/ux_style.gd")
	_has(ux, "bold_item_names", "Nib item names")
	_has(ux, "[b][color=", "Nib bold gold item names (no underline)")
	_lacks(ux, "[b][u][color=", "Nib item names drop Option A underline")
	var cab := _src("res://scripts/cabin/cabin_dialog.gd")
	_has(cab, "_undim_shade", "Nib undim on close")
	_has(cab, "paint_nib_talk", "cabin paints Nib keywords")
	_has(cab, "loot_reroll", "smaller reroll tutorial path")
	_has(cab, "reroll_badge.png", "good reroll icon in Nib inline")


func _check_imp_arrow_guard() -> void:
	var bw := _src("res://scripts/boss_wheel.gd")
	_has(bw, "_any_living_imp", "Imp aim living guard")
	_has(bw, "Color(\"e8c36a\")", "Imp aim gold (not purple)")
	_lacks(bw, "imp_aim_arrow.png", "no purple Imp aim PNG")
	_lacks(bw, "Color(\"c86bff\")", "no purple Imp polygon fill")
	## Aim draw path itself must be gold.
	var aim_i: int = bw.find("func _draw_imp_aim")
	if aim_i < 0:
		_fail("Imp aim: missing _draw_imp_aim")
	else:
		var aim: String = bw.substr(aim_i, 1200)
		if aim.find("Color(\"e8c36a\")") < 0:
			_fail("Imp aim: gold fill missing in _draw_imp_aim")
		if aim.find("c86bff") >= 0 or aim.find("c9a0ff") >= 0 or aim.find("b388ff") >= 0:
			_fail("Imp aim: purple still in _draw_imp_aim")


func _check_keyword_left_dock() -> void:
	var ks := _src("res://scripts/keyword_stack.gd")
	_has(ks, "_source == \"item\"", "item keyword tips")
	_has(ks, "plate.position.x - PLATE_GAP - stack_sz.x", "tips float left of item")


func _check_callout_lift_and_rules() -> void:
	var main := _src("res://scripts/main.gd")
	_has(main, "CALLOUT_LIFT := 72.0", "raised callout lift")
	_has(main, "VIEW_FRAME.RULES_BTN_Y", "rules ? Y clear of playtest badge")
	var vf := _src("res://scripts/ui/view_frame.gd")
	_has(vf, "RULES_BTN_Y", "RULES_BTN_Y defined")


func _check_reroll_and_deck() -> void:
	var main := _src("res://scripts/main.gd")
	_has(main, "never park the reroll counter on the dungeon deck", "no deck reroll counter")
	## Wave 2 E10: combat HUD reroll badge stays hidden; draft owns the count.
	_has(main, "Wave 2 E10", "E10 hide combat HUD reroll")
	_has(main, "reroll_badge.visible = false", "combat HUD reroll forced off")
	## `_reroll_hud_spot` must not place on the dungeon deck.
	var spot_i: int = main.find("func _reroll_hud_spot")
	if spot_i < 0:
		_fail("reroll HUD: missing _reroll_hud_spot")
	else:
		var spot: String = main.substr(spot_i, 900)
		if spot.find("dungeon_deck_ui") >= 0:
			_fail("reroll HUD: _reroll_hud_spot still references dungeon_deck_ui")
		if spot.find("btn_move_right") < 0 and spot.find("wheel_view") < 0:
			_fail("reroll HUD: expected wheel-side placement")
	var deck := _src("res://scripts/dungeon_deck.gd")
	_has(deck, "PLATE_AURA", "dungeon deck tier aura")
	_has(deck, "PLATE_FILL", "dungeon deck tier fill")
	_has(deck, "CARD_RIM", "dungeon deck callout-matched card rim")
	_has(deck, "wax_seal.png", "dungeon deck wax-seal count badge")
	_has(deck, "_pulse_wax_tick", "dungeon deck wax tick-down")
	var badge := _src("res://scripts/ui/reroll_badge.gd")
	_has(badge, "reroll_badge.png", "reroll badge art")
	var draft := _src("res://scripts/delve_draft.gd")
	_has(draft, "reroll_badge.png", "draft reroll icon")


func _check_draft_number_layer() -> void:
	var ic := _src("res://scripts/item_card.gd")
	_has(ic, "_num_host.z_index = 24", "draft number host above outline")
	_has(ic, "_num.z_index = 25", "draft number above outline")


func _check_choice_near_anchor() -> void:
	var mco := _src("res://scripts/mode_choice_overlay.gd")
	_has(mco, "prefer_near_anchor", "choice popups near selected item")
	## Visual Picker Option A (Dec 24 2026, compacted Dec 25): slim oak+brass tray.
	_has(mco, "choice_tray_chrome.gd", "oak/brass choice tray chrome")
	_lacks(mco, "tooltip_parchment_9.png", "no orphan parchment choice panel")
	_lacks(mco, "RarityHost", "compact tray has no rarity plaque")
	_lacks(mco, 'name = "Prompt"', "compact tray has no prompt subtitle")
	_has(mco, "PANEL_W_ROWS := 236.0", "compact tray width")
	var kp := _src("res://scripts/keys/key_play.gd")
	_has(kp, "MODE_SETTLE_MS := 0", "single key for Net/Knife choices")


func _check_combat_log_capsules() -> void:
	var cl := _src("res://scripts/combat_log.gd")
	## Batch 5 Option C: compact rank-tinted capsules + Option B ability chips + click expand.
	_has(cl, "Batch 5 Option C compact scannable capsules", "Batch 5 combat log capsules")
	_has(cl, "_ability_chip", "Option B ability chips")
	_has(cl, "_set_capsule_expanded", "click-to-expand capsules")
	_has(cl, "_monster_rim", "Minion/Elite/Boss rank rims")
	_has(cl, "_item_chip", "styled name chips")
	_has(cl, "_scroll_end", "combat log autoscroll")
	var main := _src("res://scripts/main.gd")
	_has(main, "\"icon\": m_icon", "log passes monster sprite")
	_has(main, "\"special_id\": _special_id_of(s)", "log passes ability special_id")


func _check_hornet_once() -> void:
	var jc := _src("res://scripts/fx/juice_combat.gd")
	_has(jc, "\"hornet_swarm\": true", "Hornet one slash then both attacks")
	_has(jc, "should_announce_multi_swing", "multi-swing portrait gate")
	## Contract: hit 1 of 2 is skipped
	var JUICE = load("res://scripts/fx/juice_combat.gd")
	if JUICE == null:
		_fail("hornet: juice_combat missing")
		return
	if bool(JUICE.should_announce_multi_swing("hornet_swarm", 1, 2)):
		_fail("hornet: hit1 must skip portrait")
	if not bool(JUICE.should_announce_multi_swing("hornet_swarm", 0, 2)):
		_fail("hornet: hit0 must announce portrait")
	var sim: Dictionary = JUICE.sim_multi_hit_chain("hornet_swarm", 2)
	if int(sim.get("portraits", -1)) != 1:
		_fail("hornet: sim portraits want 1 got %s" % str(sim.get("portraits")))
	if int(sim.get("attacks", -1)) != 2:
		_fail("hornet: sim attacks want 2 got %s" % str(sim.get("attacks")))


func _check_collector_leap() -> void:
	var main := _src("res://scripts/main.gd")
	_has(main, "_collector_bag_leap", "Collector bag leap")
	_has(main, "One slash portrait before any bag attacks", "Collector one slash")
	_has(main, "await _announce_slice(qi, to, false, true, 1.0)", "Collector announce once")


func _check_will_sparkle_after_defeat() -> void:
	var main := _src("res://scripts/main.gd")
	_has(main, "_will_sparkles_after_defeat", "Will sparkles after defeat")
	_has(main, "await _will_sparkles_after_defeat(will_from)", "defeat sequence calls Will sparkles")
	var wf := _src("res://scripts/ui/will_flip.gd")
	_has(wf, "Vector2(1180, 90)", "Will threshold celebration top-right")


func _check_hold_tab() -> void:
	var kp := _src("res://scripts/keys/key_play.gd")
	_has(kp, "_tab_hold_reading", "hold-Tab flag")
	_has(kp, "Hold-Tab: open on press", "hold-Tab open on press")
	_has(kp, "Input.is_key_pressed(KEY_TAB)", "hold-Tab release close")


func _check_slash_tier_and_2x() -> void:
	var ab := _src("res://scripts/ability_slash.gd")
	_has(ab, "TIER_FLASH", "slash tint by monster rank")
	_has(ab, "_flash_tier", "per-ticket rank flash")
	_has(ab, "has_slash_seen", "2x after first seen")
	_has(ab, "followup_dur_scale", "follow-up 2x scale")
	_has(ab, "dur_scale *= COMBAT_PACE.REPEAT_DUR_SCALE", "half duration for 2x via combat_pace")
	## Batch 5 Option B: side glyph removed; rank palette alone.
	_lacks(ab, 'badge.name = "FlashShape"', "no ability flash side icon node")
	_lacks(ab, "CUES.draw_glyph", "no ability-family glyph draw on slash")
	_lacks(ab, "FAMILIES.color_of(id)", "no ability-family flash hue")
	_has(ab, "RANK_FILL", "rank band fill palette")
	_has(ab, "rank_badge_text", "Minion/Elite/Boss badge helper")


func _check_courier_face_suppress() -> void:
	var main := _src("res://scripts/main.gd")
	_has(main, "_courier_walk_busy", "courier walk busy flag")
	_has(main, "if _courier_walk_busy:", "suppress face while courier walks")
	_has(main, "pick-2 does not hitch", "draft settle after monster seat")


func _check_input_queue_pulse() -> void:
	var main := _src("res://scripts/main.gd")
	_has(main, "_set_queued_item_pulse", "queued input visual pulse")
	_has(main, "overlay_anim_busy()", "buffer during overlay anims")
	_has(main, "ability_slash.is_busy()", "buffer during slash")
	_has(main, "set_waiting_entry", "pulse via waiting entry")


func _check_no_dev_preload() -> void:
	## Hard rule: never *preload* scripts/dev/* (web export excludes that folder).
	## Conditional `load()` for editor harnesses in main is allowed.
	var runtime := [
		"res://scripts/main.gd",
		"res://scripts/fx/juice_combat.gd",
		"res://scripts/ability_slash.gd",
		"res://scripts/cabin/cabin_dialog.gd",
		"res://scripts/mode_choice_overlay.gd",
		"res://scripts/combat_log.gd",
		"res://scripts/boss_wheel.gd",
		"res://scripts/dungeon_deck.gd",
		"res://scripts/item_card.gd",
		"res://scripts/keyword_stack.gd",
		"res://scripts/hover_panel.gd",
		"res://scripts/ui/will_flip.gd",
		"res://scripts/keys/key_play.gd",
	]
	for path in runtime:
		var s := _src(path)
		if s.find("preload(\"res://scripts/dev/") >= 0 or s.find("preload('res://scripts/dev/") >= 0:
			_fail("runtime preload ban: %s preloads scripts/dev/" % path)
