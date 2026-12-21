extends RefCounted
## Area house rules: one standing twist per area, so areas play differently without any
## monster's numbers going up. EVERYTHING HERE IS OFF until data/area-rules.json says
## otherwise: the file's own "enabled" switch, then each area's "on".
## The file is left out of exported builds (export_presets.cfg), so players never get the
## parked wording; with no file, every rule is off.
##
## A rule is built from a few safe levers only:
##   "moves":    how many more (or fewer) Moves you get in each dungeon of the area
##   "rerolls":  extra item-offer rerolls handed over on entering the area
##   "no_undo":  Undo does not work in the area
## Separately, "favour_home_monsters" makes each area deal its own monsters first.
## Pure rules, loaded with preload. The game asks; nothing here touches the game.

const PATH := "res://data/area-rules.json"

static var _data: Dictionary = {}
static var _loaded: bool = false


static func data() -> Dictionary:
	if not _loaded:
		_loaded = true
		_data = {}
		if FileAccess.file_exists(PATH):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if typeof(parsed) == TYPE_DICTIONARY:
				_data = parsed
	return _data


## Tests swap the whole table in and out. Pass {} to go back to the file.
static func set_for_test(d: Dictionary) -> void:
	_data = d
	_loaded = not d.is_empty()


static func enabled() -> bool:
	return bool(data().get("enabled", false))


## The rule in force for an area, or {} when there is none.
static func rule_for(area_id: String) -> Dictionary:
	if not enabled():
		return {}
	var areas: Variant = data().get("areas", {})
	if typeof(areas) != TYPE_DICTIONARY:
		return {}
	var raw: Variant = (areas as Dictionary).get(area_id, {})
	if typeof(raw) != TYPE_DICTIONARY or not bool((raw as Dictionary).get("on", false)):
		return {}
	return raw


static func moves_delta(rule: Dictionary) -> int:
	return clampi(int(rule.get("moves", 0)), -2, 3)


static func extra_rerolls(rule: Dictionary) -> int:
	return clampi(int(rule.get("rerolls", 0)), 0, 3)


static func no_undo(rule: Dictionary) -> bool:
	return bool(rule.get("no_undo", false))


## "Well-trodden: you get 4 Moves here instead of 3." ("" when there is no rule.)
static func line(rule: Dictionary) -> String:
	var name: String = str(rule.get("name", "")).strip_edges()
	var text: String = str(rule.get("text", "")).strip_edges()
	if text == "":
		return ""
	return "%s: %s" % [name, text] if name != "" else text


## Should each area deal its own monsters before anyone else's?
static func favour_home() -> bool:
	return enabled() and bool(data().get("favour_home_monsters", false))
