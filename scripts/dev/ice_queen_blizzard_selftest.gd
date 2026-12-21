extends SceneTree
## Ice Queen Blizzard — catalog + On-Spin petrify-all Attack Items. Bola always Attacks
## (reworked 2026-12-18), so it always turns to stone too.
## Run: godot --headless --path . --script res://scripts/dev/ice_queen_blizzard_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "ICE_QUEEN_BLIZZARD_OK"
const FAIL_MARK := "ICE_QUEEN_BLIZZARD_FAIL"

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	var code := 0
	code = maxi(code, _catalog_contracts())
	code = maxi(code, _source_wired())
	code = maxi(code, await _petrifies_attack_skips_boot())
	code = maxi(code, await _bola_always_petrifies())
	code = maxi(code, await _silence_stops_blizzard())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _catalog_contracts() -> int:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = {}
	for m in cat.get("monsters", []):
		if str(m.get("id", "")) == "ice_queen":
			row = m
			break
	if row.is_empty():
		return _fail("catalog: missing ice_queen")
	if str(row.get("name", "")) != "Ice Queen":
		return _fail("catalog: name")
	if str(row.get("call_name", "")) != "Blizzard":
		return _fail("catalog: call_name")
	if str(row.get("ability", "")) != "When you Spin me, I Petrify all of your Attack Items.":
		return _fail("catalog: ability text")
	if str(row.get("ability", "")).find("ATK") >= 0:
		return _fail("catalog: ability must not say ATK")
	if str(row.get("explainer", "")).find("ATK") >= 0:
		return _fail("catalog: explainer must not say ATK")
	if int(row.get("hp_base", 0)) != 2:
		return _fail("catalog: hp_base")
	if int(row.get("atk_base", 0)) != 4:
		return _fail("catalog: atk_base")
	if int(row.get("tier", 0)) != 1:
		return _fail("catalog: tier")
	if int(row.get("pool", 0)) != 2:
		return _fail("catalog: pool")
	var ice_status: String = str(row.get("status", ""))
	if ice_status != "live" and ice_status != "todo":
		return _fail("catalog: status")
	var flags: Dictionary = row.get("flags", {})
	if not bool(flags.get("art", false)):
		return _fail("catalog: flags.art must be true")
	var run: Dictionary = _load_json("res://data/runtime.json")
	if not (run.get("monsters", []) as Array).has("ice_queen"):
		return _fail("runtime: ice_queen not live")
	var lore: Dictionary = _load_json("res://data/lore.json")
	var lore_row: Dictionary = (lore.get("monsters", {}) as Dictionary).get("ice_queen", {})
	if lore_row.is_empty():
		return _fail("lore: missing ice_queen")
	if not FileAccess.file_exists("res://assets/dungeon/extra/ice_queen.png"):
		return _fail("art: missing extra/ice_queen.png")
	if not FileAccess.file_exists("res://assets/dungeon/anim/wheel/ice_queen_wheel_idle_f0.png"):
		return _fail("art: missing wheel idle f0")
	if not FileAccess.file_exists("res://assets/dungeon/vfx/blizzard/ice_queen_blizzard_f0.png"):
		return _fail("art: missing blizzard f0")
	if not FileAccess.file_exists("res://assets/audio/mon_ability_ice_queen.ogg"):
		return _fail("sfx: missing mon_ability_ice_queen.ogg")
	if not FileAccess.file_exists("res://assets/audio/mon_ability_ice_queen_crackle.ogg"):
		return _fail("sfx: missing mon_ability_ice_queen_crackle.ogg")
	print("  ok  catalog_contracts")
	return 0


func _source_wired() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find('"ice_queen": {"id": "blizzard"}') < 0:
		return _fail("source: MONSTER_SPECIAL blizzard")
	if src.find("func _blizzard_petrify_attacks(") < 0:
		return _fail("source: missing _blizzard_petrify_attacks")
	if src.find("func _item_is_blizzard_attack(") < 0:
		return _fail("source: missing _item_is_blizzard_attack")
	if src.find('await _blizzard_petrify_attacks()') < 0:
		return _fail("source: On-Spin must call Blizzard")
	var fn_i: int = src.find("func _item_is_blizzard_attack(")
	var body: String = src.substr(fn_i, 700)
	if body.find('kind == "bola"') < 0:
		return _fail("source: Bola always counts as an Attack Item")
	if body.find("_item_atk_score(it) >= 0") < 0:
		return _fail("source: Attack Items use _item_atk_score")
	var bliz_i: int = src.find("func _blizzard_petrify_attacks(")
	var bliz: String = src.substr(bliz_i, 1800)
	if bliz.find("_is_silenced(m)") < 0:
		return _fail("source: Silence must stop Blizzard")
	if bliz.find('await _petrify_beam(') < 0:
		return _fail("source: must fire petrify beam")
	if bliz.find('await _play_blizzard_cast_fx(') < 0:
		return _fail("source: must play blizzard cast VFX")
	if bliz.find('set_petrified(true, false, 0, true, "ice_queen")') < 0:
		return _fail("source: petrify source must be ice_queen")
	var art_src := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	if art_src.find('"ice_queen": "res://assets/dungeon/extra/ice_queen.png"') < 0:
		return _fail("art: MONSTER_PNG must point at ice_queen.png")
	if art_src.find('"res://assets/dungeon/vfx/blizzard"') < 0:
		return _fail("art: FX_FRAME_DIRS must include vfx/blizzard")
	var sh := FileAccess.get_file_as_string("res://shaders/petrify.gdshader")
	if sh.find("stone_tint") < 0 or sh.find("stone_col *= stone_tint") < 0:
		return _fail("shader: petrify.gdshader missing stone_tint")
	var sh2 := FileAccess.get_file_as_string("res://shaders/petrify_overlay.gdshader")
	if sh2.find("stone_tint") < 0:
		return _fail("shader: petrify_overlay.gdshader missing stone_tint")
	var card := FileAccess.get_file_as_string("res://scripts/item_card.gd")
	if card.find('Vector3(0.70, 1.00, 1.45)') < 0:
		return _fail("item_card: missing Ice Queen icy stone_tint")
	print("  ok  source_wired")
	return 0


func _petrifies_attack_skips_boot() -> int:
	## Longbow is Attack; Da Boot is Defeat Cheese — only Longbow stones.
	if not lib.stage(
		["ice_queen", "goblin", "skeleton", "bandit", "wizard", "ogre"],
		"ice_queen",
		["longbow", "da_boot", "shield"]
	):
		return _fail("attack: could not stage")
	var main: Node = lib.main
	await main._blizzard_petrify_attacks()
	var longbow: Dictionary = _hot_by_id(main, "longbow")
	var boot: Dictionary = _hot_by_id(main, "da_boot")
	var shield: Dictionary = _hot_by_id(main, "shield")
	if longbow.is_empty() or not bool(longbow.get("petrified", false)):
		return _fail("attack: longbow should petrify")
	if str(longbow.get("petrify_source", "")) != "ice_queen":
		return _fail("attack: longbow petrify_source must be ice_queen")
	if boot.is_empty() or bool(boot.get("petrified", false)):
		return _fail("attack: da_boot must stay free")
	if shield.is_empty() or bool(shield.get("petrified", false)):
		return _fail("attack: block shield must stay free")
	print("  ok  petrifies_attack_skips_boot")
	return 0


func _bola_always_petrifies() -> int:
	## Bola Attacks whether or not it will also Silence her, so both faces petrify.
	if not lib.stage(
		["ice_queen", "goblin", "skeleton", "bandit", "wizard", "ogre"],
		"ice_queen",
		["bola"]
	):
		return _fail("bola_dmg: could not stage")
	var main: Node = lib.main
	var iq: int = _find_id(main, "ice_queen")
	if iq < 0:
		return _fail("bola_dmg: missing ice_queen")
	## Force a non-lethal damage telegraph.
	main.wheel[iq]["hp"] = 99
	main.wheel[iq]["spin_locked"] = true
	if str(main._bola_outcome()) != "damage":
		return _fail("bola_dmg: expected damage outcome at high HP")
	await main._blizzard_petrify_attacks()
	var bola: Dictionary = _hot_by_id(main, "bola")
	if bola.is_empty() or not bool(bola.get("petrified", false)):
		return _fail("bola_dmg: Bola should petrify on damage face")

	if not lib.stage(
		["ice_queen", "goblin", "skeleton", "bandit", "wizard", "ogre"],
		"ice_queen",
		["bola", "longbow"]
	):
		return _fail("bola_sil: could not stage")
	main = lib.main
	iq = _find_id(main, "ice_queen")
	## She lives through Attack 3 with less HP than you: Bola also Silences.
	main.hp = 6
	main.wheel[iq]["hp"] = 4
	main.wheel[iq]["spin_locked"] = true
	var face: String = str(main._bola_outcome())
	if face != "silence":
		return _fail("bola_sil: expected a Silence at HP 4, got %s" % face)
	await main._blizzard_petrify_attacks()
	bola = _hot_by_id(main, "bola")
	var longbow: Dictionary = _hot_by_id(main, "longbow")
	if bola.is_empty() or not bool(bola.get("petrified", false)):
		return _fail("bola_sil: Bola should petrify when it would Silence too")
	if longbow.is_empty() or not bool(longbow.get("petrified", false)):
		return _fail("bola_sil: longbow should still petrify")
	print("  ok  bola_always_petrifies")
	return 0


func _silence_stops_blizzard() -> int:
	if not lib.stage(
		["ice_queen", "goblin", "skeleton", "bandit", "wizard", "ogre"],
		"ice_queen",
		["longbow"]
	):
		return _fail("silence: could not stage")
	var main: Node = lib.main
	var iq: int = _find_id(main, "ice_queen")
	if iq < 0:
		return _fail("silence: missing ice_queen")
	main._mark_silenced(main.wheel[iq], true)
	await main._blizzard_petrify_attacks()
	var longbow: Dictionary = _hot_by_id(main, "longbow")
	if longbow.is_empty() or bool(longbow.get("petrified", false)):
		return _fail("silence: Blizzard must not petrify while silenced")
	print("  ok  silence_stops_blizzard")
	return 0


func _hot_by_id(main: Node, id: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			return it
	return {}


func _find_id(main: Node, id: String) -> int:
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == id:
			return i
	return -1


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _fail(msg: String) -> int:
	print("FAIL %s" % msg)
	return 1
