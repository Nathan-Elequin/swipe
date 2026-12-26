extends SceneTree
## Swear Jar (id grief_jar): rename + two-beat grow FX + Frozen still grows.
## Mechanics stay +2 Block per HP-loss event. Art PNG left untouched for Pixel.
## Run: godot --headless --path . --script res://scripts/dev/swear_jar_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "SWEAR_JAR_OK"
const FAIL_MARK := "SWEAR_JAR_FAIL"

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	var code := 0
	code = maxi(code, _contracts())
	code = maxi(code, _source_wired())
	code = maxi(code, _no_player_atk())
	code = maxi(code, await _grows_on_hp_loss())
	code = maxi(code, await _grows_while_frozen())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _fail(msg: String) -> int:
	print("  FAIL ", msg)
	return 1


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _catalog_row(cat: Dictionary) -> Dictionary:
	for it in cat.get("items", []):
		if str(it.get("id", "")) == "grief_jar":
			return it
	return {}


func _uid(main: Node, id: String) -> int:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return int(it.get("uid", -1))
	return -1


func _find(main: Node, id: String) -> Dictionary:
	for it in main.hotbar:
		if str(it.get("card_id", "")) == id:
			return it
	return {}


func _contracts() -> int:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = _catalog_row(cat)
	if row.is_empty():
		return _fail("contracts: catalog missing grief_jar")
	if str(row.get("id", "")) != "grief_jar":
		return _fail("contracts: internal id must stay grief_jar")
	if str(row.get("name", "")) != "Swear Jar":
		return _fail("contracts: display name must be Swear Jar")
	if str(row.get("ops", {}).get("kind", "")) != "blk_siphon":
		return _fail("contracts: ops.kind blk_siphon")
	if str(row.get("ability", "")).find("+2 Block") < 0 and str(row.get("ability", "")).find("+2") < 0:
		## Ability text is locked; just ensure it still describes Block-on-HP-loss.
		if str(row.get("ability", "")).find("Block") < 0:
			return _fail("contracts: ability lost Block wording")
	var board: Dictionary = _load_json("res://data/content-board.json")
	var brow: Dictionary = {}
	for it2 in board.get("items", []):
		if str(it2.get("id", "")) == "grief_jar":
			brow = it2
			break
	if brow.is_empty() or str(brow.get("name", "")) != "Swear Jar":
		return _fail("contracts: board name")
	var names: Dictionary = _load_json("res://playtest/tier-lists/card-names.json")
	if str(names.get("grief_jar", "")) != "Swear Jar":
		return _fail("contracts: tier-list card-names")
	var main: Node = lib.main
	if not main.items_by_id.has("grief_jar"):
		return _fail("contracts: items_by_id")
	if str(main.items_by_id["grief_jar"].get("name", "")) != "Swear Jar":
		return _fail("contracts: items_by_id display name")
	## PNG path stays grief_jar.png; Pixel replaces bytes later. Do not require new art file.
	if not ResourceLoader.exists("res://assets/dungeon/items/grief_jar.png"):
		return _fail("contracts: grief_jar.png missing (Pixel path)")
	print("  ok  contracts")
	return 0


func _source_wired() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("func _grief_jar_on_hp_lost(") < 0:
		return _fail("source: missing _grief_jar_on_hp_lost")
	if src.find("func _play_grief_jar_card_fx(") < 0:
		return _fail("source: missing _play_grief_jar_card_fx")
	if src.find("swear_jar_grow_fx") < 0:
		return _fail("source: main must call swear_jar_grow_fx")
	if src.find('preload("res://scripts/dev/swear_jar_selftest.gd")') >= 0:
		return _fail("source: runtime must never preload this selftest")
	var juice := FileAccess.get_file_as_string("res://scripts/fx/juice_items.gd")
	if juice.find("func swear_jar_grow_fx(") < 0:
		return _fail("source: juice_items missing swear_jar_grow_fx")
	if juice.find("func _swear_jar_swear_beat(") < 0:
		return _fail("source: missing swear beat helper")
	if juice.find("func _swear_jar_coin_beat(") < 0:
		return _fail("source: missing coin beat helper")
	if juice.find("_make_silver_coin_disk") < 0:
		return _fail("source: missing procedural silver coin")
	if juice.find("#!@$") < 0:
		return _fail("source: missing grawlix text")
	var audio := FileAccess.get_file_as_string("res://scripts/audio_fx.gd")
	if audio.find('== "comic_bleep"') < 0 or audio.find("func _make_comic_bleep(") < 0:
		return _fail("source: audio_fx missing comic_bleep synth")
	if audio.find('== "coin_clink"') < 0 or audio.find("func _make_coin_clink(") < 0:
		return _fail("source: audio_fx missing coin_clink synth")
	var sfx_map := FileAccess.get_file_as_string("res://data/sfx-map.json")
	if sfx_map.find('"item.fx.swear_jar_swear"') < 0:
		return _fail("source: sfx-map missing swear cue")
	if sfx_map.find('"item.fx.swear_jar_clink"') < 0:
		return _fail("source: sfx-map missing clink cue")
	if sfx_map.find('"synth": "comic_bleep"') < 0:
		return _fail("source: sfx-map comic_bleep synth")
	if sfx_map.find('"synth": "coin_clink"') < 0:
		return _fail("source: sfx-map coin_clink synth")
	## Ensure grow path does not skip Frozen copies (no _item_stoned gate on the grow loop).
	var grow_i: int = src.find("func _grief_jar_on_hp_lost(")
	var grow_end: int = src.find("\nfunc ", grow_i + 10)
	var grow_body: String = src.substr(grow_i, (grow_end - grow_i) if grow_end > grow_i else 2200)
	if grow_body.find("_item_stoned(") >= 0:
		return _fail("source: grow must not skip Frozen via _item_stoned")
	print("  ok  source_wired")
	return 0


func _no_player_atk() -> int:
	var cat: Dictionary = _load_json("res://data/catalog.json")
	var row: Dictionary = _catalog_row(cat)
	if row.is_empty():
		return _fail("no_player_atk: missing card")
	for field in ["ability", "explainer", "name", "reminder", "log_hint"]:
		var text := str(row.get(field, ""))
		if text.find("ATK") >= 0:
			return _fail("no_player_atk: %s has ATK" % field)
		var low := text.to_lower()
		var i := 0
		while true:
			var j: int = low.find("atk", i)
			if j < 0:
				break
			var before: String = low.substr(j - 1, 1) if j > 0 else " "
			var after: String = low.substr(j + 3, 1) if j + 3 < low.length() else " "
			var border := " \t\n\r.,;:!?()[]{}\"'/"
			if border.find(before) >= 0 and border.find(after) >= 0:
				return _fail("no_player_atk: %s has standalone atk" % field)
			i = j + 3
	print("  ok  no_player_atk")
	return 0


func _stage_jar(main: Node) -> Dictionary:
	if not lib.stage(["golem", "golem", "golem", "golem", "golem", "golem"], "golem", ["grief_jar"]):
		return {}
	await lib.settle()
	var jar: Dictionary = _find(main, "grief_jar")
	if jar.is_empty():
		return {}
	return jar


func _grows_on_hp_loss() -> int:
	var main: Node = lib.main
	var jar: Dictionary = await _stage_jar(main)
	if jar.is_empty():
		return _fail("grow: jar not in hand")
	if int(jar.get("siphon_blk", -1)) != 0:
		return _fail("grow: should start at 0 Block")
	if str(jar.get("name", "")) != "Swear Jar":
		return _fail("grow: minted name should be Swear Jar")
	var before: int = int(jar.get("siphon_blk", 0))
	## Direct HP-loss note (same path as combat chips after Block).
	await main._note_hp_lost(2, 2)
	await lib.settle()
	jar = _find(main, "grief_jar")
	if jar.is_empty():
		return _fail("grow: jar vanished")
	if int(jar.get("siphon_blk", 0)) != before + 2:
		return _fail("grow: expected +2 Block, got %s" % jar.get("siphon_blk", "?"))
	## Second event stacks another +2 (once per event, not per point).
	await main._note_hp_lost(5, 1)
	await lib.settle()
	jar = _find(main, "grief_jar")
	if int(jar.get("siphon_blk", 0)) != before + 4:
		return _fail("grow: second event should +2 again")
	print("  ok  grows_on_hp_loss")
	return 0


func _grows_while_frozen() -> int:
	var main: Node = lib.main
	var jar: Dictionary = await _stage_jar(main)
	if jar.is_empty():
		return _fail("frozen: jar not in hand")
	## Crystal Warden / petrify path: mark petrified + stoned flags the grow must ignore.
	jar["petrified"] = true
	jar["petrify_n"] = 2
	jar["basilisk_stone"] = true
	if not main._item_stoned(jar):
		return _fail("frozen: setup failed to mark jar Frozen")
	var before: int = int(jar.get("siphon_blk", 0))
	await main._note_hp_lost(1, 1)
	await lib.settle()
	jar = _find(main, "grief_jar")
	if jar.is_empty():
		return _fail("frozen: jar vanished")
	if int(jar.get("siphon_blk", 0)) != before + 2:
		return _fail("frozen: must still grow while Frozen (got %s)" % jar.get("siphon_blk", "?"))
	print("  ok  grows_while_frozen")
	return 0
