extends SceneTree
## Blightblade: Attack 1 + aimed Monster's Poison (read-only). Discard after Use.
## Covers 0 Poison, Poison bonus, Poison unchanged, Bodyguard redirect uses aimed Poison,
## Pixel asset loading, venom flare/SFX only when Poison adds damage, and no Poison status cues.
## Run: godot --headless --path . --script res://scripts/dev/blightblade_selftest.gd
## Expect BLIGHTBLADE_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

const ABILITY := "Attack 1, plus Attack equal to the Monster's Poison."
const EXPLAINER := "(1 + Poison)"

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("BLIGHTBLADE_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, _contracts())
	code = maxi(code, _assets())
	code = maxi(code, await _venom_layer_gated())
	code = maxi(code, await _zero_poison_attack_1())
	code = maxi(code, await _poison_bonus_unchanged())
	code = maxi(code, await _bodyguard_uses_aimed_poison())
	if code != 0:
		print("BLIGHTBLADE_FAIL")
		quit(code)
		return
	print("BLIGHTBLADE_OK")
	quit(0)


func _contracts() -> int:
	var failed := 0
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	failed += _check(
		"item_ops_blightblade",
		src.find('"blightblade": {"kind": "atk_1_poison"}') >= 0
	)
	failed += _check("view_arm", src.find('"atk_1_poison":') >= 0)
	failed += _check(
		"use_match_arm",
		src.find('"atk_1_poison"') >= 0 and src.find("atk_7_hp\", \"atk_1_poison\"") >= 0
	)
	failed += _check(
		"read_poison_only",
		_func_body(src, "_item_view").find("atk_1_poison") >= 0
		and _match_arm_body(src, "_item_view", "atk_1_poison").find("_poison_of(") >= 0
		and _match_arm_body(src, "_item_view", "atk_1_poison").find("_add_monster_poison") < 0
		and _match_arm_body(src, "_item_view", "atk_1_poison").find("poison_tick") < 0
	)
	failed += _check(
		"rule_equation",
		_match_arm_body(src, "_item_rule", "atk_1_poison").find("Poison") >= 0
	)
	failed += _check(
		"strike_calls_juice",
		_func_body(src, "_play_item_strike_fx").find('cid == "blightblade"') >= 0
		and _func_body(src, "_play_item_strike_fx").find("blightblade_strike") >= 0
	)
	var art_src := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	failed += _check(
		"strike_stem_slash_fx",
		art_src.find('"blightblade": "blightblade_slash_fx"') >= 0
	)
	failed += _check(
		"item_png_wired",
		art_src.find('"blightblade": "res://assets/dungeon/items/blightblade.png"') >= 0
	)
	failed += _check(
		"fx_dir_blightblade",
		art_src.find('"res://assets/dungeon/fx/items/blightblade"') >= 0
	)
	var juice := FileAccess.get_file_as_string("res://scripts/fx/juice_items.gd")
	failed += _check("juice_fn", juice.find("func blightblade_strike") >= 0)
	failed += _check(
		"venom_gated_on_bonus",
		juice.find("if bonus > 0:") >= 0
		and juice.find('item.hit.blightblade_venom') >= 0
		and juice.find("blightblade_venom_flare") >= 0
	)
	var juice_body := _blightblade_juice_body(juice)
	failed += _check(
		"no_poison_status_in_juice",
		juice_body.find("status.poison_apply") < 0
		and juice_body.find("status.poison_tick") < 0
		and juice_body.find("status.poison_clear") < 0
		and juice_body.find("&\"status.poison") < 0
		and juice_body.find("\"status.poison") < 0
	)
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var ops: Dictionary = _catalog_ops(cat, "blightblade")
	failed += _check("catalog_ops_kind", str(ops.get("kind", "")) == "atk_1_poison")
	failed += _check("catalog_pool2", int(_catalog_field(cat, "blightblade", "pool")) == 2)
	failed += _check("catalog_tier1", int(_catalog_field(cat, "blightblade", "tier")) == 1)
	failed += _check("catalog_count1", int(_catalog_field(cat, "blightblade", "count")) == 1)
	failed += _check("catalog_atk_color", str(_catalog_field(cat, "blightblade", "card_color")) == "atk")
	failed += _check("catalog_rarity", str(_catalog_field(cat, "blightblade", "rarity")) == "uncommon")
	failed += _check("catalog_ability", str(_catalog_field(cat, "blightblade", "ability")) == ABILITY)
	failed += _check("catalog_explainer", str(_catalog_field(cat, "blightblade", "explainer")) == EXPLAINER)
	failed += _check("catalog_no_atk_token", str(_catalog_field(cat, "blightblade", "ability")).find("ATK") < 0)
	failed += _check("catalog_explainer_no_atk", str(_catalog_field(cat, "blightblade", "explainer")).find("ATK") < 0)
	var flags: Dictionary = {}
	var flags_v: Variant = _catalog_field(cat, "blightblade", "flags")
	if typeof(flags_v) == TYPE_DICTIONARY:
		flags = flags_v
	failed += _check("catalog_art_true", bool(flags.get("art", false)) == true)
	var run: Dictionary = _load_json("res://data/runtime.json")
	failed += _check("runtime_live", (run.get("items", []) as Array).has("blightblade"))
	var sfx: Dictionary = _load_json("res://data/sfx-map.json")
	var lookup: Dictionary = sfx.get("lookup", {}).get("card_id", {}).get("blightblade", {})
	failed += _check("sfx_lookup_use", str(lookup.get("use", "")) == "item.use.blightblade")
	failed += _check("sfx_lookup_hit", str(lookup.get("hit", "")) == "item.hit.blightblade_venom")
	failed += _check("sfx_cue_use", sfx.get("cues", {}).has("item.use.blightblade"))
	failed += _check("sfx_cue_hit", sfx.get("cues", {}).has("item.hit.blightblade_venom"))
	failed += _check(
		"sfx_hit_file",
		str((sfx.get("cues", {}).get("item.hit.blightblade_venom", {}) as Dictionary).get("files", [])).find(
			"item_hit_blightblade_venom"
		) >= 0
	)
	## Cue files must be Blightblade stems — never a Poison status stream.
	var use_files: Array = (sfx.get("cues", {}).get("item.use.blightblade", {}) as Dictionary).get("files", [])
	var hit_files: Array = (sfx.get("cues", {}).get("item.hit.blightblade_venom", {}) as Dictionary).get("files", [])
	failed += _check(
		"no_poison_status_on_use_cue",
		str(use_files) == str(["item_use_blightblade"])
	)
	failed += _check(
		"no_poison_status_on_hit_cue",
		str(hit_files) == str(["item_hit_blightblade_venom"])
	)
	if failed == 0:
		print("  ok  contracts")
	return failed


func _assets() -> int:
	var failed := 0
	failed += _check("icon_png", FileAccess.file_exists("res://assets/dungeon/items/blightblade.png"))
	failed += _check(
		"flourish_f0",
		FileAccess.file_exists("res://assets/dungeon/anim/items/blightblade_flourish_f0.png")
	)
	failed += _check(
		"slash_fx_f0",
		FileAccess.file_exists("res://assets/dungeon/fx/items/blightblade/blightblade_slash_fx_f0.png")
	)
	failed += _check(
		"venom_flare_f0",
		FileAccess.file_exists("res://assets/dungeon/fx/items/blightblade/blightblade_venom_flare_f0.png")
	)
	failed += _check(
		"slash_portrait_f0",
		FileAccess.file_exists("res://assets/dungeon/anim/slash/blightblade_slash_f0.png")
	)
	failed += _check("sfx_use_ogg", FileAccess.file_exists("res://assets/audio/item_use_blightblade.ogg"))
	failed += _check(
		"sfx_venom_ogg",
		FileAccess.file_exists("res://assets/audio/item_hit_blightblade_venom.ogg")
	)
	## Runtime loaders must resolve strike + venom stems when art is booted.
	var main: Node = lib.main
	if main == null or main.art == null:
		failed += _fail("assets: main.art missing")
	else:
		var strike: Array = main.art.item_strike_frames("blightblade")
		failed += _check("strike_frames_ge5", strike.size() >= 5)
		var flourish: Array = main.art.fx_frames("blightblade_flourish")
		failed += _check("flourish_frames_ge5", flourish.size() >= 5)
		var venom: Array = main.art.fx_frames("blightblade_venom_flare")
		failed += _check("venom_frames_ge5", venom.size() >= 5)
		var icon: Texture2D = main.art.item_tex("blightblade")
		failed += _check("item_tex_loaded", icon != null)
	if failed == 0:
		print("  ok  assets")
	return failed


func _venom_layer_gated() -> int:
	## Call juice directly (strike FX needs a visible combat stage; selftests often skip it).
	const JUICE_ITEMS := preload("res://scripts/fx/juice_items.gd")
	var main: Node = lib.main
	if main == null:
		return _fail("venom: main missing")
	var recorder := {"cues": []}
	var probe := _SfxProbe.new(recorder)
	var real_sfx = main.sfx
	main.sfx = probe
	await JUICE_ITEMS.blightblade_strike(main, Vector2(100, 100), main.art, 0, Vector2(40, 140))
	var zero_cues: Array = (recorder["cues"] as Array).duplicate()
	recorder["cues"].clear()
	await JUICE_ITEMS.blightblade_strike(main, Vector2(100, 100), main.art, 3, Vector2(40, 140))
	var bonus_cues: Array = (recorder["cues"] as Array).duplicate()
	main.sfx = real_sfx
	if zero_cues.has("item.hit.blightblade_venom"):
		return _fail("venom: 0 Poison must not play venom layer, got %s" % str(zero_cues))
	if not bonus_cues.has("item.hit.blightblade_venom"):
		return _fail("venom: Poison bonus must play venom layer, got %s" % str(bonus_cues))
	for bad in ["status.poison_apply", "status.poison_tick", "status.poison_clear"]:
		if zero_cues.has(bad) or bonus_cues.has(bad):
			return _fail("venom: must never fire Poison status cues, got zero=%s bonus=%s" % [str(zero_cues), str(bonus_cues)])
	print("  ok  venom_layer_gated")
	return 0


class _SfxProbe extends RefCounted:
	var box: Dictionary

	func _init(recorder: Dictionary) -> void:
		box = recorder

	func play_event(cue: StringName) -> void:
		(box["cues"] as Array).append(String(cue))


func _zero_poison_attack_1() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["blightblade"]):
		return _fail("zero: stage")
	var main: Node = lib.main
	var face: int = main.facing_index
	_lock_hp(main, face, 10)
	main.wheel[face]["poison"] = 0
	main.wheel[face]["poisoned"] = false
	main._refresh()
	var view: Dictionary = main._item_view(_find(main, "blightblade"))
	if int(view.get("n", -1)) != 1:
		return _fail("zero: hotbar n want 1, got %s" % str(view.get("n")))
	if not bool(view.get("can_use", false)):
		return _fail("zero: can_use must be true at 0 Poison")
	## Source contract: venom flare/SFX only when bonus > 0 — 0 Poison skips them.
	var juice := FileAccess.get_file_as_string("res://scripts/fx/juice_items.gd")
	var body := _blightblade_juice_body(juice)
	if body.find("if bonus > 0:") < 0:
		return _fail("zero: venom must be gated on bonus > 0")
	var uid: int = int(_find(main, "blightblade").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("zero: use stuck")
	if int(main.wheel[face].get("hp", -1)) != 9:
		return _fail("zero: facing should take Attack 1 (10→9), got %d" % int(main.wheel[face].get("hp", -1)))
	if main._poison_of(main.wheel[face]) != 0:
		return _fail("zero: Poison must stay 0, got %d" % main._poison_of(main.wheel[face]))
	if not _find(main, "blightblade").is_empty():
		return _fail("zero: Blightblade should discard after Use")
	print("  ok  zero_poison_attack_1")
	return 0


func _poison_bonus_unchanged() -> int:
	if not lib.stage(["golem", "wizard", "golem", "wizard", "golem", "wizard"], "golem", ["blightblade"]):
		return _fail("bonus: stage")
	var main: Node = lib.main
	var face: int = main.facing_index
	_lock_hp(main, face, 12)
	main.wheel[face]["poison"] = 3
	main.wheel[face]["poisoned"] = true
	main._refresh()
	var view: Dictionary = main._item_view(_find(main, "blightblade"))
	if int(view.get("n", -1)) != 4:
		return _fail("bonus: hotbar n want 4 (1+3), got %s" % str(view.get("n")))
	var rule: Dictionary = main._item_rule(_find(main, "blightblade"))
	## Inspect clears equation (Ability body carries the live line); Poison must still read there.
	var inspect_text := "%s %s" % [str(rule.get("equation", "")), str(rule.get("body", ""))]
	if inspect_text.find("Poison") < 0:
		return _fail("bonus: inspect should mention Poison, got equation=%s body=%s" % [str(rule.get("equation")), str(rule.get("body"))])
	## Strike path must pass aimed Poison into juice so venom layer can fire.
	var strike_body := _func_body(FileAccess.get_file_as_string("res://scripts/main.gd"), "_play_item_strike_fx")
	if strike_body.find("blightblade_strike") < 0 or strike_body.find("poison_bonus") < 0:
		return _fail("bonus: strike fx must pass poison_bonus into blightblade_strike")
	var uid: int = int(_find(main, "blightblade").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("bonus: use stuck")
	if int(main.wheel[face].get("hp", -1)) != 8:
		return _fail("bonus: facing should take Attack 4 (12→8), got %d" % int(main.wheel[face].get("hp", -1)))
	if main._poison_of(main.wheel[face]) != 3:
		return _fail("bonus: Poison must stay 3 after hit, got %d" % main._poison_of(main.wheel[face]))
	if not _find(main, "blightblade").is_empty():
		return _fail("bonus: Blightblade should discard after Use")
	print("  ok  poison_bonus_unchanged")
	return 0


func _bodyguard_uses_aimed_poison() -> int:
	## Aimed Monster has Poison 3; adjacent Bodyguard has Poison 9.
	## Redirect lands on Bodyguard for Attack 4 (1+aimed Poison), not 1+9.
	if not lib.stage(["golem", "bodyguard", "wizard", "golem", "wizard", "bandit"], "golem", ["blightblade"]):
		return _fail("bg: stage")
	var main: Node = lib.main
	var face: int = main.facing_index
	var bg: int = _seat(main, "bodyguard")
	if bg < 0:
		return _fail("bg: missing bodyguard")
	_lock_hp(main, face, 10)
	_lock_hp(main, bg, 10)
	main.wheel[face]["poison"] = 3
	main.wheel[face]["poisoned"] = true
	main.wheel[bg]["poison"] = 9
	main.wheel[bg]["poisoned"] = true
	main._refresh()
	var plan: Dictionary = main._plan_redirect(face, 4)
	if int(plan.get("final", -1)) != bg:
		return _fail("bg: plan should redirect facing→bodyguard, got %s" % str(plan))
	var view: Dictionary = main._item_view(_find(main, "blightblade"))
	if int(view.get("n", -1)) != 4:
		return _fail("bg: view n must use aimed Poison 3 → 4, got %s" % str(view.get("n")))
	var uid: int = int(_find(main, "blightblade").get("uid", -1))
	if not await lib.run(func() -> void: await main._use_item(uid)):
		return _fail("bg: use stuck")
	if int(main.wheel[face].get("hp", -1)) != 10:
		return _fail("bg: aimed HP should stay 10 after redirect, got %d" % int(main.wheel[face].get("hp", -1)))
	if int(main.wheel[bg].get("hp", -1)) != 6:
		return _fail("bg: Bodyguard should take Attack 4 (10→6), got %d" % int(main.wheel[bg].get("hp", -1)))
	if main._poison_of(main.wheel[face]) != 3:
		return _fail("bg: aimed Poison must stay 3, got %d" % main._poison_of(main.wheel[face]))
	if main._poison_of(main.wheel[bg]) != 9:
		return _fail("bg: Bodyguard Poison must stay 9, got %d" % main._poison_of(main.wheel[bg]))
	if not _find(main, "blightblade").is_empty():
		return _fail("bg: Blightblade should discard after Use")
	print("  ok  bodyguard_uses_aimed_poison")
	return 0


func _blightblade_juice_body(juice: String) -> String:
	var needle := "func blightblade_strike"
	var i := juice.find(needle)
	if i < 0:
		return ""
	var next := juice.find("\nstatic func ", i + 1)
	if next < 0:
		return juice.substr(i)
	return juice.substr(i, next - i)


func _lock_hp(main: Node, index: int, hp_n: int) -> void:
	if index < 0 or index >= main.wheel.size():
		return
	main.wheel[index]["hp"] = hp_n
	main.wheel[index]["hp_max"] = maxi(hp_n, int(main.wheel[index].get("hp_max", hp_n)))
	main.wheel[index]["hp_locked"] = true
	main.wheel[index]["spin_locked"] = true


func _seat(main: Node, card_id: String) -> int:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == card_id:
			return i
	return -1


func _find(main: Node, card_id: String) -> Dictionary:
	for raw in main.hotbar:
		if typeof(raw) == TYPE_DICTIONARY and str(raw.get("card_id", "")) == card_id:
			return raw
	return {}


func _load_json(path: String) -> Dictionary:
	var txt := FileAccess.get_file_as_string(path)
	var data: Variant = JSON.parse_string(txt)
	return data if typeof(data) == TYPE_DICTIONARY else {}


func _catalog_ops(cat: Dictionary, card_id: String) -> Dictionary:
	for raw in cat.get("items", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		if str(row.get("id", "")) != card_id:
			continue
		var ops: Variant = row.get("ops", {})
		return ops if typeof(ops) == TYPE_DICTIONARY else {}
	return {}


func _catalog_field(cat: Dictionary, card_id: String, field: String) -> Variant:
	for raw in cat.get("items", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		if str(row.get("id", "")) == card_id:
			return row.get(field, null)
	return null


func _func_body(src: String, fn_name: String) -> String:
	var needle := "func %s" % fn_name
	var i := src.find(needle)
	if i < 0:
		return ""
	var next_fn := src.find("\nfunc ", i + 1)
	if next_fn < 0:
		return src.substr(i)
	return src.substr(i, next_fn - i)


func _match_arm_body(src: String, fn_name: String, arm: String) -> String:
	var body := _func_body(src, fn_name)
	var needle := "\"%s\":" % arm
	var i := body.find(needle)
	if i < 0:
		return ""
	var next := body.find("\n\t\t\"", i + needle.length())
	if next < 0:
		next = body.find("\n\t_:", i + needle.length())
	if next < 0:
		return body.substr(i)
	return body.substr(i, next - i)


func _check(label: String, ok: bool) -> int:
	if ok:
		return 0
	print("FAIL %s" % label)
	return 1


func _fail(msg: String) -> int:
	print("FAIL %s" % msg)
	return 1
