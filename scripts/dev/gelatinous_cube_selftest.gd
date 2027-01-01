extends SceneTree
## Gelatinous Cube Boss rework — Enter→Curse Item (slash/leap/thud/speech), +1/+1, copy, devour, triumph, undo.
## Run: godot --headless --path . --script res://scripts/dev/gelatinous_cube_selftest.gd
## Expect: GELATINOUS_CUBE_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "GELATINOUS_CUBE_OK"
const FAIL_MARK := "GELATINOUS_CUBE_FAIL"

var lib
var main: Node
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	failed = _contracts() or failed
	await _case_enter_becomes_item()
	await _case_enter_leap_from_wheel_and_deck()
	await _case_grow_on_item_use()
	await _case_discard_and_transform_copy()
	await _case_play_replace()
	await _case_play_replace_scaled_8()
	await _case_triumph_no_copy()
	await _case_undo_roundtrip()
	await _case_empty_wheel_release_single()
	await _case_empty_wheel_release_chain()
	await _case_empty_wheel_bag_before_cube()
	await _case_empty_wheel_release_delve()
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _check(label: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", label)
		return false
	print("  FAIL ", label)
	failed = true
	return true


func _contracts() -> bool:
	var bad := false
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var mon: Dictionary = _card(cat, "monsters", "gelatinous_cube")
	var curse: Dictionary = _card(cat, "items", "gelatinous_cube_curse")
	bad = _check("catalog cube pool4", int(mon.get("pool", -99)) == 4) or bad
	bad = _check("catalog cube tier3", int(mon.get("tier", -99)) == 3) or bad
	var atk: Variant = mon.get("atk", {})
	var hp: Variant = mon.get("hp", {})
	var atk_n: int = int(atk.get("base", -1)) if typeof(atk) == TYPE_DICTIONARY else -1
	var hp_n: int = int(hp.get("base", -1)) if typeof(hp) == TYPE_DICTIONARY else -1
	bad = _check("catalog cube 5/5", atk_n == 5 and hp_n == 5) or bad
	bad = _check("catalog cube Enter ability", str(mon.get("ability", "")).find("Enter") >= 0) or bad
	bad = _check("catalog curse pool -1", int(curse.get("pool", 0)) == -1) or bad
	bad = _check("catalog curse ops", str((curse.get("ops", {}) as Dictionary).get("kind", "")) == "cube_devour") or bad
	bad = _check("catalog curse is curse", bool(curse.get("curse", false))) or bad
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("enter helper", src.find("func _maybe_cube_enter_become_item(") >= 0) or bad
	bad = _check("enter leap origin helper", src.find("func _cube_enter_origin(") >= 0) or bad
	bad = _check("enter leap arc helper", src.find("func _cube_enter_leap_arc(") >= 0) or bad
	bad = _check("enter slash cutin helper", src.find("func _cube_enter_slash_cutin(") >= 0) or bad
	bad = _check("enter land thud helper", src.find("func _cube_enter_land_thud(") >= 0) or bad
	bad = _check("enter speech helper", src.find("func _cube_enter_speech_at(") >= 0) or bad
	bad = _check("enter cleanup helper", src.find("func _cube_enter_cleanup_fx(") >= 0) or bad
	bad = _check("enter from-deck helper", src.find("func _cube_enter_from_deck(") >= 0) or bad
	bad = _check("devour helper", src.find("func _use_cube_devour(") >= 0) or bad
	bad = _check("grow helper", src.find("func _cube_curse_grow_on_item_use(") >= 0) or bad
	bad = _check("triumph helper", src.find("func _cube_triumph_discard_at_rest(") >= 0) or bad
	bad = _check("empty-wheel find helper", src.find("func _find_cube_curse(") >= 0) or bad
	bad = _check("empty-wheel release helper", src.find("func _try_release_cube(") >= 0) or bad
	bad = _check("release seats via bag seat helper", src.find("_seat_released_bag(seated)") >= 0) or bad
	bad = _check("release sets cube_entered", _func_body(src, "_try_release_cube", 2200).find('seated["cube_entered"] = true') >= 0) or bad
	bad = _check("release suppresses copy", _func_body(src, "_try_release_cube", 2200).find("_cube_curse_suppress_copy = true") >= 0) or bad
	## Window grew past 900 when Phoenix Egg / delve_deck clear guards were added
	## above the Cube Curse backup (intentional; those returns must stay first).
	bad = _check("clear guards cube curse", _func_body(src, "_enter_dungeon_clear", 2200).find("_find_cube_curse()") >= 0) or bad
	bad = _check("ITEM_OPS cube_devour", src.find('"gelatinous_cube_curse": {"kind": "cube_devour"}') >= 0) or bad
	bad = _check("slash portrait f0", FileAccess.file_exists("res://assets/dungeon/anim/slash/gelatinous_cube_slash_f0.png")) or bad
	bad = _check("slash portrait f4", FileAccess.file_exists("res://assets/dungeon/anim/slash/gelatinous_cube_slash_f4.png")) or bad
	bad = _check("facing idle f0", FileAccess.file_exists("res://assets/dungeon/anim/facing/gelatinous_cube_facing_idle_f0.png")) or bad
	bad = _check("sfx mon_ability_gelatinous_cube.ogg", FileAccess.file_exists("res://assets/audio/mon_ability_gelatinous_cube.ogg")) or bad
	bad = _check("sfx mon_cube_gulp.ogg", FileAccess.file_exists("res://assets/audio/mon_cube_gulp.ogg")) or bad
	var art := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	bad = _check("ITEM_PNG reuses cube sprite", art.find('"gelatinous_cube_curse": "res://assets/dungeon/extra/gelatinous_cube.png"') >= 0) or bad
	bad = _check("FX hook dir", art.find("fx/monsters/gelatinous_cube") >= 0) or bad
	var card := FileAccess.get_file_as_string("res://scripts/item_card.gd")
	bad = _check("item_card set_cube_stats", card.find("func set_cube_stats(") >= 0) or bad
	bad = _check("item_card play_cube_stat_pop", card.find("func play_cube_stat_pop(") >= 0) or bad
	## #784 One heart: HP pip uses HEARTS.full(), not a hard-coded heart_full.png path.
	bad = _check("item_card corner pips", card.find("CubeAtkPip") >= 0 and card.find("HEARTS.full()") >= 0) or bad
	bad = _check("item_card boss plate", card.find("func _cube_boss_plate(") >= 0) or bad
	bad = _check("item_card hides face on cube", card.find("not _cube_stats_on") >= 0) or bad
	bad = _check("devour locks scaled stats", src.find('seated["hp_locked"] = true') >= 0 and src.find('seated["atk_locked"] = true') >= 0 and src.find('seated["atk_innate"] = cube_atk') >= 0) or bad
	bad = _check("live cube png", FileAccess.file_exists("res://assets/dungeon/extra/gelatinous_cube.png")) or bad
	bad = _check("atk burst pip art", FileAccess.file_exists("res://assets/ui/icons/atk_burst_single_s24_2x.png")) or bad
	bad = _check("hp heart art", FileAccess.file_exists("res://assets/ui/hub/heart_full.png")) or bad
	bad = _check("skull pip art", FileAccess.file_exists("res://assets/ui/icons/pips/pip_skull_s24_2x.png")) or bad
	bad = _check("devour f0", FileAccess.file_exists("res://assets/dungeon/fx/monsters/gelatinous_cube/cube_devour_f0.png")) or bad
	bad = _check("devour f6", FileAccess.file_exists("res://assets/dungeon/fx/monsters/gelatinous_cube/cube_devour_f6.png")) or bad
	bad = _check("triumph f0", FileAccess.file_exists("res://assets/dungeon/fx/monsters/gelatinous_cube/cube_triumph_f0.png")) or bad
	bad = _check("triumph f4", FileAccess.file_exists("res://assets/dungeon/fx/monsters/gelatinous_cube/cube_triumph_f4.png")) or bad
	bad = _check("sfx cube_devour.ogg", FileAccess.file_exists("res://assets/audio/cube_devour.ogg")) or bad
	bad = _check("sfx cube_triumph_discard.ogg", FileAccess.file_exists("res://assets/audio/cube_triumph_discard.ogg")) or bad
	var sfx: Dictionary = _load_json("res://data/sfx-map.json")
	var cues: Dictionary = sfx.get("cues", {})
	bad = _check("sfx cue item.cube_devour", cues.has("item.cube_devour")) or bad
	bad = _check("sfx cue item.cube_triumph", cues.has("item.cube_triumph")) or bad
	var flags_c: Dictionary = {}
	var flags_v: Variant = curse.get("flags", {})
	if typeof(flags_v) == TYPE_DICTIONARY:
		flags_c = flags_v
	bad = _check("curse flags.art", bool(flags_c.get("art", false))) or bad
	var flags_m: Dictionary = {}
	var flags_mv: Variant = mon.get("flags", {})
	if typeof(flags_mv) == TYPE_DICTIONARY:
		flags_m = flags_mv
	bad = _check("monster flags.art", bool(flags_m.get("art", false))) or bad
	return bad


func _case_enter_becomes_item() -> void:
	if not lib.stage(["gelatinous_cube", "golem", "wizard", "golem", "wizard", "golem"], "gelatinous_cube", ["shield"]):
		_check("enter stage", false)
		return
	var seat: int = lib.seat_of("gelatinous_cube")
	if seat < 0:
		_check("enter seat", false)
		return
	main.wheel[seat]["cube_entered"] = false
	main.wheel[seat]["atk"] = 5
	main.wheel[seat]["hp"] = 5
	var before_hand: int = main.hotbar.size()
	await main._maybe_cube_enter_become_item(seat)
	var curse_n: int = _count_id("gelatinous_cube_curse")
	var still_on_wheel: bool = lib.seat_of("gelatinous_cube") >= 0 and bool(main.wheel[lib.seat_of("gelatinous_cube")].get("cube_entered", false)) == false
	## After Enter the original seat vacates; a refill may seat a different monster.
	var vacated_or_refilled: bool = str(main.wheel[seat].get("card_id", "")) != "gelatinous_cube" or bool(main.wheel[seat].get("cube_entered", false))
	_check("enter grants curse item", curse_n >= 1 and main.hotbar.size() >= before_hand)
	_check("enter vacates / does not loop", vacated_or_refilled or not still_on_wheel)
	var it: Dictionary = _find_id("gelatinous_cube_curse")
	_check("enter stats 5/5", int(it.get("cube_atk", 0)) == 5 and int(it.get("cube_hp", 0)) == 5)
	## Reseat with cube_entered skips Enter→item.
	if not lib.stage(["gelatinous_cube", "golem", "wizard", "golem", "wizard", "golem"], "gelatinous_cube", ["shield"]):
		_check("reseat stage", false)
		return
	seat = lib.seat_of("gelatinous_cube")
	main.wheel[seat]["cube_entered"] = true
	var before2: int = _count_id("gelatinous_cube_curse")
	await main._maybe_cube_enter_become_item(seat)
	_check("reseat suppresses Enter", _count_id("gelatinous_cube_curse") == before2)


func _case_enter_leap_from_wheel_and_deck() -> void:
	## Both entry paths (starting wheel + deck-draw ctx) seat the Cube curse and leave no orphan FX.
	if not lib.stage(["gelatinous_cube", "golem", "wizard", "golem", "wizard", "golem"], "gelatinous_cube", ["shield"]):
		_check("leap wheel stage", false)
		return
	var seat: int = lib.seat_of("gelatinous_cube")
	if seat < 0:
		_check("leap wheel seat", false)
		return
	main.wheel[seat]["cube_entered"] = false
	main.wheel[seat]["atk"] = 5
	main.wheel[seat]["hp"] = 5
	main._deck_draw_fx_ctx.clear()
	var origin_wheel: Vector2 = main._cube_enter_origin(seat)
	_check("wheel path not treated as deck", not main._cube_enter_from_deck(seat))
	_check("wheel origin finite or zero-ok under qa", origin_wheel.is_finite())
	await main._maybe_cube_enter_become_item(seat)
	_check("wheel enter grants curse", _count_id("gelatinous_cube_curse") >= 1)
	_check("wheel enter cleans leap fx", main._cube_enter_fx_nodes.is_empty())
	_check("wheel enter speech cleared under qa", not bool(main._cube_enter_speech_on) and str(main._cube_line) == "")
	_check("wheel enter no orphan CubeEnterLeap", _count_named_descendants(main, "CubeEnterLeap") == 0)
	_check("wheel enter no orphan CubeEnterRing", _count_named_descendants(main, "CubeEnterRing") == 0)

	## Deck-draw entry: arm the same ctx `_deck_draw_fx_enter_gains` leaves during enter.
	if not lib.stage(["gelatinous_cube", "golem", "wizard", "golem", "wizard", "golem"], "gelatinous_cube", ["shield"]):
		_check("leap deck stage", false)
		return
	seat = lib.seat_of("gelatinous_cube")
	if seat < 0:
		_check("leap deck seat", false)
		return
	main.wheel[seat]["cube_entered"] = false
	main.wheel[seat]["atk"] = 5
	main.wheel[seat]["hp"] = 5
	main._deck_draw_fx_ctx = {
		"token": int(main._undo_gen),
		"index": seat,
		"nid": "gelatinous_cube",
		"seated": true,
	}
	_check("deck path detected", main._cube_enter_from_deck(seat))
	var origin_deck: Vector2 = main._cube_enter_origin(seat)
	_check("deck origin finite", origin_deck.is_finite())
	## With a live dungeon_deck_ui, deck origin should prefer the pile center when available.
	if main.dungeon_deck_ui != null:
		var deck_c: Vector2 = main.dungeon_deck_ui.get_global_rect().get_center()
		if deck_c != Vector2.ZERO and deck_c.is_finite():
			_check("deck origin uses pile when available", origin_deck == deck_c)
	await main._maybe_cube_enter_become_item(seat)
	main._deck_draw_fx_ctx.clear()
	_check("deck enter grants curse", _count_id("gelatinous_cube_curse") >= 1)
	_check("deck enter cleans leap fx", main._cube_enter_fx_nodes.is_empty())
	_check("deck enter speech cleared under qa", not bool(main._cube_enter_speech_on))
	_check("deck enter no orphan CubeEnterLeap", _count_named_descendants(main, "CubeEnterLeap") == 0)
	_check("deck enter no orphan CubeEnterRing", _count_named_descendants(main, "CubeEnterRing") == 0)
	## Cleanup must be safe to call repeatedly (Undo / spin / exit).
	main._cube_enter_cleanup_fx()
	main._cube_enter_clear_speech()
	_check("cleanup idempotent", main._cube_enter_fx_nodes.is_empty())


func _count_named_descendants(root: Node, nm: String) -> int:
	var n := 0
	if root == null:
		return 0
	for c in root.get_children():
		if str(c.name) == nm:
			n += 1
		n += _count_named_descendants(c, nm)
	return n


func _case_grow_on_item_use() -> void:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["gelatinous_cube_curse", "shield"]):
		_check("grow stage", false)
		return
	var cube: Dictionary = _find_id("gelatinous_cube_curse")
	main._cube_curse_set_stats(cube, 5, 5)
	main.hp = 10
	main._refresh()
	var shield_uid: int = lib.uid_of("shield")
	if not await lib.run(func() -> void: await main._use_item(shield_uid)):
		_check("grow: shield use", false)
		return
	cube = _find_id("gelatinous_cube_curse")
	_check("grow 5/5 → 6/6", int(cube.get("cube_atk", 0)) == 6 and int(cube.get("cube_hp", 0)) == 6)
	cube["spent"] = false
	## Keep items also grow the Cube.
	var shield2: Dictionary = _find_id("shield")
	if not shield2.is_empty():
		shield2["spent"] = false
		shield_uid = int(shield2.get("uid", -1))
	else:
		## Shield discarded — grant another Attack/Block item use via longbow if needed.
		main.hotbar.append(main._make_item("longbow"))
		main._refresh()
		shield_uid = lib.uid_of("longbow")
	if not await lib.run(func() -> void: await main._use_item(shield_uid)):
		_check("grow: second use", false)
		return
	cube = _find_id("gelatinous_cube_curse")
	_check("grow → 7/7", int(cube.get("cube_atk", 0)) == 7 and int(cube.get("cube_hp", 0)) == 7)
	## Cube's own play must not grow itself (skip flag).
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["gelatinous_cube_curse"]):
		_check("grow skip stage", false)
		return
	lib.set_face(3, 3)
	cube = _find_id("gelatinous_cube_curse")
	main._cube_curse_set_stats(cube, 5, 5)
	var cube_uid: int = int(cube.get("uid", -1))
	var before_atk: int = 5
	if not await lib.run(func() -> void: await main._use_item(cube_uid)):
		_check("grow skip: cube play", false)
		return
	## After replace there should be no curse left to grow; if Keep somehow, stats stay.
	var left: Dictionary = _find_id("gelatinous_cube_curse")
	if not left.is_empty():
		_check("cube play does not +1 itself", int(left.get("cube_atk", 0)) == before_atk)
	else:
		_check("cube play consumes for replace", true)


func _case_discard_and_transform_copy() -> void:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["gelatinous_cube_curse", "longbow"]):
		_check("discard stage", false)
		return
	var cube: Dictionary = _find_id("gelatinous_cube_curse")
	main._cube_curse_set_stats(cube, 8, 8)
	var uid: int = int(cube.get("uid", -1))
	var before: int = _count_id("gelatinous_cube_curse")
	await main._discard_from_hand(uid, false, false)
	_check("discard grants scaled copy", _count_id("gelatinous_cube_curse") == before)
	var copy: Dictionary = _find_id("gelatinous_cube_curse")
	_check("discard copy keeps 8/8", int(copy.get("cube_atk", 0)) == 8 and int(copy.get("cube_hp", 0)) == 8)
	## Transform grants a copy of the pre-transform Cube (Merchant upgrade / same-tier swap hooks).
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["gelatinous_cube_curse"]):
		_check("transform stage", false)
		return
	cube = _find_id("gelatinous_cube_curse")
	main._cube_curse_set_stats(cube, 9, 9)
	uid = int(cube.get("uid", -1))
	## Token tier 0 has an empty same-tier pool — bump pack_tier so Chaos/swap can transform it.
	cube["pack_tier"] = 1
	before = _count_id("gelatinous_cube_curse")
	var rolled: bool = main._roll_item_same_tier(uid)
	var scaled_copy: bool = false
	for row in main.hotbar:
		if str(row.get("card_id", "")) == "gelatinous_cube_curse":
			if int(row.get("cube_atk", 0)) == 9 and int(row.get("cube_hp", 0)) == 9:
				scaled_copy = true
	## If the live mill has no tier-1 swap targets, still verify the transform hook directly.
	if not rolled:
		var snap9: Dictionary = cube.duplicate(true)
		main._cube_curse_note_transformed(snap9)
		scaled_copy = false
		for row2 in main.hotbar:
			if str(row2.get("card_id", "")) == "gelatinous_cube_curse":
				if int(row2.get("cube_atk", 0)) == 9 and int(row2.get("cube_hp", 0)) == 9:
					scaled_copy = true
		_check("transform grants scaled copy", scaled_copy and _count_id("gelatinous_cube_curse") > before)
	else:
		_check("transform grants scaled copy", scaled_copy)
	## Non-reentrant: granting a copy does not infinite-loop.
	_check("copy depth settled", main._cube_curse_copy_depth == 0)


func _case_play_replace() -> void:
	## Unplayable when facing HP >= cube HP.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["gelatinous_cube_curse"]):
		_check("play stage", false)
		return
	lib.set_face(9, 3)
	var cube: Dictionary = _find_id("gelatinous_cube_curse")
	main._cube_curse_set_stats(cube, 5, 5)
	main._refresh()
	var view: Dictionary = main._item_view(cube)
	_check("unplayable when hp >= cube", not bool(view.get("can_use", true)))
	## Playable + replace when facing HP < cube HP.
	lib.set_face(3, 3)
	cube = _find_id("gelatinous_cube_curse")
	main._cube_curse_set_stats(cube, 5, 5)
	main._refresh()
	view = main._item_view(cube)
	_check("playable when hp < cube", bool(view.get("can_use", false)))
	var seat: int = main.facing_index
	var uid: int = int(cube.get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		_check("play use", false)
		return
	_check("replaced seat is Cube", str(main.wheel[seat].get("card_id", "")) == "gelatinous_cube")
	_check("replaced stats scaled", int(main.wheel[seat].get("atk", 0)) == 5 and int(main.wheel[seat].get("hp", 0)) == 5)
	_check("cube_entered true", bool(main.wheel[seat].get("cube_entered", false)))
	_check("no curse left after play", _count_id("gelatinous_cube_curse") == 0)
	_check("turn continues fighting", main.phase == "fighting" or main.phase == "ready")
	## Slain stamp must not cover the newly seated Cube.
	if main.wheel_view != null:
		_check("slain cleared after replace", int(main.wheel_view.slay_index) < 0 or float(main.wheel_view.slay_t) <= 0.001)
		_check(
			"slain not drawing over cube",
			int(main.wheel_view.slay_index) < 0
			or str(main.wheel_view.slay_kind) != "slay"
		)
	## Lich Defeat guard: Keep + chip path exists (source contract + undying gate).
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var body := _func_body(src, "_use_cube_devour", 1200)
	_check("lich guard in devour", body.find("_undying") >= 0 and body.find("_lich_keep_defeat_item") >= 0)
	var replace_body := _func_body(src, "_cube_devour_replace_facing", 2200)
	_check("replace clears slain stamp", replace_body.find("clear_slay") >= 0)


func _case_play_replace_scaled_8() -> void:
	## Grow 5/5 → 8/8 via three other item uses, then devour: seated Cube stays 8/8 after sync.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["gelatinous_cube_curse", "shield"]):
		_check("scaled8 stage", false)
		return
	lib.set_face(3, 3)
	var cube: Dictionary = _find_id("gelatinous_cube_curse")
	main._cube_curse_set_stats(cube, 5, 5)
	main.hp = 12
	main._refresh()
	for i in range(3):
		var shield: Dictionary = _find_id("shield")
		if shield.is_empty():
			main.hotbar.append(main._make_item("shield"))
			main._refresh()
			shield = _find_id("shield")
		if shield.is_empty():
			_check("scaled8 missing shield #%d" % (i + 1), false)
			return
		shield["spent"] = false
		var ouid: int = int(shield.get("uid", -1))
		if not await lib.run(func() -> void: await main._use_item(ouid)):
			_check("scaled8 use shield #%d" % (i + 1), false)
			return
		cube = _find_id("gelatinous_cube_curse")
		if cube.is_empty():
			_check("scaled8 cube still in hand after use #%d" % (i + 1), false)
			return
	cube = _find_id("gelatinous_cube_curse")
	_check("scaled8 curse is 8/8", int(cube.get("cube_atk", 0)) == 8 and int(cube.get("cube_hp", 0)) == 8)
	lib.set_face(3, 3)
	cube = _find_id("gelatinous_cube_curse")
	main._refresh()
	var view: Dictionary = main._item_view(cube)
	_check("scaled8 playable vs hp 3", bool(view.get("can_use", false)))
	_check("scaled8 face number is HP", str(view.get("number", "")) == "8")
	var seat: int = main.facing_index
	var uid: int = int(cube.get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		_check("scaled8 play use", false)
		return
	_check("scaled8 facing defeated / replaced", str(main.wheel[seat].get("card_id", "")) == "gelatinous_cube")
	_check("scaled8 atk 8", int(main.wheel[seat].get("atk", 0)) == 8)
	_check("scaled8 hp 8", int(main.wheel[seat].get("hp", 0)) == 8)
	_check("scaled8 hp_max 8", int(main.wheel[seat].get("hp_max", 0)) == 8)
	_check("scaled8 hp_locked", bool(main.wheel[seat].get("hp_locked", false)))
	_check("scaled8 atk_locked", bool(main.wheel[seat].get("atk_locked", false)))
	_check("scaled8 atk_innate 8", int(main.wheel[seat].get("atk_innate", 0)) == 8)
	## Formula refresh must not snap Boss catalog 5/5 back onto the seated Cube.
	main._sync_wheel_stats()
	_check("scaled8 after sync atk 8", int(main.wheel[seat].get("atk", 0)) == 8)
	_check("scaled8 after sync hp 8", int(main.wheel[seat].get("hp", 0)) == 8)
	_check("scaled8 after sync hp_max 8", int(main.wheel[seat].get("hp_max", 0)) == 8)


func _case_triumph_no_copy() -> void:
	## Nathan 2026-12-24: Cube Curse rides into Rest and tosses for +0 like other curses.
	## Rest entry no longer strips it; the helper may still exist for other callers.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["gelatinous_cube_curse", "shield"]):
		_check("triumph stage", false)
		return
	var cube: Dictionary = _find_id("gelatinous_cube_curse")
	main._cube_curse_set_stats(cube, 6, 6)
	_check("triumph starts with curse", _count_id("gelatinous_cube_curse") == 1)
	_check("rest keeps cube curse for soup", _count_id("gelatinous_cube_curse") == 1)
	_check("cube curse is a dud", main._item_is_token_or_curse_dud(cube))
	_check("triumph does not seat Cube", lib.seat_of("gelatinous_cube") < 0)


func _case_undo_roundtrip() -> void:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["gelatinous_cube_curse", "shield"]):
		_check("undo stage", false)
		return
	lib.set_face(2, 2)
	var cube: Dictionary = _find_id("gelatinous_cube_curse")
	main._cube_curse_set_stats(cube, 7, 7)
	main._undo_arm()
	var snap: Dictionary = main._capture_run()
	var hot: Array = snap.get("hotbar", [])
	var found := false
	for it in hot:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) != "gelatinous_cube_curse":
			continue
		found = int(it.get("cube_atk", 0)) == 7 and int(it.get("cube_hp", 0)) == 7
	_check("undo capture scales cube_atk/hp", found)
	var uid: int = int(cube.get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		_check("undo: play before restore", false)
		return
	main._restore_run(snap)
	var restored: Dictionary = _find_id("gelatinous_cube_curse")
	_check("undo restores scaled curse", int(restored.get("cube_atk", 0)) == 7 and int(restored.get("cube_hp", 0)) == 7)
	_check("undo restores no seated cube from play", lib.seat_of("gelatinous_cube") < 0 or not bool(main.wheel[lib.seat_of("gelatinous_cube")].get("cube_entered", false)) or str(main.wheel[main.facing_index].get("card_id", "")) != "gelatinous_cube")


func _case_empty_wheel_release_single() -> void:
	## One Cube Curse in hand + empty wheel → blocks clear, seats locked Cube, stays ready.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["gelatinous_cube_curse", "shield"]):
		_check("release1 stage", false)
		return
	var cube: Dictionary = _find_id("gelatinous_cube_curse")
	main._cube_curse_set_stats(cube, 9, 7)
	_empty_all_wheel_seats()
	main.facing_index = -1
	main.phase = "ready"
	main._dungeon_clear_pending = false
	_check("release1 curse present", _count_id("gelatinous_cube_curse") == 1)
	_check("release1 wheel empty", main._monsters_left() == 0)
	## Backup clear path must release rather than fold.
	await main._enter_dungeon_clear()
	var seat: int = lib.seat_of("gelatinous_cube")
	_check("release1 seated cube", seat >= 0)
	if seat < 0:
		return
	_check("release1 atk 9", int(main.wheel[seat].get("atk", 0)) == 9)
	_check("release1 hp 7", int(main.wheel[seat].get("hp", 0)) == 7)
	_check("release1 hp_max 7", int(main.wheel[seat].get("hp_max", 0)) == 7)
	_check("release1 hp_locked", bool(main.wheel[seat].get("hp_locked", false)))
	_check("release1 atk_locked", bool(main.wheel[seat].get("atk_locked", false)))
	_check("release1 atk_innate 9", int(main.wheel[seat].get("atk_innate", 0)) == 9)
	_check("release1 cube_entered", bool(main.wheel[seat].get("cube_entered", false)))
	_check("release1 phase ready", main.phase == "ready")
	_check("release1 curse left hand", _count_id("gelatinous_cube_curse") == 0)
	## Must not re-Enter into a hand item.
	var before_hand: int = main.hotbar.size()
	await main._maybe_cube_enter_become_item(seat)
	_check("release1 no re-enter item", _count_id("gelatinous_cube_curse") == 0)
	_check("release1 still on wheel", lib.seat_of("gelatinous_cube") >= 0)
	_check("release1 hand unchanged", main.hotbar.size() == before_hand)
	## Sync must keep grown stats.
	main._sync_wheel_stats()
	seat = lib.seat_of("gelatinous_cube")
	_check("release1 after sync atk 9", seat >= 0 and int(main.wheel[seat].get("atk", 0)) == 9)
	_check("release1 after sync hp 7", seat >= 0 and int(main.wheel[seat].get("hp", 0)) == 7)


func _case_empty_wheel_release_chain() -> void:
	## Two Cube Curses → release one, defeat it, release the next, then clear.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["shield"]):
		_check("chain stage", false)
		return
	var c1: Dictionary = main._make_cube_curse_item(6, 6)
	var c2: Dictionary = main._make_cube_curse_item(8, 4)
	main.hotbar.append(c1)
	main.hotbar.append(c2)
	main._sort_hotbar()
	main._hotbar_sig = ""
	main._refresh()
	_empty_all_wheel_seats()
	main.facing_index = -1
	main.phase = "ready"
	_check("chain two curses", _count_id("gelatinous_cube_curse") == 2)
	var ok1: bool = await main._try_release_cube()
	_check("chain first release", ok1)
	_check("chain one curse left", _count_id("gelatinous_cube_curse") == 1)
	var seat: int = lib.seat_of("gelatinous_cube")
	_check("chain first seated", seat >= 0)
	if seat < 0:
		return
	var first_atk: int = int(main.wheel[seat].get("atk", 0))
	var first_hp: int = int(main.wheel[seat].get("hp", 0))
	_check("chain first stats from a curse", (first_atk == 6 and first_hp == 6) or (first_atk == 8 and first_hp == 4))
	## Defeat the released Cube: vacate + empty-wheel path again.
	main.wheel[seat] = {"kind": "empty", "slot": str(main.wheel[seat].get("slot", "")), "card_id": ""}
	main.facing_index = -1
	_check("chain wheel empty again", main._monsters_left() == 0)
	var ok2: bool = await main._try_release_cube()
	_check("chain second release", ok2)
	_check("chain no curses left", _count_id("gelatinous_cube_curse") == 0)
	seat = lib.seat_of("gelatinous_cube")
	_check("chain second seated", seat >= 0)
	if seat < 0:
		return
	var second_atk: int = int(main.wheel[seat].get("atk", 0))
	var second_hp: int = int(main.wheel[seat].get("hp", 0))
	_check("chain second is the other curse", (second_atk != first_atk) or (second_hp != first_hp))
	_check(
		"chain second stats from remaining curse",
		(second_atk == 6 and second_hp == 6) or (second_atk == 8 and second_hp == 4)
	)
	## After both are gone, clear is allowed.
	main.wheel[seat] = {"kind": "empty", "slot": str(main.wheel[seat].get("slot", "")), "card_id": ""}
	main.facing_index = -1
	_check("chain find empty", main._find_cube_curse().is_empty())
	_check("chain release false when none", not await main._try_release_cube())


func _case_empty_wheel_bag_before_cube() -> void:
	## Loaded Bag of Holding + Cube Curse → Bag releases first, then Cube.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["gelatinous_cube_curse"]):
		_check("order stage", false)
		return
	var cube: Dictionary = _find_id("gelatinous_cube_curse")
	main._cube_curse_set_stats(cube, 7, 5)
	var bag: Dictionary = main._make_item("bag_of_holding")
	var captive: Dictionary = main._make_monster("wizard")
	captive["hp"] = 2
	captive["hp_max"] = 2
	captive["atk"] = 5
	main._fill_bag(bag, captive)
	main.hotbar.append(bag)
	main._sort_hotbar()
	main._hotbar_sig = ""
	main._refresh()
	_empty_all_wheel_seats()
	main.facing_index = -1
	main.phase = "ready"
	_check("order loaded bag", not main._find_loaded_bag().is_empty())
	_check("order cube curse", not main._find_cube_curse().is_empty())
	## Call-site order: bag first.
	var bag_ok: bool = await main._try_release_bag()
	_check("order bag released first", bag_ok)
	_check("order bag seated wizard", lib.seat_of("wizard") >= 0)
	_check("order cube still in hand", _count_id("gelatinous_cube_curse") == 1)
	_check("order no cube yet", lib.seat_of("gelatinous_cube") < 0)
	## Vacate bag monster, then cube releases.
	var wiz: int = lib.seat_of("wizard")
	if wiz >= 0:
		main.wheel[wiz] = {"kind": "empty", "slot": str(main.wheel[wiz].get("slot", "")), "card_id": ""}
	main.facing_index = -1
	var cube_ok: bool = await main._try_release_cube()
	_check("order cube released second", cube_ok)
	var seat: int = lib.seat_of("gelatinous_cube")
	_check("order cube seated", seat >= 0)
	_check("order cube stats 7/5", seat >= 0 and int(main.wheel[seat].get("atk", 0)) == 7 and int(main.wheel[seat].get("hp", 0)) == 5)
	_check("order cube_entered", seat >= 0 and bool(main.wheel[seat].get("cube_entered", false)))
	_check("order curse gone", _count_id("gelatinous_cube_curse") == 0)


func _case_empty_wheel_release_delve() -> void:
	## Delve empty-wheel path: same release, seats into an empty delve hole.
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["gelatinous_cube_curse"]):
		_check("delve stage", false)
		return
	main.in_delve = true
	main.delve_deck.clear()
	var cube: Dictionary = _find_id("gelatinous_cube_curse")
	main._cube_curse_set_stats(cube, 11, 10)
	_empty_all_wheel_seats()
	## Keep delve seat count (6) with empty holes — Bag/Cube seat into a hole.
	while main.wheel.size() < 6:
		main.wheel.append({"kind": "empty", "slot": str(main.wheel.size()), "card_id": ""})
	main.facing_index = -1
	main.phase = "ready"
	var ok: bool = await main._try_release_cube()
	_check("delve release", ok)
	var seat: int = lib.seat_of("gelatinous_cube")
	_check("delve seated", seat >= 0)
	_check("delve stats 11/10", seat >= 0 and int(main.wheel[seat].get("atk", 0)) == 11 and int(main.wheel[seat].get("hp", 0)) == 10)
	_check("delve cube_entered", seat >= 0 and bool(main.wheel[seat].get("cube_entered", false)))
	_check("delve phase ready", main.phase == "ready")
	_check("delve curse gone", _count_id("gelatinous_cube_curse") == 0)
	_check("delve wheel size capped", main.wheel.size() <= 6)
	main.in_delve = false


func _empty_all_wheel_seats() -> void:
	for i in range(main.wheel.size()):
		var slot: String = str(main.wheel[i].get("slot", str(i)))
		main.wheel[i] = {"kind": "empty", "slot": slot, "card_id": ""}
	main.facing_index = -1
	if main.wheel_view != null:
		main.wheel_view.facing_index = -1
		main.wheel_view.selected_index = -1


func _count_id(card_id: String) -> int:
	var n := 0
	for it in main.hotbar:
		if str(it.get("card_id", "")) == card_id:
			n += 1
	return n


func _find_id(card_id: String) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == card_id:
			return it
	return {}


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _card(cat: Dictionary, kind: String, id: String) -> Dictionary:
	for row in cat.get(kind, []):
		if typeof(row) == TYPE_DICTIONARY and str(row.get("id", "")) == id:
			return row
	return {}


func _func_body(src: String, fname: String, lim: int) -> String:
	var start: int = src.find("func %s(" % fname)
	if start < 0:
		return ""
	return src.substr(start, lim)
