extends SceneTree
## Ability families (audit C05 + C11): every live monster has a family, every family has
## a colour, an icon, a movement and a sound that exist, and no two families share an icon
## or a colour. Movements start and end at rest.
## Run: godot --headless --path . --script res://scripts/dev/ability_families_selftest.gd
## Expect ABILITY_FAMILIES_OK.

const F := preload("res://scripts/fx/ability_families.gd")

var failed := false


func _init() -> void:
	## --- Every live monster is sorted. ---
	var runtime: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/runtime.json"))
	var live: Array = []
	if typeof(runtime) == TYPE_DICTIONARY:
		live = (runtime as Dictionary).get("monsters", [])
	_check("runtime.json lists monsters", live.size() > 0)
	var missing: Array = []
	for id in live:
		if not F.has_family(str(id)):
			missing.append(str(id))
	_check("every live monster has a family (missing: %s)" % ", ".join(PackedStringArray(missing)), missing.is_empty())

	## --- Every monster points at a real family. ---
	var bad_fam: Array = []
	for id in F.MONSTER_FAMILY.keys():
		if not F.FAMILIES.has(str(F.MONSTER_FAMILY[id])):
			bad_fam.append(str(id))
	_check("every monster's family exists (bad: %s)" % ", ".join(PackedStringArray(bad_fam)), bad_fam.is_empty())
	_check("default family exists", F.FAMILIES.has(F.DEFAULT_FAMILY))

	## --- Each family: colour, icon, movement, sound. No icon or colour shared. ---
	var sfx: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/sfx-map.json"))
	var cues: Dictionary = (sfx as Dictionary).get("cues", {}) if typeof(sfx) == TYPE_DICTIONARY else {}
	_check("sfx-map has cues", not cues.is_empty())
	var icon_owner := {}
	var color_owner := {}
	for fam in F.FAMILIES.keys():
		var row: Dictionary = F.FAMILIES[fam]
		var icon: String = str(row.get("icon", ""))
		_check("%s has an icon" % fam, icon != "")
		_check("%s icon file exists (%s)" % [fam, F.icon_path(icon)], FileAccess.file_exists(F.icon_path(icon)) or FileAccess.file_exists(F.icon_path(icon) + ".import"))
		_check("%s icon is its own (shared with %s)" % [fam, str(icon_owner.get(icon, ""))], not icon_owner.has(icon))
		icon_owner[icon] = fam
		_check("%s has a colour" % fam, typeof(row.get("color", null)) == TYPE_COLOR)
		var hex: String = (row.get("color", Color.BLACK) as Color).to_html(false)
		_check("%s colour is its own (shared with %s)" % [fam, str(color_owner.get(hex, ""))], not color_owner.has(hex))
		color_owner[hex] = fam
		var motion: String = str(row.get("motion", ""))
		_check("%s movement is known (%s)" % [fam, motion], F.MOTIONS.has(motion))
		var sound: String = str(row.get("sound", ""))
		_check("%s sound is a real cue (%s)" % [fam, sound], sound == "" or cues.has(sound))
		_check("%s has a label" % fam, str(row.get("label", "")) != "")

	## --- Movements start and end at rest, and do move in the middle. ---
	for motion in F.MOTIONS:
		for facing in [1.0, -1.0]:
			_check("%s starts at rest" % motion, _at_rest(F.motion_pose(motion, 0.0, facing)))
			_check("%s ends at rest" % motion, _at_rest(F.motion_pose(motion, 1.0, facing)))
		if motion != "none":
			var moved := false
			for i in range(1, 10):
				if not _at_rest(F.motion_pose(motion, float(i) / 10.0, 1.0)):
					moved = true
			_check("%s moves" % motion, moved)

	## --- Lookups. ---
	_check("unknown id falls back to the default family", F.family_of("no_such_monster") == F.DEFAULT_FAMILY)
	_check("Druid heals", F.family_of("druid") == "heal" and F.icon_of("druid") == "heart")
	_check("Imp moves you", F.family_of("imp") == "move")
	_check("all_icons has one per family", F.all_icons().size() == F.FAMILIES.size())

	print("ABILITY_FAMILIES_FAIL" if failed else "ABILITY_FAMILIES_OK")
	quit(1 if failed else 0)


func _at_rest(p: Dictionary) -> bool:
	return (p.get("offset", Vector2.ZERO) as Vector2).length() < 0.01 \
		and absf(float(p.get("scale", 1.0)) - 1.0) < 0.001 \
		and absf(float(p.get("squash_x", 1.0)) - 1.0) < 0.001 \
		and absf(float(p.get("rot", 0.0))) < 0.001


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
