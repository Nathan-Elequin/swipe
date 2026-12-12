extends SceneTree
## New-8 Phase 2 — Minotaur / Snitch / Lurker ability FX + Cleaver / Crowbar /
## Fan Knives / Abacus / Exhaustion tailored animations.
## Asserts textures + SFX keys load, ability hooks fire SFX/cut-in/pulse,
## item juice helpers exist with Reduce Motion guards, and never touches
## Engine.time_scale or the 1.56s wheel spin layout.
## Run: godot --headless --path . --script res://scripts/dev/new_8_cards_selftest.gd

const OK_MARK := "NEW_8_CARDS_OK"
const FAIL_MARK := "NEW_8_CARDS_FAIL"

const JUICE := preload("res://scripts/fx/juice_combat.gd")
const JUICE_ITEMS := preload("res://scripts/fx/juice_items.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")

const ITEM_IDS := ["cleaver", "crowbar", "abacus", "fan_knives", "exhaustion"]
const MONSTER_IDS := ["minotaur", "snitch", "lurker"]


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _check_assets_and_sfx() or failed
	failed = _check_monster_hooks() or failed
	failed = _check_item_juice_helpers() or failed
	failed = _check_item_wiring() or failed
	failed = _check_hard_rules() or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return failed
	print("  FAIL ", name)
	return true


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _check_assets_and_sfx() -> bool:
	var failed := false
	var art := DUNGEON_ART.new()
	for id in ITEM_IDS:
		var path: String = "res://assets/dungeon/items/%s.png" % id
		failed = _check(failed, "item tex %s" % id, ResourceLoader.exists(path)) or failed
		if art.has_method("item_tex"):
			var tex: Texture2D = art.item_tex(id)
			failed = _check(failed, "dungeon_art item_tex %s" % id, tex != null) or failed
		var ogg: String = "res://assets/audio/item_use_%s.ogg" % id
		failed = _check(failed, "item SFX file %s" % id, ResourceLoader.exists(ogg)) or failed
	for id in MONSTER_IDS:
		var still: String = "res://assets/dungeon/extra/%s.png" % id
		failed = _check(failed, "monster still %s" % id, ResourceLoader.exists(still)) or failed
		var slash: String = "res://assets/dungeon/anim/slash/%s_slash_base.png" % id
		failed = _check(failed, "monster slash base %s" % id, ResourceLoader.exists(slash)) or failed
		var ogg2: String = "res://assets/audio/mon_ability_%s.ogg" % id
		failed = _check(failed, "monster ability SFX %s" % id, ResourceLoader.exists(ogg2)) or failed
		if art.has_method("monster_still"):
			failed = _check(failed, "dungeon_art monster_still %s" % id, art.monster_still(id) != null) or failed
		if art.has_method("monster_slash_frames"):
			var frames: Array = art.monster_slash_frames(id)
			failed = _check(failed, "slash frames %s" % id, frames.size() >= 3) or failed
	var sfx_map := FileAccess.get_file_as_string("res://data/sfx-map.json")
	failed = _check(failed, "sfx-map loads", sfx_map != "") or failed
	for id in ITEM_IDS:
		failed = _check(
			failed,
			"sfx-map item.use.%s" % id,
			sfx_map.find("\"item.use.%s\"" % id) >= 0 or sfx_map.find("item.use.%s" % id) >= 0
		) or failed
	for id in MONSTER_IDS:
		failed = _check(
			failed,
			"sfx-map mon.ability.%s" % id,
			sfx_map.find("\"mon.ability.%s\"" % id) >= 0 or sfx_map.find("mon.ability.%s" % id) >= 0
		) or failed
	return failed


func _check_monster_hooks() -> bool:
	var failed := false
	var main_src := _src("res://scripts/main.gd")
	failed = _check(failed, "main loads", main_src != "") or failed
	var mino_i: int = main_src.find("func _minotaur_on_full_block")
	failed = _check(failed, "minotaur helper", mino_i >= 0) or failed
	if mino_i >= 0:
		var mino_fn: String = main_src.substr(mino_i, 1800)
		failed = _check(failed, "minotaur announces slice", mino_fn.find("await _announce_slice") >= 0) or failed
		failed = _check(
			failed,
			"minotaur full-speed portrait (no 1/3-speed flag)",
			mino_fn.find(", true, true)") < 0
			and mino_fn.find("_announce_slice(idx, Vector2.INF, false, true)") >= 0
		) or failed
		failed = _check(
			failed,
			"minotaur causal beam + stat count",
			mino_fn.find("await _radiate_causal") >= 0 and mino_fn.find("await _play_stat_count") >= 0
		) or failed
		failed = _check(
			failed,
			"minotaur SFX fallback",
			mino_fn.find('_sfx_ability("minotaur")') >= 0
		) or failed
	var snitch_i: int = main_src.find("func _snitch_on_attack")
	failed = _check(failed, "snitch helper", snitch_i >= 0) or failed
	if snitch_i >= 0:
		var snitch_fn: String = main_src.substr(snitch_i, 2000)
		failed = _check(failed, "snitch announces slice", snitch_fn.find("await _announce_slice") >= 0) or failed
		failed = _check(
			failed,
			"snitch full-speed portrait (no 1/3-speed flag)",
			snitch_fn.find(", true, true)") < 0
			and snitch_fn.find("_announce_slice(src, Vector2.INF, false, true)") >= 0
		) or failed
		failed = _check(
			failed,
			"snitch causal beam + stat count",
			snitch_fn.find("await _radiate_causal") >= 0 and snitch_fn.find("await _play_stat_count") >= 0
		) or failed
		failed = _check(
			failed,
			"snitch SFX fallback",
			snitch_fn.find('_sfx_ability("snitch")') >= 0
		) or failed
	failed = _check(
		failed,
		"owner_attack awaits snitch",
		main_src.find("await _snitch_on_attack") >= 0
	) or failed
	failed = _check(
		failed,
		"full block awaits minotaur",
		main_src.find("await _minotaur_on_full_block") >= 0
	) or failed
	var flush_i: int = main_src.find("func _flush_lurker_exhaustion")
	failed = _check(failed, "lurker flush helper", flush_i >= 0) or failed
	if flush_i >= 0:
		var flush_fn: String = main_src.substr(flush_i, 1100)
		failed = _check(
			failed,
			"lurker flush announces or SFX",
			flush_fn.find("await _announce_slice") >= 0
			and flush_fn.find('_sfx_ability("lurker")') >= 0
		) or failed
		failed = _check(
			failed,
			"lurker flush full-speed (no 1/3-speed flag)",
			flush_fn.find(", true, true)") < 0
		) or failed
	failed = _check(
		failed,
		"exhaustion fly-in helper",
		main_src.find("func _exhaustion_hand_fly_in") >= 0
	) or failed
	var spin_i: int = main_src.find("func _apply_lurker_on_spin")
	failed = _check(failed, "lurker spin helper", spin_i >= 0) or failed
	if spin_i >= 0:
		var spin_fn: String = main_src.substr(spin_i, 2200)
		failed = _check(
			failed,
			"lurker spin causal beam + stat count",
			spin_fn.find("await _radiate_causal") >= 0 and spin_fn.find("await _play_stat_count") >= 0
		) or failed
		failed = _check(
			failed,
			"lurker spin announces or SFX",
			spin_fn.find("await _announce_slice") >= 0
			and spin_fn.find('_sfx_ability("lurker")') >= 0
		) or failed
		failed = _check(
			failed,
			"lurker spin full-speed (no 1/3-speed flag)",
			spin_fn.find(", true, true)") < 0
		) or failed
	return failed


func _check_item_juice_helpers() -> bool:
	var failed := false
	var helpers := [
		"cleaver_chop",
		"cleaver_hp_mirror",
		"crowbar_pry",
		"crowbar_defeat_spark",
		"fan_knife_shot",
		"abacus_block_forge",
		"exhaustion_drop_ash",
		"exhaustion_use_flash",
	]
	for h in helpers:
		failed = _check(failed, "JuiceItems.%s exists" % h, JUICE_ITEMS.has_method(h)) or failed
	var juice_src := _src("res://scripts/fx/juice_items.gd")
	for h in helpers:
		failed = _check(
			failed,
			"%s Reduce Motion guard" % h,
			_helper_has_reduce_motion(juice_src, h)
		) or failed
	failed = _check(
		failed,
		"juice_items never writes Engine.time_scale",
		juice_src.find("Engine.time_scale =") < 0
	) or failed
	var card_src := _src("res://scripts/item_card.gd")
	failed = _check(
		failed,
		"item_card play_abacus_bead_clack",
		card_src.find("func play_abacus_bead_clack") >= 0
	) or failed
	failed = _check(
		failed,
		"item_card play_exhaustion_fatigue",
		card_src.find("func play_exhaustion_fatigue") >= 0
	) or failed
	failed = _check(
		failed,
		"item_card play_keep_settle",
		card_src.find("func play_keep_settle") >= 0
	) or failed
	for meth in ["play_abacus_bead_clack", "play_exhaustion_fatigue", "play_keep_settle"]:
		var mi: int = card_src.find("func %s" % meth)
		if mi >= 0:
			var body: String = card_src.substr(mi, 700)
			failed = _check(
				failed,
				"%s Reduce Motion path" % meth,
				body.find("reduce_motion") >= 0
			) or failed
	failed = _check(failed, "JuiceCombat.reduce_motion_on", JUICE.has_method("reduce_motion_on")) or failed
	failed = _check(failed, "JuiceCombat.queue_free_id", JUICE.has_method("queue_free_id")) or failed
	failed = _check(
		failed,
		"juice_items frees FX by instance id",
		juice_src.find("JUICE.queue_free_id") >= 0
	) or failed
	failed = _check(
		failed,
		"juice_items timers do not capture particle nodes",
		juice_src.find("is_instance_valid(parts)") < 0
	) or failed
	return failed


func _helper_has_reduce_motion(src: String, helper: String) -> bool:
	var needle: String = "static func %s" % helper
	var i: int = src.find(needle)
	if i < 0:
		return false
	var nxt: int = src.find("\nstatic func ", i + 1)
	if nxt < 0:
		nxt = i + 900
	var body: String = src.substr(i, nxt - i)
	return body.find("reduce_motion_on") >= 0


func _check_item_wiring() -> bool:
	var failed := false
	var main_src := _src("res://scripts/main.gd")
	failed = _check(
		failed,
		"cleaver uses cleaver_chop",
		main_src.find("JUICE_ITEMS.cleaver_chop") >= 0
	) or failed
	failed = _check(
		failed,
		"cleaver uses hp_mirror",
		main_src.find("JUICE_ITEMS.cleaver_hp_mirror") >= 0
	) or failed
	failed = _check(
		failed,
		"crowbar uses crowbar_pry",
		main_src.find("JUICE_ITEMS.crowbar_pry") >= 0
	) or failed
	failed = _check(
		failed,
		"crowbar defeat spark",
		main_src.find("JUICE_ITEMS.crowbar_defeat_spark") >= 0
	) or failed
	failed = _check(
		failed,
		"crowbar defeat draw helper",
		main_src.find("func _crowbar_defeat_draw") >= 0
	) or failed
	failed = _check(
		failed,
		"fan knives volley",
		main_src.find("JUICE_ITEMS.fan_knife_shot") >= 0
	) or failed
	failed = _check(
		failed,
		"abacus block_forge on use",
		main_src.find("JUICE_ITEMS.abacus_block_forge") >= 0
	) or failed
	failed = _check(
		failed,
		"abacus bead clack on cycle",
		main_src.find("func _pulse_abacus_bead_clack") >= 0
		and main_src.find("_pulse_abacus_bead_clack()") >= 0
	) or failed
	failed = _check(
		failed,
		"exhaustion use flash",
		main_src.find("JUICE_ITEMS.exhaustion_use_flash") >= 0
	) or failed
	failed = _check(
		failed,
		"exhaustion drop ash on gain",
		main_src.find("JUICE_ITEMS.exhaustion_drop_ash") >= 0
	) or failed
	failed = _check(
		failed,
		"announce_item_use → _sfx_item_use",
		main_src.find("func _announce_item_use") >= 0
		and main_src.find("_sfx_item_use(iid)") >= 0
	) or failed
	## Item SFX keys for the 5 new cards are reached via _announce_item_use.
	for id in ITEM_IDS:
		failed = _check(
			failed,
			"item ops / resolve mentions %s" % id,
			main_src.find("\"%s\"" % id) >= 0 or main_src.find("'%s'" % id) >= 0
		) or failed
	return failed


func _check_hard_rules() -> bool:
	var failed := false
	var wheel_src := _src("res://scripts/boss_wheel.gd")
	failed = _check(
		failed,
		"SPIN_DURATION is 1.56",
		wheel_src.find("const SPIN_DURATION := 1.56") >= 0
	) or failed
	var juice_src := _src("res://scripts/fx/juice_items.gd")
	var card_src := _src("res://scripts/item_card.gd")
	var self_src := _src("res://scripts/dev/new_8_cards_selftest.gd")
	## New Phase 2 helpers must not write Engine.time_scale.
	for path_label in [
		["juice_items", juice_src],
		["item_card abacus/exhaust helpers", card_src],
	]:
		var label: String = str(path_label[0])
		var src: String = str(path_label[1])
		failed = _check(
			failed,
			"%s has no Engine.time_scale =" % label,
			src.find("Engine.time_scale =") < 0
		) or failed
	## Selftest file itself must not instruct a time_scale write.
	failed = _check(
		failed,
		"selftest does not write Engine.time_scale",
		self_src.find("Engine.time_scale =") < 0
	) or failed
	## Player-facing ban: no Tier / ATK labels in new juice strings.
	failed = _check(
		failed,
		"juice_items has no Tier label",
		juice_src.find("Tier") < 0 and juice_src.find("ATK") < 0
	) or failed
	return failed
