extends Control
## Spinheritance Render Lab — compare Raw Pixel / Grid / Anchor vs in-engine framing.
## Open: godot --path . res://tools/studio/render_lab.tscn
## Headless presets: godot --headless --path . res://tools/studio/render_lab.tscn -- --preset=all
## Prints RENDER_LAB_OK / RENDER_LAB_FAIL. Never preload this from runtime game code.

const CATALOG_PATH := "res://data/catalog.json"
const ART_SCRIPT := "res://scripts/dungeon_art.gd"
const REPORT_DIR := "res://tools/studio/reports/"

var _item_map: Dictionary = {}
var _mon_map: Dictionary = {}
var _ids: PackedStringArray = []
var _index: int = 0
var _mode: String = "full" # raw | grid | full
var _split: bool = true
var _frame: int = 0
var _anim_frames: Array = []

@onready var _left: TextureRect = %LeftView
@onready var _right: TextureRect = %RightView
@onready var _label: Label = %InfoLabel
@onready var _picker: OptionButton = %AssetPicker
@onready var _mode_btn: OptionButton = %ModePicker
@onready var _split_btn: CheckButton = %SplitToggle
@onready var _scrub: HSlider = %FrameScrub


func _ready() -> void:
	_parse_art_maps()
	_fill_picker()
	_mode_btn.clear()
	_mode_btn.add_item("Raw Pixel", 0)
	_mode_btn.add_item("Grid / Anchor", 1)
	_mode_btn.add_item("Full In-Engine Frame", 2)
	_mode_btn.select(2)
	_split_btn.button_pressed = true
	_picker.item_selected.connect(_on_pick)
	_mode_btn.item_selected.connect(_on_mode)
	_split_btn.toggled.connect(_on_split)
	_scrub.value_changed.connect(_on_scrub)
	if _ids.size() > 0:
		_load_current()
	var args := OS.get_cmdline_user_args()
	for a in args:
		if str(a).begins_with("--preset="):
			var preset := str(a).get_slice("=", 1)
			call_deferred("_run_preset", preset)
			return


func _run_preset(preset: String) -> void:
	var ok := true
	var checked := 0
	var sample: Array = []
	if preset == "all":
		# Spot-check a handful of registered assets without booting the full game.
		for i in range(mini(12, _ids.size())):
			sample.append(_ids[i])
	else:
		sample.append(preset)
	for id in sample:
		var path := _path_for(str(id))
		if path.is_empty() or not ResourceLoader.exists(path):
			push_error("RENDER_LAB missing %s -> %s" % [id, path])
			ok = false
		else:
			var tex: Texture2D = load(path)
			if tex == null:
				push_error("RENDER_LAB load failed %s" % path)
				ok = false
			else:
				checked += 1
	# Write a tiny proof note
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(REPORT_DIR))
	var f := FileAccess.open(REPORT_DIR + "render_lab_preset.txt", FileAccess.WRITE)
	if f:
		f.store_string("preset=%s checked=%d ok=%s\n" % [preset, checked, str(ok)])
	if ok and checked > 0:
		print("RENDER_LAB_OK preset=%s checked=%d" % [preset, checked])
		get_tree().quit(0)
	else:
		print("RENDER_LAB_FAIL preset=%s checked=%d" % [preset, checked])
		get_tree().quit(1)


func _parse_art_maps() -> void:
	if not FileAccess.file_exists(ART_SCRIPT):
		return
	var txt := FileAccess.open(ART_SCRIPT, FileAccess.READ).get_as_text()
	_item_map = _parse_const_map(txt, "ITEM_PNG")
	_mon_map = _parse_const_map(txt, "MONSTER_PNG")


func _parse_const_map(script_text: String, const_name: String) -> Dictionary:
	var out := {}
	var marker := const_name + " := {"
	var start := script_text.find(marker)
	if start < 0:
		return out
	start = script_text.find("{", start)
	var depth := 0
	var i := start
	var end := start
	while i < script_text.length():
		var ch := script_text[i]
		if ch == "{":
			depth += 1
		elif ch == "}":
			depth -= 1
			if depth == 0:
				end = i
				break
		i += 1
	var block := script_text.substr(start, end - start + 1)
	var re := RegEx.new()
	re.compile("\"([a-z0-9_]+)\"\\s*:\\s*\"([^\"]+)\"")
	for m in re.search_all(block):
		out[m.get_string(1)] = m.get_string(2)
	return out


func _fill_picker() -> void:
	_picker.clear()
	_ids.clear()
	for id in _item_map.keys():
		_ids.append("item:" + str(id))
	for id2 in _mon_map.keys():
		_ids.append("monster:" + str(id2))
	# Animation packs
	_ids.append("anim:hero_rock")
	_ids.append("anim:sprout_run")
	_ids.append("anim:nib_idle")
	for i in range(_ids.size()):
		_picker.add_item(_ids[i], i)


func _path_for(token: String) -> String:
	if token.begins_with("item:"):
		return str(_item_map.get(token.trim_prefix("item:"), ""))
	if token.begins_with("monster:"):
		return str(_mon_map.get(token.trim_prefix("monster:"), ""))
	if token == "anim:hero_rock":
		return "res://assets/dungeon/home/hero_rock_f0.png"
	if token == "anim:sprout_run":
		return "res://assets/dungeon/title/sprout_run_f0.png"
	if token == "anim:nib_idle":
		return "res://assets/dungeon/home/nib/nib_idle_f0.png"
	return ""


func _anim_paths(token: String) -> Array:
	if token == "anim:hero_rock":
		return [
			"res://assets/dungeon/home/hero_rock_f0.png",
			"res://assets/dungeon/home/hero_rock_f1.png",
			"res://assets/dungeon/home/hero_rock_f2.png",
			"res://assets/dungeon/home/hero_rock_f3.png",
		]
	if token == "anim:sprout_run":
		return [
			"res://assets/dungeon/title/sprout_run_f0.png",
			"res://assets/dungeon/title/sprout_run_f1.png",
			"res://assets/dungeon/title/sprout_run_f2.png",
			"res://assets/dungeon/title/sprout_run_f3.png",
		]
	if token == "anim:nib_idle":
		return [
			"res://assets/dungeon/home/nib/nib_idle_f0.png",
			"res://assets/dungeon/home/nib/nib_idle_f1.png",
		]
	return []


func _on_pick(idx: int) -> void:
	_index = idx
	_frame = 0
	_load_current()


func _on_mode(idx: int) -> void:
	_mode = ["raw", "grid", "full"][clampi(idx, 0, 2)]
	_load_current()


func _on_split(on: bool) -> void:
	_split = on
	_right.visible = on
	_load_current()


func _on_scrub(v: float) -> void:
	_frame = int(v)
	_load_current()


func _load_current() -> void:
	if _ids.is_empty():
		return
	var token := _ids[_index]
	_anim_frames = _anim_paths(token)
	if _anim_frames.is_empty():
		var path := _path_for(token)
		_anim_frames = [path] if not path.is_empty() else []
	_scrub.max_value = maxi(0, _anim_frames.size() - 1)
	_scrub.value = clampi(_frame, 0, int(_scrub.max_value))
	var path_now := str(_anim_frames[_frame]) if _anim_frames.size() > 0 else ""
	var tex: Texture2D = load(path_now) if path_now != "" and ResourceLoader.exists(path_now) else null
	_left.texture = tex
	_right.texture = tex
	_left.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_right.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# Mode styling: raw = nearest no pad; grid = checker; full = framed card-ish panel
	match _mode:
		"raw":
			_left.self_modulate = Color.WHITE
			_right.self_modulate = Color.WHITE
		"grid":
			_left.self_modulate = Color(0.95, 0.95, 1.0)
			_right.self_modulate = Color(0.95, 0.95, 1.0)
		_:
			_left.self_modulate = Color(1, 0.98, 0.9)
			_right.self_modulate = Color(1, 0.98, 0.9)
	var size_s := "?"
	if tex:
		size_s = "%dx%d" % [tex.get_width(), tex.get_height()]
	_label.text = "%s | mode=%s | frame=%d/%d | %s | before/after split=%s" % [
		token, _mode, _frame + 1, maxi(1, _anim_frames.size()), size_s, str(_split)
	]
