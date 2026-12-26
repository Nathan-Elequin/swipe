extends SceneTree
## Wave 2 Batch E: audio mix / SFX juice audit.
## Family cues resolve, combat feedback cues exist, menu hover/click exist, and
## unlock / clear / cutscene stings duck Music.
## Run: godot --headless --path . --script res://scripts/dev/audio_juice_selftest.gd
## Expect AUDIO_JUICE_OK.

const FAMILIES := preload("res://scripts/fx/ability_families.gd")

var failed := false
var _prefix: String = "res://assets/audio/"


func _init() -> void:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	_check("sfx-map loads", typeof(raw) == TYPE_DICTIONARY)
	var sfx: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	var cues: Dictionary = sfx.get("cues", {})
	_check("cues present", not cues.is_empty())
	_prefix = str(sfx.get("path_prefix", "res://assets/audio/"))

	_families(cues)
	_combat_juice(cues)
	_menu_juice(cues)
	_will_and_draft(cues)
	_ducking(cues)
	_files(cues)

	print("AUDIO_JUICE_FAIL" if failed else "AUDIO_JUICE_OK")
	quit(1 if failed else 0)


func _families(cues: Dictionary) -> void:
	for fam in FAMILIES.FAMILIES.keys():
		var sound: String = str(FAMILIES.FAMILIES[fam].get("sound", ""))
		if sound == "":
			continue
		_check("family %s → %s" % [fam, sound], cues.has(sound))


func _combat_juice(cues: Dictionary) -> void:
	for id in [
		"heal.gain",
		"blk.gain",
		"status.poison",
		"status.poison_apply",
		"status.poison_tick",
		"status.poison_clear",
		"status.freeze",
		"mon.lunge",
		"mon.commander_flee",
		"hand.gain",
		"draft.take",
		"draft.offer",
		"wheel.tick",
	]:
		_check("combat cue %s" % id, cues.has(id))
	## Punchy draft.take needs a primary file (not layers-only).
	var take: Dictionary = cues.get("draft.take", {})
	_check("draft.take has primary file", not (take.get("files", []) as Array).is_empty())


func _menu_juice(cues: Dictionary) -> void:
	for id in ["ui.hover_menu", "ui.click2", "ui.menu_open", "ui.resume", "ui.back", "ui.slider_tick"]:
		_check("menu cue %s" % id, cues.has(id))
	var pause_src := FileAccess.get_file_as_string("res://scripts/settings_menu.gd")
	var panel_src := FileAccess.get_file_as_string("res://scripts/ui/settings_panel.gd")
	_check("pause plays ui.click2", pause_src.find("ui.click2") >= 0)
	_check("settings plays ui.hover_menu", panel_src.find("ui.hover_menu") >= 0)
	_check("settings plays ui.click2", panel_src.find("ui.click2") >= 0)


func _will_and_draft(cues: Dictionary) -> void:
	for id in [
		"board.light_chime_1",
		"board.light_chime_2",
		"board.light_chime_3",
		"board.light_chime_4",
		"board.light_chime_5",
		"draft.drop",
		"draft.seat_starter",
	]:
		_check("will/draft cue %s" % id, cues.has(id))


func _ducking(cues: Dictionary) -> void:
	for id in ["sting.unlock", "sting.clear", "cabin.unlock", "board.rumble"]:
		if not cues.has(id):
			_check("duck cue present %s" % id, false)
			continue
		var cue: Dictionary = cues[id]
		_check("%s ducks music" % id, cue.has("duck_music"))


func _files(cues: Dictionary) -> void:
	var samples: Dictionary = {
		"ui.click2": "click2",
		"ui.hover_menu": "ui_hover_soft_a",
		"heal.gain": "heal_sparkle",
		"status.poison": "status_poison",
		"sting.unlock": "sting_unlock",
		"draft.take": "cab_gear_take",
		"cabin.unlock": "cab_unlock",
	}
	for cue_id in samples.keys():
		if not cues.has(str(cue_id)):
			_check("sample cue %s" % cue_id, false)
			continue
		var files: Array = cues[cue_id].get("files", [])
		if files.is_empty():
			_check("sample files for %s" % cue_id, false)
			continue
		var stem: String = str(files[0])
		var want: String = str(samples[cue_id])
		_check("sample stem %s" % cue_id, stem == want)
		var ok: bool = FileAccess.file_exists(_prefix + stem + ".ogg") \
			or FileAccess.file_exists(_prefix + stem + ".wav") \
			or FileAccess.file_exists(_prefix + stem + ".mp3")
		_check("audio file for %s (%s)" % [cue_id, stem], ok)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
