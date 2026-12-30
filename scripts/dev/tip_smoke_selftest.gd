extends SceneTree
## Tip smoke — Brand New / Skip / draft / choice / Harpy→Dragon / cabin-arrive
## rail invariants from data + script. Does not boot main.gd or render.
## Catches soft-lock / rail bugs without F5.
## Run: godot --headless --path . --script res://scripts/dev/tip_smoke_selftest.gd

const COPY := preload("res://scripts/player_copy.gd")
const GUIDE := preload("res://scripts/tutorial_guide.gd")

## Waits the tip rails know how to arm. New wait kinds must get a handler before shipping.
const KNOWN_WAIT_EXACT := {
	"continue": true,
	"spin": true,
	"auto_spin": true,
	"done": true,
	"choice": true,
	"free": true,
	"face": true,
	"move": true,
	"hover": true,
	"hover_item": true,
	"hover_shift": true,
}


func _init() -> void:
	var failed := false
	COPY.reload()
	var lines: Array = COPY.tutorial_lines()
	failed = _check(failed, "tutorial_lines_loaded", lines.size() >= 20) or failed

	var waits := {}
	var choice_rows: Array = []
	var fangs_draft := 0
	var b27c_rows: Array = []
	var skip_only_rows: Array = []
	var reveal_rows: Array = []
	var b55_rows: Array = []
	var auto_spin_rows: Array = []
	var arrow_head_rows: Array = []
	var spine_move := 0
	var spine_shield := 0
	var spine_flail := 0
	var spine_harpy_a := 0
	var spine_dragon := 0
	var b54_idx := -1
	var b55_idx := -1
	for i in range(lines.size()):
		var row: Dictionary = lines[i]
		var w: String = str(row.get("wait", ""))
		waits[w] = int(waits.get(w, 0)) + 1
		var beat: String = str(row.get("beat", ""))
		var branch: String = str(row.get("branch", ""))
		var force: String = str(row.get("force", ""))
		var rig: String = str(row.get("rig", ""))
		if w == "choice":
			choice_rows.append(row)
		if w == "draft:fangs":
			fangs_draft += 1
		if beat == "B27c" or str(row.get("key", "")).find("B27c") >= 0:
			b27c_rows.append(row)
		if branch == "skip_only":
			skip_only_rows.append(row)
		if rig == "reveal" or beat == "B54":
			reveal_rows.append(row)
		if beat == "B54" and b54_idx < 0:
			b54_idx = i
		if beat == "B55":
			b55_rows.append(row)
			if b55_idx < 0:
				b55_idx = i
		if w == "auto_spin":
			auto_spin_rows.append({"i": i, "row": row})
			if force == "tag:harpy_a":
				spine_harpy_a += 1
			if force == "dragon":
				spine_dragon += 1
		if w == "item:arrow_head":
			arrow_head_rows.append(row)
		if w == "move" and (force == "tag:harpy_b" or force.find("harpy") >= 0):
			spine_move += 1
		if w == "item:shield":
			spine_shield += 1
		if w == "item:spiked_flail":
			spine_flail += 1

	## 1) draft:fangs must exist — missing wait soft-locks Brand New at Fangs take.
	failed = _check(failed, "draft_fangs_wait", fangs_draft >= 1) or failed

	## 2) Goblin choice allow: Boot / Breastplate / Take — no Shield (noon soft-lock path).
	failed = _check(failed, "choice_row_exists", choice_rows.size() == 1) or failed
	if choice_rows.size() >= 1:
		var allow: Array = choice_rows[0].get("allow", [])
		failed = _check(failed, "choice_allow_boot", allow.has("da_boot")) or failed
		failed = _check(failed, "choice_allow_breastplate", allow.has("breastplate")) or failed
		failed = _check(failed, "choice_allow_end_fight", allow.has("end_fight")) or failed
		failed = _check(failed, "choice_allow_no_shield", not allow.has("shield")) or failed

	## 3) B27c Breastplate-path branch rows exist for the Goblin Block→Keep teach.
	failed = _check(failed, "b27c_rows", b27c_rows.size() >= 2) or failed
	var b27c_breast := 0
	for raw_b in b27c_rows:
		var br: Dictionary = raw_b
		if str(br.get("branch", "")) == "breastplate":
			b27c_breast += 1
	failed = _check(failed, "b27c_branch_breastplate", b27c_breast >= 2) or failed

	## 4) Every player-copy wait resolves to a known rail vocabulary.
	var unknown: Array[String] = []
	for w_key in waits.keys():
		var w2: String = str(w_key)
		if _wait_known(w2):
			continue
		unknown.append(w2)
	failed = _check(failed, "waits_resolve", unknown.is_empty()) or failed
	if not unknown.is_empty():
		push_error("TIP_SMOKE unknown waits: %s" % ",".join(unknown))

	## 5) Next visibility: continue shows Next; action waits hide it (noon Next soft-lock class).
	var guide = GUIDE.new()
	failed = _check(failed, "guide_has_nudge", guide.has_method("nudge")) or failed
	failed = _check(failed, "guide_has_wait_shows_next", guide.has_method("_wait_shows_next")) or failed
	if guide.has_method("_wait_shows_next"):
		failed = _check(failed, "next_on_continue", bool(guide.call("_wait_shows_next", "continue"))) or failed
		failed = _check(failed, "no_next_on_choice", not bool(guide.call("_wait_shows_next", "choice"))) or failed
		failed = _check(failed, "no_next_on_draft_fangs", not bool(guide.call("_wait_shows_next", "draft:fangs"))) or failed
		failed = _check(failed, "no_next_on_item", not bool(guide.call("_wait_shows_next", "item:sai"))) or failed
		failed = _check(failed, "no_next_on_done", not bool(guide.call("_wait_shows_next", "done"))) or failed
		failed = _check(failed, "no_next_on_auto_spin", not bool(guide.call("_wait_shows_next", "auto_spin"))) or failed
		failed = _check(failed, "no_next_on_move", not bool(guide.call("_wait_shows_next", "move"))) or failed

	## 6) TutorialGuide must not expose a script `hint` property — noon crash was tut.hint = …
	failed = _check(failed, "no_script_hint_property", not _has_script_var(guide, "hint")) or failed

	## 7) No tut.hint assignments in scripts (would crash at Goblin Block→Take).
	var hint_hits: Array[String] = _scan_tut_hint_assignments()
	failed = _check(failed, "no_tut_hint_assignments", hint_hits.is_empty()) or failed
	for hit in hint_hits:
		push_error("TIP_SMOKE tut.hint: %s" % hit)

	## 8) Guide beat load matches player-copy (Brand New rail is data-driven).
	var beats: Array = guide.call("_load_beats")
	failed = _check(failed, "load_beats_count", beats.size() == lines.size()) or failed
	failed = _check(failed, "load_beats_has_draft_fangs", _beats_have_wait(beats, "draft:fangs")) or failed
	failed = _check(failed, "load_beats_has_choice", _beats_have_wait(beats, "choice")) or failed

	## 9) Yes ending is B50. Pool unlock and the cabin splash are code, not extra beats.
	## Skip still uses the same cabin landing.
	var b50_end := false
	for row50 in lines:
		if str(row50.get("key", "")) == "tutorial.line.B50.3":
			b50_end = str(row50.get("text", "")).find("home") >= 0
	failed = _check(failed, "b50_ends_tutorial", b50_end) or failed
	failed = _check(failed, "road_finish_to_cabin_hook", _source_has_func("res://scripts/main.gd", "_road_finish_to_cabin")) or failed

	## 10) Harpy→Dragon spine waits present (verify against tip player-copy, don't invent).
	failed = _check(failed, "spine_auto_spin_harpy_a", spine_harpy_a >= 1) or failed
	failed = _check(failed, "spine_item_arrow_head", arrow_head_rows.size() >= 1) or failed
	failed = _check(failed, "spine_move_harpy_b", spine_move >= 1) or failed
	failed = _check(failed, "spine_item_shield", spine_shield >= 1) or failed
	failed = _check(failed, "spine_auto_spin_dragon", spine_dragon >= 1) or failed
	failed = _check(failed, "spine_item_flail", spine_flail >= 1) or failed
	failed = _check(failed, "spine_auto_spin_count", auto_spin_rows.size() >= 4) or failed

	## 11) Continue→auto_spin after kills when tip data says so.
	## Each Yes-path auto_spin must be preceded by continue or draft:* (kill/loot → auto land).
	var bad_auto_prev := 0
	var yes_auto := 0
	for pack in auto_spin_rows:
		var ai: int = int(pack.get("i", -1))
		var arow: Dictionary = pack.get("row", {})
		var abr: String = str(arow.get("branch", ""))
		if abr == "trigger" or abr == "skip_only":
			continue
		yes_auto += 1
		var prev_w := _prev_yes_wait(lines, ai)
		if prev_w != "continue" and not prev_w.begins_with("draft:"):
			bad_auto_prev += 1
			push_error("TIP_SMOKE auto_spin prev wait=%s at %s" % [prev_w, str(arow.get("key", ""))])
	failed = _check(failed, "auto_spin_after_continue_or_draft", yes_auto >= 1 and bad_auto_prev == 0) or failed

	## 12) Arrow Head available from start if tip data says so.
	if arrow_head_rows.size() >= 1:
		var ah: Dictionary = arrow_head_rows[0]
		var ah_allow: Array = ah.get("allow", [])
		var ah_text: String = str(ah.get("text", "")).to_lower()
		failed = _check(failed, "arrow_head_allow", ah_allow.has("arrow_head")) or failed
		failed = _check(failed, "arrow_head_teach_copy", ah_text.find("arrow head") >= 0) or failed
	var start_hotbar_ok := _main_starts_with_arrow_head()
	failed = _check(failed, "arrow_head_in_start_hotbar", start_hotbar_ok) or failed

	## 13) Cabin under road: cabin/music not before arrive — expressible from guide/data + hooks.
	## B54 reveal before B55; hide-under-road + finish path unlock-then-music_cabin order.
	failed = _check(failed, "hide_cabin_under_road_hook", _source_has_method("res://scripts/home_cabin.gd", "_hide_cabin_under_road")) or failed
	failed = _check(failed, "road_finish_to_cabin_hook", _source_has_func("res://scripts/main.gd", "_road_finish_to_cabin")) or failed
	failed = _check(failed, "tut_skip_finish_path", _source_contains("res://scripts/main.gd", "_road_finish_to_cabin")) or failed
	var finish_order_ok := _road_finish_unlock_before_cabin_music()
	failed = _check(failed, "unlock_before_cabin_music", finish_order_ok) or failed
	## Hide-under-road must silence cabin (no music/chrome during approach/ambush/overlay).
	failed = _check(failed, "hide_under_road_silences", _source_func_calls("res://scripts/home_cabin.gd", "_hide_cabin_under_road", "_silence_cabin")) or failed
	## Post-tutorial reveal is full Pool 1 via `_bucket_entries(1)` — not `_tut_seen` subtract.
	failed = _check(
		failed,
		"tutorial_unlock_uses_bucket_entries",
		_source_func_calls("res://scripts/main.gd", "_tutorial_unlock_entries", "_bucket_entries")
	) or failed
	failed = _check(
		failed,
		"tutorial_unlock_no_tut_seen_filter",
		_tutorial_unlock_entries_omits_tut_seen()
	) or failed

	## 14) Kiss of Death / Venom Veins mill membership + combat hooks (runtime, not flags.dev).
	failed = _check(failed, "runtime_has_kiss_of_death", _runtime_has_item("kiss_of_death")) or failed
	failed = _check(failed, "runtime_has_venom_veins", _runtime_has_item("venom_veins")) or failed
	failed = _check(failed, "runtime_has_croc_duster", _runtime_has_item("croc_duster")) or failed
	failed = _check(failed, "runtime_has_warhorn", _runtime_has_item("warhorn")) or failed
	failed = _check(failed, "runtime_has_rubber_vest", _runtime_has_item("rubber_vest")) or failed
	failed = _check(failed, "kiss_flags_dev_clear", not _catalog_item_flag("kiss_of_death", "dev")) or failed
	failed = _check(failed, "venom_flags_dev_clear", not _catalog_item_flag("venom_veins", "dev")) or failed
	failed = _check(failed, "croc_flags_dev_clear", not _catalog_item_flag("croc_duster", "dev")) or failed
	failed = _check(failed, "warhorn_flags_dev_clear", not _catalog_item_flag("warhorn", "dev")) or failed
	failed = _check(failed, "rubber_flags_dev_clear", not _catalog_item_flag("rubber_vest", "dev")) or failed
	failed = _check(failed, "kiss_ops_wired", _source_contains("res://scripts/main.gd", "\"kiss_of_death\":")) or failed
	failed = _check(failed, "kiss_apply_hook", _source_has_func("res://scripts/main.gd", "_apply_kiss_of_death_mark")) or failed
	failed = _check(failed, "venom_on_spin_hook", _source_has_func("res://scripts/main.gd", "_apply_venom_veins_on_spin")) or failed
	failed = _check(failed, "croc_on_move_hook", _source_has_func("res://scripts/main.gd", "_croc_duster_on_move_step")) or failed
	failed = _check(failed, "warhorn_apply_hook", _source_has_func("res://scripts/main.gd", "_apply_warhorn_mark")) or failed
	failed = _check(failed, "rubber_vest_grant_hook", _source_has_func("res://scripts/main.gd", "_grant_rubber_vest_bounce")) or failed
	failed = _check(
		failed,
		"croc_move_poison_left_behind",
		_source_func_calls("res://scripts/main.gd", "_shift_facing", "_croc_duster_on_move_step")
		and _source_func_calls("res://scripts/main.gd", "_croc_duster_on_move_step", "_add_monster_poison")
		and _catalog_item_ops_kind("croc_duster", "croc_duster")
		and _catalog_item_ability_contains("croc_duster", "Poison 2")
		and _catalog_item_explainer_contains("croc_duster", "Poison 2")
		and not _source_contains("res://scripts/main.gd", 'preload("res://scripts/dev/croc_duster_selftest.gd")')
	) or failed
	failed = _check(
		failed,
		"warhorn_pick_buff_block",
		_source_func_calls("res://scripts/main.gd", "_apply_warhorn_mark", "_gain_blk")
		and _source_func_calls("res://scripts/main.gd", "_apply_warhorn_mark", "_flush_rust_from_block")
		and _source_contains("res://scripts/main.gd", "warhorn_bonus")
		and _source_contains("res://scripts/main.gd", 'kind == "warhorn"')
		and _catalog_item_ops_kind("warhorn", "warhorn")
		and _catalog_item_ability_contains("warhorn", "+3 Attack")
		and _catalog_item_ability_contains("warhorn", "their Attack")
		and _catalog_item_explainer_contains("warhorn", "their Attack")
		and not _source_contains("res://scripts/main.gd", 'preload("res://scripts/dev/warhorn_selftest.gd")')
	) or failed
	failed = _check(
		failed,
		"rubber_vest_flee_then_self_atk",
		_catalog_item_ops_kind("rubber_vest", "rubber_vest")
		and _catalog_item_ability_contains("rubber_vest", "Attacks itself")
		and (
			_catalog_item_explainer_contains("rubber_vest", "hits itself")
			or _catalog_item_explainer_contains("rubber_vest", "Attacks itself")
		)
		and _source_contains("res://scripts/main.gd", "var _rubber_vest_due")
		and _source_func_calls("res://scripts/main.gd", "_unlock_if_fighting", "_grant_rubber_vest_bounce")
		and _source_func_calls("res://scripts/main.gd", "_grant_rubber_vest_bounce", "_watch_attack")
		and _source_func_calls("res://scripts/main.gd", "_grant_rubber_vest_bounce", "_play_rubber_vest_bounce_fx")
		and _source_has_func("res://scripts/main.gd", "_play_rubber_vest_bounce_fx")
		and _source_contains("res://scripts/main.gd", "item.bounce.rubber_vest")
		and _source_contains("res://scripts/audio_fx.gd", "rubber_bounce")
		and _source_contains("res://data/sfx-map.json", "item.bounce.rubber_vest")
		and _source_has_func("res://scripts/boss_wheel.gd", "play_hub_bounce")
		and _source_has_func("res://scripts/combat_stage.gd", "play_bounce_deflect")
		and not _source_contains("res://scripts/main.gd", 'preload("res://scripts/dev/rubber_vest_selftest.gd")')
	) or failed
	failed = _check(
		failed,
		"venom_passive_random_poison",
		_source_func_calls("res://scripts/main.gd", "_apply_venom_veins_on_spin", "_add_monster_poison")
		and _source_func_calls("res://scripts/main.gd", "_apply_venom_veins_on_spin", "_venom_living_monster_seats")
		and _source_func_calls("res://scripts/main.gd", "_apply_venom_veins_on_spin", "_play_venom_veins_slash")
		and _source_has_func("res://scripts/main.gd", "_venom_living_monster_seats")
		and _source_has_func("res://scripts/main.gd", "_play_venom_veins_slash")
		and _source_func_calls("res://scripts/main.gd", "_on_spin", "_apply_venom_veins_on_spin")
		and not _source_contains("res://scripts/main.gd", "_venom_veins_on_hp_lost")
		and not _source_contains("res://scripts/main.gd", "_venom_veins_flask_n")
		and _source_contains("res://scripts/main.gd", "Venom Veins → Poison +%d")
		and not _source_contains("res://scripts/main.gd", "Venom Veins → Poison +%d, discard")
	) or failed
	failed = _check(
		failed,
		"venom_shift_on_spin",
		_source_contains("res://scripts/main.gd", "_apply_venom_veins_on_spin")
		and _catalog_item_explainer_contains("venom_veins", "On Spin")
		and _catalog_item_explainer_contains("venom_veins", "random Monster")
	) or failed
	failed = _check(
		failed,
		"kiss_hotbar_target_poison",
		_source_contains("res://scripts/main.gd", '"kiss_of_death":')
		and _source_contains("res://scripts/main.gd", '", "", "", "", "target_either")')
		and _source_contains("res://scripts/main.gd", '_fg("drop", "4")')
	) or failed
	failed = _check(
		failed,
		"shuriken_move_taxes_crab",
		_source_contains("res://scripts/main.gd", "Shuriken Move counts for Crab")
		and _source_func_calls("res://scripts/main.gd", "_apply_ops", "_flush_crab_move_tax")
	) or failed
	failed = _check(failed, "runtime_pruned_danger_magnet", not _runtime_has_item("danger_magnet")) or failed
	failed = _check(failed, "runtime_pruned_basilisk", not _runtime_has_monster("basilisk")) or failed

	## 15) Lucky Nickel is a random coin (not a knife-style choose picker).
	failed = _check(failed, "runtime_has_lucky_nickel", _runtime_has_item("lucky_nickel")) or failed
	failed = _check(failed, "lucky_nickel_ops_coin", _catalog_item_ops_kind("lucky_nickel", "blk_coin_keep")) or failed
	failed = _check(
		failed,
		"lucky_nickel_item_ops_coin",
		_source_contains("res://scripts/main.gd", '"lucky_nickel": {"kind": "blk_coin_keep"')
		or _source_contains("res://scripts/main.gd", "\"lucky_nickel\": {\"kind\": \"blk_coin_keep\"")
	) or failed
	failed = _check(
		failed,
		"lucky_nickel_no_choose_kind",
		not _source_contains("res://scripts/main.gd", '"lucky_nickel": {"kind": "choose"')
		and not _source_contains("res://scripts/main.gd", "\"lucky_nickel\": {\"kind\": \"choose\"")
	) or failed
	failed = _check(
		failed,
		"lucky_nickel_no_choose_prompt",
		not _source_contains("res://scripts/main.gd", "combat.nickel_choose_prompt")
	) or failed
	failed = _check(
		failed,
		"lucky_nickel_face_die_chance_icons",
		_source_contains(
			"res://scripts/main.gd",
			'_fg("shield", "2"), _fg("icon", "", "", "", "", "random"), _fg("shield", "6"), _fg("heart", "−2")'
		)
	) or failed
	failed = _check(
		failed,
		"face_glyphs_fit_idle_budget",
		_source_contains("res://scripts/item_face.gd", "func fitted_icon_px")
		and _source_contains("res://scripts/item_face.gd", "IDLE_FACE_BUDGET")
	) or failed
	failed = _check(
		failed,
		"swift_sneaks_face_move_rand",
		_source_contains("res://scripts/main.gd", '"swift_sneaks":')
		and _source_contains("res://scripts/main.gd", '", "", "", "", "move_rand")')
		and _source_contains("res://scripts/main.gd", '_fg("text", n if n != "" else "2")')
	) or failed

	## 16) Flare Gun: pick any monster → Flee → Spin lands on them → Draw 1.
	failed = _check(failed, "runtime_has_flare_gun", _runtime_has_item("flare_gun")) or failed
	failed = _check(failed, "flare_gun_ops_chain_flee", _catalog_item_ops_kind("flare_gun", "chain_flee")) or failed
	failed = _check(
		failed,
		"flare_gun_item_ops_chain_flee",
		_source_contains("res://scripts/main.gd", '"flare_gun": {"kind": "chain_flee"')
	) or failed
	failed = _check(
		failed,
		"flare_gun_no_pure_draw_ops",
		not _source_contains("res://scripts/main.gd", '"flare_gun": {"kind": "draw"')
	) or failed
	failed = _check(
		failed,
		"flare_gun_ability_flee_spin_draw",
		_catalog_item_ability_contains("flare_gun", "Flee")
		and _catalog_item_ability_contains("flare_gun", "Monster")
	) or failed
	failed = _check(
		failed,
		"flare_gun_apply_sets_spin_land",
		_source_contains("res://scripts/main.gd", "func _apply_chain_flee")
		and _source_contains("res://scripts/main.gd", "_spin_land_uid = _seat_uid_at(index)")
		and _source_contains("res://scripts/main.gd", "_chain_flee_draw_pending = true")
		and _source_contains("res://scripts/main.gd", "_chain_flee_draw_pending = false")
	) or failed
	failed = _check(
		failed,
		"flare_gun_draw_after_spin_land",
		_source_contains("res://scripts/main.gd", "if _chain_flee_draw_pending:")
		and _source_contains("res://scripts/main.gd", "_draw_unseen_item()")
	) or failed
	failed = _check(
		failed,
		"flare_gun_face_keeps_draw_glyph",
		_source_contains("res://scripts/main.gd", '"flare_gun":')
		and _source_contains("res://scripts/main.gd", '", "", "", "", "draw")')
	) or failed
	failed = _check(
		failed,
		"shared_draw_face_alias",
		_source_contains("res://scripts/item_face.gd", '"draw", "draw_card", "bag"')
		or _source_contains("res://scripts/item_face.gd", "\"draw\", \"draw_card\", \"bag\"")
	) or failed
	failed = _check(
		failed,
		"draw_items_use_draw_face_glyph",
		_source_contains("res://scripts/main.gd", '", "", "", "", "draw")')
		and _source_contains("res://scripts/main.gd", '"smoke_bomb":')
		and _source_contains("res://scripts/main.gd", '"ale_flagon":')
		and _source_contains("res://scripts/main.gd", '"grappling_hook":')
		and _source_contains("res://scripts/main.gd", '"catapult":')
		and _source_contains("res://scripts/main.gd", '"sling":')
	) or failed

	## 17) Collector Bags other on Defeat; Spin discards loaded Bags into Collector.
	failed = _check(failed, "runtime_has_collector", _runtime_has_monster("collector")) or failed
	failed = _check(
		failed,
		"collector_ability_bag_on_spin",
		_catalog_monster_ability_contains("collector", "Bag")
		and _catalog_monster_ability_contains("collector", "Discard")
	) or failed
	failed = _check(
		failed,
		"collector_ability_no_self_tax",
		not _catalog_monster_ability_contains("collector", "lose 3 HP")
	) or failed
	failed = _check(
		failed,
		"collector_dump_bags_hook",
		_source_has_func("res://scripts/main.gd", "_apply_collector_bags_on_spin")
		and not _source_func_calls("res://scripts/main.gd", "_collector_bag_defeated", "_collector_bag_self_cost")
	) or failed
	failed = _check(
		failed,
		"collector_no_discard_tax_func",
		not _source_has_func("res://scripts/main.gd", "_collector_discard_tax")
	) or failed
	failed = _check(
		failed,
		"collector_toss_no_discard_tax",
		not _source_func_calls("res://scripts/main.gd", "_toss_item", "_collector_discard_tax")
	) or failed

	## 18) Spinning Top — Defeat equal-HP counter from 0; no ATK / Discard-at-7.
	failed = _check(failed, "runtime_has_spinning_top", _runtime_has_item("spinning_top")) or failed
	failed = _check(
		failed,
		"spinning_top_ops_defeat_spins",
		_catalog_item_ops_kind("spinning_top", "defeat_spins")
	) or failed
	failed = _check(
		failed,
		"spinning_top_item_ops_defeat_spins",
		_source_contains("res://scripts/main.gd", '"spinning_top": {"kind": "defeat_spins"}')
		or _source_contains("res://scripts/main.gd", "\"spinning_top\": {\"kind\": \"defeat_spins\"}")
	) or failed
	## Locked Ability (Nathan Save): "Defeat an enemy with HP equal to this number. +1 each Spin."
	## Explainer carries "from 0"; do not require the old "Starts at 0" Ability line.
	failed = _check(
		failed,
		"spinning_top_ability_defeat_equal",
		_catalog_item_ability_contains("spinning_top", "Defeat")
		and _catalog_item_ability_contains("spinning_top", "equal")
		and _catalog_item_ability_contains("spinning_top", "+1 each Spin")
	) or failed
	failed = _check(
		failed,
		"spinning_top_ability_no_discard_cap",
		not _catalog_item_ability_contains("spinning_top", "Discard")
		and not _catalog_item_ability_contains("spinning_top", "ATK")
	) or failed
	failed = _check(
		failed,
		"spinning_top_step_no_discard_max",
		_source_has_func("res://scripts/main.gd", "_step_spinning_tops")
		and _source_has_func("res://scripts/main.gd", "_spinning_top_n")
		and not _source_has_func("res://scripts/main.gd", "_discard_maxed_spinning_tops")
		and not _source_has_func("res://scripts/main.gd", "_spinning_top_atk")
	) or failed
	failed = _check(
		failed,
		"spinning_top_recycle_preserves_snap",
		_source_func_calls("res://scripts/main.gd", "_recycle_insert_copy", "duplicate(true)")
	) or failed

	## 19) Glass Asp — Bitter Blood: Spin me +4 player Poison; HP lost strips equal Poison.
	failed = _check(failed, "runtime_has_glass_asp", _runtime_has_monster("glass_asp")) or failed
	failed = _check(
		failed,
		"glass_asp_stats_6_2",
		_catalog_monster_hp_atk("glass_asp", 6, 2)
	) or failed
	failed = _check(
		failed,
		"glass_asp_ability_player_poison",
		_catalog_monster_ability_contains("glass_asp", "When you Spin me")
		and _catalog_monster_ability_contains("glass_asp", "Gain 4 Poison")
		and _catalog_monster_ability_contains("glass_asp", "When I lose HP")
		and _catalog_monster_ability_contains("glass_asp", "Equal Poison")
		and not _catalog_monster_ability_contains("glass_asp", "equal Attack")
		and not _catalog_monster_ability_contains("glass_asp", "set your HP")
	) or failed
	failed = _check(
		failed,
		"glass_asp_spin_gains_player_poison",
		_source_has_func("res://scripts/main.gd", "_apply_glass_asp_on_spin")
		and _source_func_calls("res://scripts/main.gd", "_apply_glass_asp_on_spin", "_gain_player_poison")
		and not _source_func_calls("res://scripts/main.gd", "_apply_glass_asp_on_spin", "_add_monster_poison")
		and _source_func_calls("res://scripts/main.gd", "_apply_glass_asp_on_spin", "_announce_slice")
		and not _source_func_calls("res://scripts/main.gd", "_apply_glass_asp_on_spin", "_chip_hp")
	) or failed
	failed = _check(
		failed,
		"glass_asp_hp_loss_strips_poison",
		_source_has_func("res://scripts/main.gd", "_glass_asp_after_hp_loss")
		and _source_has_func("res://scripts/main.gd", "_lose_player_poison")
		and _source_func_calls("res://scripts/main.gd", "_chip_hp", "_glass_asp_after_hp_loss")
		and _source_func_calls("res://scripts/main.gd", "_deal_atk_at", "_glass_asp_after_hp_loss")
		and _source_func_calls("res://scripts/main.gd", "_napalm_set_monster", "_glass_asp_after_hp_loss")
		and _source_func_calls("res://scripts/main.gd", "_glass_asp_after_hp_loss", "_lose_player_poison")
		and _source_func_calls("res://scripts/main.gd", "_glass_asp_after_hp_loss", "_radiate_causal")
		and not _source_func_calls("res://scripts/main.gd", "_glass_asp_after_hp_loss", "_announce_slice")
	) or failed
	failed = _check(
		failed,
		"glass_asp_no_spin_me_hp_set",
		not _source_has_func("res://scripts/main.gd", "_apply_glass_asp_set_hp")
		and not _source_has_func("res://scripts/main.gd", "_apply_glass_asp_spin_me_set")
		and not _source_func_calls("res://scripts/main.gd", "_tick_facing_monster_poison", "_apply_glass_asp_set_hp")
	) or failed
	failed = _check(
		failed,
		"on_spin_facing_poison_before_player",
		_on_spin_facing_poison_before_player()
	) or failed
	failed = _check(
		failed,
		"poison_kill_counts_hex_marble_top",
		_source_has_func("res://scripts/main.gd", "_pay_facing_poison_then_count_spin")
		and _source_has_func("res://scripts/main.gd", "_tick_spin_count_items")
		and _source_has_func("res://scripts/main.gd", "_tick_hex_countdowns")
		and _source_func_calls("res://scripts/main.gd", "_pay_facing_poison_then_count_spin", "_tick_spin_count_items")
		and _source_func_calls("res://scripts/main.gd", "_tick_spin_count_items", "_step_marbles")
		and _source_func_calls("res://scripts/main.gd", "_tick_spin_count_items", "_step_spinning_tops")
		and _source_func_calls("res://scripts/main.gd", "_tick_spin_count_items", "_tick_hex_countdowns")
		and not _source_func_calls("res://scripts/main.gd", "_tick_hex_countdowns", "_toss_item")
		and not _source_func_calls("res://scripts/main.gd", "_pay_facing_poison_then_count_spin", "_step_hexs")
		and not _source_func_calls("res://scripts/main.gd", "_pay_facing_poison_then_count_spin", "_tick_player_poison")
		and not _source_func_calls("res://scripts/main.gd", "_pay_facing_poison_then_count_spin", "_apply_hydra_on_spin")
		and not _source_func_calls("res://scripts/main.gd", "_pay_facing_poison_then_count_spin", "_apply_poison_frog_on_spin")
		and not _source_func_calls("res://scripts/main.gd", "_pay_facing_poison_then_count_spin", "_apply_plague_doctor_on_spin")
	) or failed
	failed = _check(
		failed,
		"poison_kill_closes_stack_before_vacate",
		_poison_kill_closes_stack_before_vacate()
	) or failed

	## Ouroboros Band — On Spin Infinite mark after Freeze Ray, before enemy on-Spin.
	failed = _check(failed, "runtime_has_ouroboros_band", _runtime_has_item("ouroboros_band")) or failed
	failed = _check(
		failed,
		"ouroboros_band_ops_kind",
		_catalog_item_ops_kind("ouroboros_band", "ouroboros")
	) or failed
	failed = _check(
		failed,
		"ouroboros_band_ability_infinite",
		_catalog_item_ability_contains("ouroboros_band", "Infinite")
		and _catalog_item_ability_contains("ouroboros_band", "On Spin")
		and not _catalog_item_ability_contains("ouroboros_band", "ATK")
	) or failed
	failed = _check(
		failed,
		"ouroboros_on_spin_after_freeze_before_asp",
		_source_has_func("res://scripts/main.gd", "_apply_ouroboros_on_spin")
		and _source_func_calls("res://scripts/main.gd", "_on_spin", "_apply_ouroboros_on_spin")
		and _source_func_calls("res://scripts/main.gd", "_on_spin", "_apply_freeze_ray_on_spin")
		and _source_func_calls("res://scripts/main.gd", "_on_spin", "_apply_glass_asp_on_spin")
		and _source_contains("res://scripts/dungeon_art.gd", '"ouroboros_band": "res://assets/dungeon/items/ouroboros_band.png"')
	) or failed

	## Nebula — On Use Silence, then random Discard + Swap.
	failed = _check(failed, "runtime_has_nebula", _runtime_has_item("nebula")) or failed
	failed = _check(
		failed,
		"nebula_ops_kind",
		_catalog_item_ops_kind("nebula", "nebula")
	) or failed
	failed = _check(
		failed,
		"nebula_ability_silence_swap",
		_catalog_item_ability_contains("nebula", "Silence")
		and _catalog_item_ability_contains("nebula", "Swap")
		and _catalog_item_ability_contains("nebula", "Discard")
	) or failed
	failed = _check(
		failed,
		"nebula_on_spin_after_boulder_before_asp",
		_source_has_func("res://scripts/main.gd", "_apply_nebula_on_spin")
		and _source_func_calls("res://scripts/main.gd", "_on_spin", "_apply_nebula_on_spin")
		and _source_func_calls("res://scripts/main.gd", "_on_spin", "_apply_big_boulder_on_spin")
		and _source_func_calls("res://scripts/main.gd", "_on_spin", "_apply_glass_asp_on_spin")
		and _source_contains("res://scripts/main.gd", "nebula_n")
		and _source_contains("res://scripts/dungeon_art.gd", '"nebula": "res://assets/dungeon/items/nebula.png"')
	) or failed

	## Freeze Ray — On Spin Freeze half for Block; On Use Unfreeze all + Discard.
	failed = _check(failed, "runtime_has_freeze_ray", _runtime_has_item("freeze_ray")) or failed
	failed = _check(
		failed,
		"freeze_ray_ops_kind",
		_catalog_item_ops_kind("freeze_ray", "freeze_ray")
	) or failed
	failed = _check(
		failed,
		"freeze_ray_ability_copy",
		_catalog_item_ability_contains("freeze_ray", "Freeze")
		and not _catalog_item_ability_contains("freeze_ray", "ATK")
	) or failed
	failed = _check(
		failed,
		"freeze_ray_on_spin_after_nebula_before_asp",
		_source_has_func("res://scripts/main.gd", "_apply_freeze_ray_on_spin")
		and _source_has_func("res://scripts/main.gd", "_use_freeze_ray")
		and _source_func_calls("res://scripts/main.gd", "_on_spin", "_apply_freeze_ray_on_spin")
		and _source_func_calls("res://scripts/main.gd", "_on_spin", "_apply_nebula_on_spin")
		and _source_func_calls("res://scripts/main.gd", "_on_spin", "_apply_glass_asp_on_spin")
		and _source_contains("res://scripts/dungeon_art.gd", '"freeze_ray": "res://assets/dungeon/items/freeze_ray.png"')
	) or failed

	## 20) Captain's Wheel (id shardplate) — +2 stored Block per Move Left; cash on play.
	failed = _check(failed, "runtime_has_shardplate", _runtime_has_item("shardplate")) or failed
	failed = _check(
		failed,
		"shardplate_ops_kind",
		_catalog_item_ops_kind("shardplate", "shardplate")
	) or failed
	failed = _check(
		failed,
		"shardplate_ability_move_left",
		_catalog_item_ability_contains("shardplate", "Move Left")
		and _catalog_item_ability_contains("shardplate", "+2 Block")
	) or failed
	failed = _check(
		failed,
		"shardplate_left_step_hook",
		_source_has_func("res://scripts/main.gd", "_captain_wheel_on_left_step")
		and _source_func_calls("res://scripts/main.gd", "_shift_facing", "_captain_wheel_on_left_step")
		and not _source_func_calls("res://scripts/main.gd", "_deal_atk_at", "_captain_wheel_on_left_step")
	) or failed
	failed = _check(
		failed,
		"shardplate_cash_on_play",
		_source_contains("res://scripts/main.gd", '"shardplate":')
		and _source_contains("res://scripts/main.gd", "shard_blk")
		and _source_contains("res://scripts/main.gd", 'it["shard_blk"]')
	) or failed

	## 21) Love Potion — equal HP, random Defeat, gift that HP.
	failed = _check(failed, "runtime_has_love_potion", _runtime_has_item("love_potion")) or failed
	failed = _check(
		failed,
		"love_potion_ops_kind",
		_catalog_item_ops_kind("love_potion", "love_potion")
	) or failed
	failed = _check(
		failed,
		"love_potion_ability_select_two",
		_catalog_item_ability_contains("love_potion", "Equal HP")
		and _catalog_item_ability_contains("love_potion", "Defeat")
	) or failed
	failed = _check(
		failed,
		"love_potion_equalize_helpers",
		_source_has_func("res://scripts/main.gd", "_apply_love_potion_mark")
		and _source_has_func("res://scripts/main.gd", "_love_potion_defeat")
		and _source_has_func("res://scripts/main.gd", "_love_gift_hp")
	) or failed
	failed = _check(
		failed,
		"love_potion_hp_via_chip_not_attack",
		_source_func_calls("res://scripts/main.gd", "_love_potion_defeat", "_lich_chip_defeat")
		and not _source_func_calls("res://scripts/main.gd", "_love_gift_hp", "_deal_atk_at")
	) or failed
	failed = _check(
		failed,
		"love_potion_mark_wired",
		_source_contains("res://scripts/main.gd", 'kind == "love_potion"')
		and _source_contains("res://scripts/main.gd", '"love_potion"')
	) or failed

	## 22) KissOfDeath — Neighbor mark only; 4 Poison + Wraith Lifelink; louder apply FX.
	failed = _check(failed, "runtime_has_kiss_of_death_m", _runtime_has_item("kiss_of_death")) or failed
	failed = _check(
		failed,
		"kiss_ops_kind_m",
		_catalog_item_ops_kind("kiss_of_death", "kiss_of_death")
	) or failed
	failed = _check(
		failed,
		"kiss_ability_neighbor_poison",
		_catalog_item_ability_contains("kiss_of_death", "Mark a Neighbor with 4 Poison")
		and _catalog_item_ability_contains("kiss_of_death", "Lifelink")
	) or failed
	failed = _check(
		failed,
		"kiss_mark_neighbor_wired",
		_source_has_func("res://scripts/main.gd", "_apply_kiss_of_death_mark")
		and _source_contains("res://scripts/main.gd", 'kind == "kiss_of_death"')
		and _source_contains("res://scripts/main.gd", '_can_mark(index, "kiss_of_death")')
		and not _source_contains("res://scripts/main.gd", "living[rng.randi() % living.size()]")
	) or failed
	failed = _check(
		failed,
		"kiss_paint_wraith_lifelink",
		_source_has_func("res://scripts/main.gd", "_paint_kiss_lifelink")
		and _source_func_calls("res://scripts/main.gd", "_apply_kiss_of_death_mark", "_paint_kiss_lifelink")
		and _source_contains("res://scripts/main.gd", "When I am Defeated, set your HP to my most recent HP.")
	) or failed
	failed = _check(
		failed,
		"kiss_louder_apply_fx",
		_source_func_calls("res://scripts/main.gd", "_apply_kiss_of_death_mark", "mark_slice")
		and _source_contains("res://scripts/poison_pop.gd", "func mark_slice")
		and _source_contains("res://scripts/boss_wheel.gd", "loud: bool = false")
	) or failed

	## 23) TeslaCoil — Across full-block Defeat; silent TakeX; consume on success only; no charge/spin.
	failed = _check(failed, "runtime_has_tesla_coil", _runtime_has_item("tesla_coil")) or failed
	failed = _check(
		failed,
		"tesla_ops_kind",
		_catalog_item_ops_kind("tesla_coil", "tesla_coil")
	) or failed
	failed = _check(
		failed,
		"tesla_ability_across_block",
		_catalog_item_ability_contains("tesla_coil", "Across")
		and _catalog_item_ability_contains("tesla_coil", "fully Blocking")
		and not _catalog_item_ability_contains("tesla_coil", "Charge")
		and not _catalog_item_ability_contains("tesla_coil", "Flee")
	) or failed
	failed = _check(
		failed,
		"tesla_across_helpers",
		_source_has_func("res://scripts/main.gd", "_use_tesla_coil")
		and _source_has_func("res://scripts/main.gd", "_tesla_can_play")
		and _source_has_func("res://scripts/main.gd", "_tesla_across_takex")
		and _source_has_func("res://scripts/main.gd", "_incoming_total_at")
		and _source_has_func("res://scripts/main.gd", "_damsel_incoming_at")
	) or failed
	failed = _check(
		failed,
		"tesla_no_charge_spin_fire",
		not _source_has_func("res://scripts/main.gd", "_tesla_on_spin")
		and not _source_has_func("res://scripts/main.gd", "_tesla_to_fire")
		and not _source_has_func("res://scripts/main.gd", "_tesla_charge")
		and _source_func_calls("res://scripts/main.gd", "_use_tesla_coil", "_hydra_defeat_as_item")
		and _source_func_calls("res://scripts/main.gd", "_use_tesla_coil", "_lich_keep_defeat_item")
	) or failed
	failed = _check(
		failed,
		"tesla_grey_unless_full_block",
		_source_contains("res://scripts/main.gd", '"tesla_coil":')
		and _source_contains("res://scripts/main.gd", "out[\"can_use\"] = _tesla_can_play()")
		and _source_func_calls("res://scripts/main.gd", "_tesla_can_play", "_tesla_across_takex")
	) or failed
	failed = _check(
		failed,
		"tesla_flags_dev_clear",
		not _catalog_item_flag("tesla_coil", "dev")
	) or failed

	## Steel Drum — lose all Block, Attack that much to both living Neighbors (not facing).
	failed = _check(failed, "runtime_has_steel_drum", _runtime_has_item("steel_drum")) or failed
	failed = _check(
		failed,
		"steel_drum_ops_kind",
		_catalog_item_ops_kind("steel_drum", "steel_drum")
	) or failed
	failed = _check(
		failed,
		"steel_drum_ability_block_neighbors",
		_catalog_item_ability_contains("steel_drum", "Lose all Block")
		and _catalog_item_ability_contains("steel_drum", "Neighbors")
		and _catalog_item_ability_contains("steel_drum", "Attack")
		and not _catalog_item_ability_contains("steel_drum", "ATK")
	) or failed
	failed = _check(
		failed,
		"steel_drum_helpers",
		_source_has_func("res://scripts/main.gd", "_use_steel_drum")
		and _source_func_calls("res://scripts/main.gd", "_use_steel_drum", "_ofuda_living_neighbors")
		and _source_func_calls("res://scripts/main.gd", "_use_steel_drum", "_deal_atk_at")
		and _source_contains("res://scripts/main.gd", '"steel_drum": {"kind": "steel_drum"}')
	) or failed
	failed = _check(
		failed,
		"steel_drum_item_png_wired",
		_source_contains("res://scripts/dungeon_art.gd", '"steel_drum": "res://assets/dungeon/items/steel_drum.png"')
		and FileAccess.file_exists("res://assets/dungeon/items/steel_drum.png")
	) or failed
	failed = _check(
		failed,
		"steel_drum_sfx_cues",
		_source_contains("res://data/sfx-map.json", "item.use.steel_drum")
		and _source_contains("res://data/sfx-map.json", "item.hit.steel_drum")
		and _source_contains("res://scripts/audio_fx.gd", "steel_pan")
	) or failed

	## Padlock — Defeat top of Dungeon Deck; no Enter; resume wheel fight.
	failed = _check(failed, "runtime_has_padlock", _runtime_has_item("padlock")) or failed
	failed = _check(
		failed,
		"padlock_ops_deck",
		_catalog_item_ops_kind("padlock", "padlock_deck")
	) or failed
	failed = _check(
		failed,
		"padlock_item_ops",
		_source_contains("res://scripts/main.gd", '"padlock": {"kind": "padlock_deck"}')
		or _source_contains("res://scripts/main.gd", "\"padlock\": {\"kind\": \"padlock_deck\"}")
	) or failed
	failed = _check(
		failed,
		"padlock_helpers",
		_source_has_func("res://scripts/main.gd", "_use_padlock")
		and _source_has_func("res://scripts/main.gd", "_padlock_can_play")
		and _source_has_func("res://scripts/main.gd", "_padlock_defeat_rewards")
		and _source_func_calls("res://scripts/main.gd", "_use_padlock", "_padlock_defeat_rewards")
	) or failed
	failed = _check(
		failed,
		"padlock_ability_deck_top",
		_catalog_item_ability_contains("padlock", "Dungeon Deck")
	) or failed
	failed = _check(
		failed,
		"padlock_item_png_wired",
		_source_contains("res://scripts/dungeon_art.gd", '"padlock": "res://assets/dungeon/items/padlock.png"')
		and FileAccess.file_exists("res://assets/dungeon/items/padlock.png")
	) or failed

	## 24) Hydra HungryHeads — On Spin random Neighbor Attack; Defeat → +2 HP and extra Take swing.
	failed = _check(failed, "runtime_has_hydra", _runtime_has_monster("hydra")) or failed
	failed = _check(
		failed,
		"hydra_stats_8_4",
		_catalog_monster_hp_atk("hydra", 8, 4)
	) or failed
	failed = _check(
		failed,
		"hydra_ability_neighbor_plus_hp",
		_catalog_monster_ability_contains("hydra", "Neighbor")
		and _catalog_monster_ability_contains("hydra", "On Spin")
		and _catalog_monster_ability_contains("hydra", "hit one more time")
		and _catalog_monster_ability_contains("hydra", "2 HP")
		and not _catalog_monster_ability_contains("hydra", "Gain their HP")
		and not _catalog_monster_ability_contains("hydra", "any other Monster")
	) or failed
	failed = _check(
		failed,
		"hydra_hungry_heads_helpers",
		_source_has_func("res://scripts/main.gd", "_apply_hydra_on_spin")
		and _source_has_func("res://scripts/main.gd", "_hydra_gain_from_defeat")
		and _source_has_func("res://scripts/main.gd", "_hydra_multiattack_pop")
		and _source_func_calls("res://scripts/main.gd", "_apply_hydra_on_spin", "_hydra_gain_from_defeat")
		and _source_func_calls("res://scripts/main.gd", "_hydra_gain_from_defeat", "_hydra_multiattack_pop")
		and _source_func_calls("res://scripts/main.gd", "_on_spin", "_apply_hydra_on_spin")
		and _source_contains("res://scripts/main.gd", "hydra_heads")
		and _source_contains("res://scripts/main.gd", "hydra_hp_bonus")
		and not _source_func_calls("res://scripts/main.gd", "_apply_hydra_on_spin", "_fly_stat_courier")
	) or failed
	failed = _check(
		failed,
		"hydra_flags_dev_clear",
		not _catalog_monster_flag("hydra", "dev")
	) or failed
	failed = _check(
		failed,
		"scorpion_skips_zero_atk_blk",
		_source_has_func("res://scripts/main.gd", "_scorpion_is_target")
		and _source_func_calls("res://scripts/main.gd", "_scorpion_is_target", "_scorpion_value")
		and _source_contains("res://scripts/main.gd", "_scorpion_value(it) > 0")
	) or failed

	if guide != null and is_instance_valid(guide):
		guide.free()

	print("TIP_SMOKE_BEATS %s" % lines.size())
	print("TIP_SMOKE_WAITS %s" % waits)
	print("TIP_SMOKE_FANGS_DRAFT %s" % fangs_draft)
	print("TIP_SMOKE_B27C %s" % b27c_rows.size())
	print("TIP_SMOKE_AUTO_SPIN %s" % auto_spin_rows.size())
	print("TIP_SMOKE_SKIP_ONLY %s" % skip_only_rows.size())
	if failed:
		push_error("TIP_SMOKE_FAIL")
		quit(1)
	else:
		print("TIP_SMOKE_OK")
		quit(0)


func _wait_known(w: String) -> bool:
	if w == "":
		return false
	if KNOWN_WAIT_EXACT.has(w):
		return true
	if w.begins_with("item:") and w.length() > 5:
		return true
	if w.begins_with("draft:") and w.length() > 6:
		return true
	if w.begins_with("hover"):
		return true
	return false


func _beats_have_wait(beats: Array, want: String) -> bool:
	for raw in beats:
		var b: Dictionary = raw
		if str(b.get("wait", "")) == want:
			return true
	return false


func _prev_yes_wait(lines: Array, at: int) -> String:
	## Walk backward past trigger / skip_only / empty-branch-mismatch rows to the prior Yes beat wait.
	var j: int = at - 1
	while j >= 0:
		var prev: Dictionary = lines[j]
		var br: String = str(prev.get("branch", ""))
		if br == "trigger" or br == "skip_only":
			j -= 1
			continue
		## Branch rows (boot/take/breastplate/wizard) still sit on the Yes spine after a choice.
		return str(prev.get("wait", ""))
	return ""


func _has_script_var(obj: Object, name: String) -> bool:
	for p in obj.get_property_list():
		if str(p.get("name", "")) != name:
			continue
		var usage: int = int(p.get("usage", 0))
		## Script-declared vars carry PROPERTY_USAGE_SCRIPT_VARIABLE (4096).
		if (usage & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			return true
	return false


func _scan_tut_hint_assignments() -> Array[String]:
	var hits: Array[String] = []
	var root := ProjectSettings.globalize_path("res://scripts")
	_scan_dir_for_tut_hint(root, hits)
	return hits


func _scan_dir_for_tut_hint(path: String, hits: Array[String]) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.begins_with("."):
			name = dir.get_next()
			continue
		var full: String = path.path_join(name)
		if dir.current_is_dir():
			_scan_dir_for_tut_hint(full, hits)
		elif name.ends_with(".gd"):
			## Skip this harness — it mentions tut.hint in the scanner itself.
			if name == "tip_smoke_selftest.gd":
				name = dir.get_next()
				continue
			var f := FileAccess.open(full, FileAccess.READ)
			if f != null:
				var line_n := 0
				while not f.eof_reached():
					line_n += 1
					var line: String = f.get_line()
					var stripped: String = line.strip_edges()
					if stripped.begins_with("#"):
						continue
					## Only real assignments crash (tut.hint = …). Mentions in strings/docs are fine.
					var eq: int = stripped.find("tut.hint")
					if eq < 0:
						continue
					var after: String = stripped.substr(eq + "tut.hint".length()).strip_edges()
					if after.begins_with("="):
						hits.append("%s:%d:%s" % [full.replace("\\", "/"), line_n, stripped])
		name = dir.get_next()
	dir.list_dir_end()


func _read_source(res_path: String) -> String:
	var path := ProjectSettings.globalize_path(res_path)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


func _source_contains(res_path: String, needle: String) -> bool:
	return _read_source(res_path).find(needle) >= 0


func _source_has_method(res_path: String, method: String) -> bool:
	## Match `func method(` declarations (not calls).
	var src := _read_source(res_path)
	return src.find("func %s(" % method) >= 0


func _source_has_func(res_path: String, method: String) -> bool:
	return _source_has_method(res_path, method)


func _poison_kill_closes_stack_before_vacate() -> bool:
	var src := _read_source("res://scripts/main.gd")
	var start: int = src.find("var facing_poison_ended")
	if start < 0:
		return false
	var living: int = src.find("if _living_monster_count()", start)
	var body: String = src.substr(start, living - start if living > start else 900)
	var end_i: int = body.find("_end_on_spin_stack()")
	var clr_i: int = body.find("_force_clear_dead_facing()")
	return end_i >= 0 and clr_i >= 0 and end_i < clr_i


func _on_spin_facing_poison_before_player() -> bool:
	var src := _read_source("res://scripts/main.gd")
	var start: int = src.find("func _on_spin(")
	if start < 0:
		return false
	var next_func: int = src.find("\nfunc ", start + 1)
	var body: String = src.substr(start, next_func - start if next_func >= 0 else src.length() - start)
	var facing_i: int = body.find("_pay_facing_poison_then_count_spin")
	var player_i: int = body.find("_tick_player_poison")
	var hydra_i: int = body.find("_apply_hydra_on_spin")
	if facing_i < 0 or player_i < 0:
		return false
	if facing_i > player_i:
		return false
	if hydra_i >= 0 and hydra_i < player_i:
		return false
	return true


func _source_func_calls(res_path: String, method: String, callee: String) -> bool:
	## True if the body of `func method(` contains a call to callee before the next top-level func.
	var src := _read_source(res_path)
	var start: int = src.find("func %s(" % method)
	if start < 0:
		return false
	var next_func: int = src.find("\nfunc ", start + 1)
	var body: String = src.substr(start, next_func - start if next_func >= 0 else src.length() - start)
	return body.find(callee) >= 0


func _main_starts_with_arrow_head() -> bool:
	## Tip board seats Arrow Head in the opening hotbar (Nathan 2026-11-04).
	var src := _read_source("res://scripts/main.gd")
	var start: int = src.find("func _start_tutorial(")
	if start < 0:
		return false
	var next_func: int = src.find("\nfunc ", start + 1)
	var body: String = src.substr(start, next_func - start if next_func >= 0 else src.length() - start)
	## Prefer the hotbar grant loop; fall back to any arrow_head string in the starter body.
	if body.find("arrow_head") < 0:
		return false
	## Must appear with the other opening items (sai / breastplate / spiked_flail).
	return body.find("sai") >= 0 and body.find("spiked_flail") >= 0 and body.find("arrow_head") >= 0


func _road_finish_unlock_before_cabin_music() -> bool:
	## Pool-1 reveal (`_tutorial_play_unlock`) must run before cabin music / arrive splash.
	var src := _read_source("res://scripts/main.gd")
	var start: int = src.find("func _road_finish_to_cabin(")
	if start < 0:
		return false
	var next_func: int = src.find("\nfunc ", start + 1)
	var body: String = src.substr(start, next_func - start if next_func >= 0 else src.length() - start)
	var unlock_i: int = body.find("_tutorial_play_unlock")
	var music_i: int = body.find("music_cabin")
	var arrive_i: int = body.find("play_arrive_splash")
	if unlock_i < 0:
		return false
	if music_i >= 0 and music_i < unlock_i:
		return false
	if arrive_i >= 0 and arrive_i < unlock_i:
		return false
	## At least one of music / arrive should follow unlock (arrive splash owns cabin return).
	return music_i > unlock_i or arrive_i > unlock_i


func _tutorial_unlock_entries_omits_tut_seen() -> bool:
	## Body must reuse `_bucket_entries` and must not filter on `_tut_seen`.
	var src := _read_source("res://scripts/main.gd")
	var start: int = src.find("func _tutorial_unlock_entries(")
	if start < 0:
		return false
	var next_func: int = src.find("\nfunc ", start + 1)
	var body: String = src.substr(start, next_func - start if next_func >= 0 else src.length() - start)
	if body.find("_bucket_entries(1)") < 0 and body.find("_bucket_entries (1)") < 0:
		return false
	return body.find("_tut_seen") < 0


func _load_json(res_path: String) -> Dictionary:
	var path := ProjectSettings.globalize_path(res_path)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed as Dictionary


func _runtime_has_item(id: String) -> bool:
	var rt: Dictionary = _load_json("res://data/runtime.json")
	var items: Variant = rt.get("items", [])
	if typeof(items) != TYPE_ARRAY:
		return false
	return (items as Array).has(id)


func _runtime_has_monster(id: String) -> bool:
	var rt: Dictionary = _load_json("res://data/runtime.json")
	var mons: Variant = rt.get("monsters", [])
	if typeof(mons) != TYPE_ARRAY:
		return false
	return (mons as Array).has(id)


func _catalog_item_flag(id: String, flag: String) -> bool:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var items: Variant = cat.get("items", [])
	if typeof(items) != TYPE_ARRAY:
		return false
	for raw in items as Array:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		if str(card.get("id", "")) != id:
			continue
		var flags: Variant = card.get("flags", {})
		if typeof(flags) != TYPE_DICTIONARY:
			return false
		return bool((flags as Dictionary).get(flag, false))
	return false


func _catalog_monster_flag(id: String, flag: String) -> bool:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var mons: Variant = cat.get("monsters", [])
	if typeof(mons) != TYPE_ARRAY:
		return false
	for raw in mons as Array:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		if str(card.get("id", "")) != id:
			continue
		var flags: Variant = card.get("flags", {})
		if typeof(flags) != TYPE_DICTIONARY:
			return false
		return bool((flags as Dictionary).get(flag, false))
	return false


func _catalog_item_ops_kind(id: String, kind: String) -> bool:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var items: Variant = cat.get("items", [])
	if typeof(items) != TYPE_ARRAY:
		return false
	for raw in items as Array:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		if str(card.get("id", "")) != id:
			continue
		var ops: Variant = card.get("ops", {})
		if typeof(ops) != TYPE_DICTIONARY:
			return false
		return str((ops as Dictionary).get("kind", "")) == kind
	return false


func _catalog_item_ability_contains(id: String, needle: String) -> bool:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var items: Variant = cat.get("items", [])
	if typeof(items) != TYPE_ARRAY:
		return false
	for raw in items as Array:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		if str(card.get("id", "")) != id:
			continue
		return str(card.get("ability", "")).find(needle) >= 0
	return false


func _catalog_item_explainer_contains(id: String, needle: String) -> bool:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var items: Variant = cat.get("items", [])
	if typeof(items) != TYPE_ARRAY:
		return false
	for raw in items as Array:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		if str(card.get("id", "")) != id:
			continue
		return str(card.get("explainer", "")).find(needle) >= 0
	return false


func _catalog_monster_ability_contains(id: String, needle: String) -> bool:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var mons: Variant = cat.get("monsters", [])
	if typeof(mons) != TYPE_ARRAY:
		return false
	for raw in mons as Array:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		if str(card.get("id", "")) != id:
			continue
		return str(card.get("ability", "")).find(needle) >= 0
	return false


func _catalog_monster_hp_atk(id: String, hp: int, atk: int) -> bool:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var mons: Variant = cat.get("monsters", [])
	if typeof(mons) != TYPE_ARRAY:
		return false
	for raw in mons as Array:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var card: Dictionary = raw
		if str(card.get("id", "")) != id:
			continue
		return int(card.get("hp_base", -1)) == hp and int(card.get("atk_base", -1)) == atk
	return false


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("TIP_SMOKE_PASS %s" % label)
		return failed
	push_error("TIP_SMOKE_FAIL %s" % label)
	print("TIP_SMOKE_FAIL %s" % label)
	return true
