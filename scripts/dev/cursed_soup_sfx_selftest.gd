extends SceneTree
## Cursed-item soup landing SFX: six curse duds + cursed Bag of Holding.
## Never preload this from runtime (scripts/dev is excluded from web export).
## Run: godot --headless --path . --script res://scripts/dev/cursed_soup_sfx_selftest.gd
## Expect: CURSED_SOUP_SFX_OK

const OK := "CURSED_SOUP_SFX_OK"
const FAIL := "CURSED_SOUP_SFX_FAIL"

const CURSE_IDS := [
	"spider_egg",
	"gelatinous_cube_curse",
	"rust",
	"toll",
	"blood_pact",
	"exhaustion",
]

var failed := 0


func _initialize() -> void:
	_map_and_files()
	_source_contracts()
	_cue_picker()
	print(FAIL if failed > 0 else OK)
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if ok:
		print("  ok  ", label)
	else:
		failed += 1
		print("  FAIL ", label)


func _map_and_files() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	_check("sfx-map parse", typeof(parsed) == TYPE_DICTIONARY)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var cues: Dictionary = (parsed as Dictionary).get("cues", {})
	var want := {
		"cabin.soup_spider_egg": "cabin_soup_spider_egg",
		"cabin.soup_gelatinous_cube_curse": "cabin_soup_gelatinous_cube_curse",
		"cabin.soup_rust": "cabin_soup_rust",
		"cabin.soup_toll": "cabin_soup_toll",
		"cabin.soup_blood_pact": "cabin_soup_blood_pact",
		"cabin.soup_exhaustion": "cabin_soup_exhaustion",
		"cabin.soup_bag_of_holding": "cabin_soup_bag_of_holding",
	}
	for cue_id in want.keys():
		_check("cue %s" % cue_id, cues.has(cue_id))
		if not cues.has(cue_id):
			continue
		var entry: Dictionary = cues[cue_id]
		_check("%s bus SFX" % cue_id, str(entry.get("bus", "")) == "SFX")
		_check("%s db -8" % cue_id, float(entry.get("db", 0)) == -8.0)
		var files: Array = entry.get("files", [])
		var stem: String = str(want[cue_id])
		_check("%s file stem" % cue_id, files.has(stem))
		var wav := "res://assets/audio/%s.wav" % stem
		_check("%s wav exists" % stem, FileAccess.file_exists(wav) or ResourceLoader.exists(wav))
		_check("%s import exists" % stem, FileAccess.file_exists(wav + ".import"))
	_check("cabin.soup_dud still present", cues.has("cabin.soup_dud"))


func _source_contracts() -> void:
	var pot_src := FileAccess.get_file_as_string("res://scripts/cabin/soup_pot.gd")
	_check("soup_pot has SOUP_CURSE_CUES", pot_src.find("SOUP_CURSE_CUES") >= 0)
	_check("soup_pot has _soup_land_cue", pot_src.find("func _soup_land_cue") >= 0)
	_check("soup_pot bag cue", pot_src.find("cabin.soup_bag_of_holding") >= 0)
	_check("_land signature takes card_id", pot_src.find("card_id: String = \"\"") >= 0)
	for id in CURSE_IDS:
		_check("soup_pot maps %s" % id, pot_src.find('"%s"' % id) >= 0 and pot_src.find("cabin.soup_%s" % id) >= 0)
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	_check("manual toss stamps card_id", main_src.find('"card_id": cid') >= 0)
	_check("toss stamps is_curse", main_src.find('"is_curse": _item_is_curse(it)') >= 0)
	_check("vortex play_toss true", main_src.find("play_toss(toss, true)") >= 0)
	## Bag stays a collectible in soup, but combat-curse when bagged / specimen.
	_check("bag excluded from soup dud", main_src.find('id == "bag_of_holding"') >= 0 and main_src.find("_item_is_token_or_curse_dud") >= 0)
	_check(
		"bag cursed when bagged",
		main_src.find('id == "bag_of_holding" and (int(it.get("bagged_hp", 0)) > 0 or bool(it.get("collector_specimen", false)))') >= 0
	)


func _cue_picker() -> void:
	var pot_script: GDScript = load("res://scripts/cabin/soup_pot.gd") as GDScript
	var pot: Object = pot_script.new()
	_check("pot instance", pot != null)
	if pot == null:
		return
	for id in CURSE_IDS:
		var cue: StringName = pot.call("_soup_land_cue", id, true, true)
		_check("dud cue %s" % id, str(cue) == "cabin.soup_%s" % id)
	_check(
		"token dud keeps soup_dud",
		str(pot.call("_soup_land_cue", "marble", true, false)) == "cabin.soup_dud"
	)
	_check(
		"unknown curse dud keeps soup_dud",
		str(pot.call("_soup_land_cue", "mystery_curse", true, true)) == "cabin.soup_dud"
	)
	_check(
		"cursed bag uses bag cue",
		str(pot.call("_soup_land_cue", "bag_of_holding", false, true)) == "cabin.soup_bag_of_holding"
	)
	_check(
		"normal bag keeps item_pop",
		str(pot.call("_soup_land_cue", "bag_of_holding", false, false)) == "cabin.item_pop"
	)
	_check(
		"normal item keeps item_pop",
		str(pot.call("_soup_land_cue", "shield", false, false)) == "cabin.item_pop"
	)
	pot.free()
