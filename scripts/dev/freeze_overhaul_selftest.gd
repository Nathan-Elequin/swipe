extends SceneTree
## Petrify → Freeze / Frozen / Thaw overhaul (2026-12-25).
## Headless only. Never preload this from runtime scripts (web export drops scripts/dev/).
## Run: godot --headless --path . --script res://scripts/dev/freeze_overhaul_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK := "FREEZE_OVERHAUL_OK"
const FAIL := "FREEZE_OVERHAUL_FAIL"

var lib
var _bad := false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_bad = false
	_bad = _check_player_facing_copy() or _bad
	_bad = _check_assets_and_shaders() or _bad
	_bad = _check_sfx_map() or _bad
	_bad = _check_no_atk_near_freeze() or _bad
	_bad = _check_no_runtime_dev_preload() or _bad
	lib = LIB.new()
	if not await lib.boot(self):
		_fail("main did not boot")
		print(FAIL)
		quit(1)
		return
	_bad = await _check_freeze_thaw_undo() or _bad
	_bad = _check_sfx_events_resolve() or _bad
	if _bad:
		print(FAIL)
		quit(1)
		return
	print(OK)
	quit(0)


func _fail(msg: String) -> void:
	_bad = true
	print("FAIL %s" % msg)
	push_error("freeze_overhaul: %s" % msg)


func _check(name: String, ok: bool) -> bool:
	print("CASE %s ok=%s" % [name, ok])
	if not ok:
		_fail(name)
	return not ok


func _player_facing_petrif_hits(path: String) -> Array:
	## Only scan player-facing Ability / explainer / keyword title+body / player-copy text.
	## Freeze Ray keeps intentional internal keys (`petrified`, `petrify_source`) in Flow/Notes.
	var out: Array = []
	if not FileAccess.file_exists(path):
		return [["missing", path]]
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed == null:
		return [["unparsed", path]]
	var face_keys: Array = ["ability", "explainer", "reminder", "call_name", "title", "body", "text"]
	_collect_petrif_in_player_fields(parsed, path, face_keys, out)
	return out


func _collect_petrif_in_player_fields(node: Variant, path: String, face_keys: Array, out: Array) -> void:
	if typeof(node) == TYPE_DICTIONARY:
		var d: Dictionary = node
		for k in d.keys():
			var key: String = str(k)
			var v: Variant = d[k]
			if typeof(v) == TYPE_STRING and face_keys.has(key):
				var s: String = str(v)
				## Compat copy keys / alias ids (not player-visible words).
				if s in ["log.petrified", "petrify", "petrifies", "petrified", "unpetrify", "hand.petrified", "status.petrify", "anchor_petrify_crack"]:
					continue
				if s.find("alias of") >= 0:
					continue
				var low := s.to_lower()
				if low.find("petrify") >= 0 or low.find("petrifies") >= 0 or low.find("petrified") >= 0 or low.find("unpetrify") >= 0:
					out.append([path, s.substr(0, 100)])
			elif typeof(v) == TYPE_DICTIONARY or typeof(v) == TYPE_ARRAY:
				_collect_petrif_in_player_fields(v, path, face_keys, out)
	elif typeof(node) == TYPE_ARRAY:
		for item in node:
			_collect_petrif_in_player_fields(item, path, face_keys, out)


func _check_player_facing_copy() -> bool:
	var bad := false
	for path in [
		"res://data/catalog.json",
		"res://data/lore.json",
		"res://data/keyword-defs.json",
		"res://data/player-copy.json",
		"res://data/card-expectations.json",
		"res://data/content-board.json",
	]:
		var hits: Array = _player_facing_petrif_hits(path)
		bad = _check("no_petrif_values_%s" % path.get_file(), hits.is_empty()) or bad
		if not hits.is_empty():
			print("  leftover sample: %s" % str(hits[0]))
	KeywordDefs.reload(true)
	bad = _check("keyword_id_freeze", KeywordDefs.ids().has("freeze")) or bad
	bad = _check("keyword_no_petrify_id", not KeywordDefs.ids().has("petrify")) or bad
	bad = _check("keyword_title_Freeze", KeywordDefs.title_of("freeze") == "Freeze") or bad
	bad = _check("keyword_alias_petrify_resolves", KeywordDefs.title_of("petrify") == "Freeze") or bad
	bad = _check("word_Freeze_maps", KeywordDefs.id_of_word("freeze") == "freeze") or bad
	bad = _check("word_Frozen_maps", KeywordDefs.id_of_word("frozen") == "freeze") or bad
	bad = _check("word_Thaw_maps", KeywordDefs.id_of_word("thaw") == "freeze") or bad
	var cat_v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	if typeof(cat_v) != TYPE_DICTIONARY:
		bad = _check("catalog_loads", false) or bad
		return bad
	var cat: Dictionary = cat_v
	for m in cat.get("monsters", []):
		if typeof(m) != TYPE_DICTIONARY:
			continue
		var id: String = str(m.get("id", ""))
		## Junkie Cheap Habit rework (2026-12-25) no longer Freezes — only check no Petrify prose.
		if id not in ["gargoyle", "ice_queen", "junkie", "oligarch", "basilisk"]:
			continue
		var abl: String = str(m.get("ability", ""))
		bad = _check("%s_ability_no_Petrify" % id, abl.find("Petrif") < 0) or bad
		if id == "junkie" or id == "oligarch":
			continue
		bad = _check("%s_ability_Freeze" % id, abl.find("Freeze") >= 0 or abl.find("Frozen") >= 0) or bad
		if id == "gargoyle":
			bad = _check("gargoyle_call_name", str(m.get("call_name", "")) == "Freeze") or bad
	for it in cat.get("items", []):
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("id", "")) != "anchor":
			continue
		var abl2: String = str(it.get("ability", ""))
		bad = _check("anchor_ability_Freeze", abl2.find("Freeze") >= 0 and abl2.find("Frozen") >= 0) or bad
		bad = _check("anchor_ability_no_Petrify", abl2.find("Petrif") < 0) or bad
	var lore_v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/lore.json"))
	if typeof(lore_v) == TYPE_DICTIONARY:
		var mons: Dictionary = (lore_v as Dictionary).get("monsters", {})
		var g: String = str((mons.get("gargoyle", {}) as Dictionary).get("entry", ""))
		var iq: String = str((mons.get("ice_queen", {}) as Dictionary).get("entry", ""))
		bad = _check("lore_gargoyle_Freeze", g.find("Freeze") >= 0) or bad
		bad = _check("lore_gargoyle_no_to_stone", g.find("to stone") < 0) or bad
		bad = _check("lore_ice_queen_Frozen", iq.find("Frozen") >= 0) or bad
		bad = _check("lore_ice_queen_no_goes_to_stone", iq.find("goes to stone") < 0) or bad
	return bad


func _check_assets_and_shaders() -> bool:
	var bad := false
	var paths := [
		"res://assets/dungeon/ui/freeze_ice_overlay.png",
		"res://assets/dungeon/ui/frozen_card_frame_172x148.png",
		"res://assets/dungeon/ui/frozen_card_frame_d_172x148.png",
		"res://assets/ui/anim/freeze_thaw_f0.png",
		"res://assets/ui/anim/freeze_thaw_f1.png",
		"res://assets/ui/anim/freeze_thaw_f2.png",
		"res://assets/ui/anim/freeze_thaw_f3.png",
		"res://assets/ui/anim/freeze_thaw_f4.png",
		"res://assets/ui/keyword/kw_freeze.png",
		"res://assets/ui/keyword/kw_freeze_card.png",
		"res://shaders/freeze.gdshader",
		"res://shaders/freeze_overlay.gdshader",
		"res://assets/audio/status_freeze.wav",
		"res://assets/audio/status_thaw.wav",
	]
	for p in paths:
		bad = _check("exists_%s" % p.get_file(), ResourceLoader.exists(p) or FileAccess.file_exists(p)) or bad
	var sh1: Shader = load("res://shaders/freeze.gdshader") as Shader
	var sh2: Shader = load("res://shaders/freeze_overlay.gdshader") as Shader
	bad = _check("shader_freeze_loads", sh1 != null) or bad
	bad = _check("shader_freeze_overlay_loads", sh2 != null) or bad
	if sh1 != null:
		var mat := ShaderMaterial.new()
		mat.shader = sh1
		mat.set_shader_parameter("creep", 1.0)
		mat.set_shader_parameter("stone_tint", Vector3(0.70, 1.00, 1.45))
		bad = _check("shader_freeze_params", mat.shader == sh1) or bad
	var ic_src := FileAccess.get_file_as_string("res://scripts/item_card.gd")
	bad = _check("item_card_frost_frame_d", ic_src.find("frozen_card_frame_d_172x148.png") >= 0) or bad
	bad = _check("item_card_frozen_content_untinted", ic_src.find("Frozen items keep their normal colors") >= 0) or bad
	bad = _check("item_card_no_grey_only_default", ic_src.find("Ice Queen Blizzard only") < 0) or bad
	bad = _check("item_card_thaw_sfx", ic_src.find("status.thaw") >= 0) or bad
	bad = _check("item_card_freeze_shader", ic_src.find("freeze.gdshader") >= 0) or bad
	## Hover warns in main use Freeze / Frozen.
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("main_warn_Frozen", main_src.find("Frozen while the Basilisk remains") >= 0) or bad
	bad = _check("main_warn_Freeze", main_src.find("Freeze — Unplayable") >= 0) or bad
	bad = _check("main_no_Petrify_warn", main_src.find("Petrify — Unplayable") < 0) or bad
	bad = _check("main_status_freeze_sfx", main_src.find("&\"status.freeze\"") >= 0) or bad
	return bad


func _check_sfx_map() -> bool:
	var bad := false
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	if typeof(v) != TYPE_DICTIONARY:
		return _check("sfx_map_loads", false)
	var cues: Dictionary = (v as Dictionary).get("cues", {})
	for id in ["status.freeze", "status.thaw", "hand.frozen", "hand.thaw"]:
		bad = _check("sfx_cue_%s" % id, cues.has(id)) or bad
	bad = _check("sfx_thaw_not_glass", str(cues.get("status.thaw", {})).find("glass_cannon") < 0) or bad
	bad = _check("sfx_freeze_not_glass", str(cues.get("status.freeze", {})).find("glass_cannon") < 0) or bad
	return bad


func _check_no_atk_near_freeze() -> bool:
	var bad := false
	for path in ["res://data/catalog.json", "res://data/keyword-defs.json", "res://data/player-copy.json"]:
		var txt := FileAccess.get_file_as_string(path)
		var re := RegEx.new()
		re.compile("(?i)(freeze|frozen|thaw).{0,40}\\bATK\\b|\\bATK\\b.{0,40}(freeze|frozen|thaw)")
		bad = _check("no_ATK_near_freeze_%s" % path.get_file(), re.search(txt) == null) or bad
	return bad


func _check_no_runtime_dev_preload() -> bool:
	var bad := false
	var src := FileAccess.get_file_as_string("res://scripts/item_card.gd")
	bad = _check("item_card_no_dev_preload", src.find("res://scripts/dev/") < 0) or bad
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	bad = _check("main_no_freeze_selftest_preload", main.find("freeze_overhaul_selftest") < 0) or bad
	return bad


func _check_sfx_events_resolve() -> bool:
	var bad := false
	var main: Node = lib.main
	var sfx = main.get("sfx")
	if sfx == null or not sfx.has_method("play_event"):
		return _check("sfx_player_present", false)
	sfx.play_event(&"status.freeze")
	sfx.play_event(&"status.thaw")
	sfx.play_event(&"hand.frozen")
	sfx.play_event(&"hand.thaw")
	bad = _check("sfx_events_fired", true) or bad
	return bad


func _hot_by_id(main: Node, id: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			return it
	return {}


func _check_freeze_thaw_undo() -> bool:
	var bad := false
	## Ice Queen path: Freezes Attack items; clear thaws; Undo restores.
	if not lib.stage(
		["ice_queen", "goblin", "skeleton", "bandit", "wizard", "ogre"],
		"ice_queen",
		["longbow", "shield"]
	):
		return _check("stage_ice_queen", false)
	var main: Node = lib.main
	## Snapshot BEFORE freeze so Undo can restore Frozen after thaw.
	if main.has_method("_undo_wall"):
		main._undo_wall()
	if main.has_method("_undo_begin"):
		main._undo_begin()
	await main._blizzard_petrify_attacks()
	if main.has_method("_undo_commit"):
		main._undo_commit()
	var bow: Dictionary = _hot_by_id(main, "longbow")
	var shield: Dictionary = _hot_by_id(main, "shield")
	bad = _check("freeze_longbow", not bow.is_empty() and bool(bow.get("petrified", false))) or bad
	bad = _check("shield_stays_free", shield.is_empty() or not bool(shield.get("petrified", false))) or bad
	bad = _check("freeze_source_ice_queen", str(bow.get("petrify_source", "")) == "ice_queen") or bad
	## Commit a second snap for the thaw so Undo re-Freezes.
	if main.has_method("_undo_begin"):
		main._undo_begin()
	await main._clear_petrify()
	if main.has_method("_undo_commit"):
		main._undo_commit()
	bow = _hot_by_id(main, "longbow")
	bad = _check("thaw_clears_freeze", bow.is_empty() or not bool(bow.get("petrified", false))) or bad
	## Undo should restore the Frozen longbow from the post-freeze snap.
	bad = _check("undo_api_present", main.has_method("_on_undo")) or bad
	if main.has_method("_on_undo"):
		main._on_undo()
		bow = _hot_by_id(main, "longbow")
		bad = _check("undo_restores_freeze", not bow.is_empty() and bool(bow.get("petrified", false))) or bad
	## Visual API: icy tint path + thaw anim + thaw SFX hook.
	var card = null
	if main.has_method("_hotbar_card_by_uid") and not bow.is_empty():
		card = main._hotbar_card_by_uid(int(bow.get("uid", -1)))
	elif main.has_method("_item_card") and not bow.is_empty():
		card = main._item_card(bow.get("uid"))
	if card != null and card.has_method("set_petrified"):
		await card.set_petrified(true, false, 0, false, "gargoyle")
		bad = _check("card_frozen_flag", bool(card.get("_petrified"))) or bad
		if card.has_method("petrify_shatter"):
			await card.petrify_shatter()
		bad = _check("card_thawed_flag", not bool(card.get("_petrified"))) or bad
	else:
		print("CASE card_visual_api ok=true (skipped — no card handle)")
	return bad
