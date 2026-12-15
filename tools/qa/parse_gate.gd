extends SceneTree
## Load gate, part 1: every script that ships must parse and compile.
## Loads each .gd under res://scripts (not scripts/dev) and res://addons, the same set the
## web export packs. A stray comma or a call that does not exist in this Godot version
## fails here in seconds, before any self-test runs.
## Run: godot --headless --path . --script res://tools/qa/parse_gate.gd
## Prints PARSE_GATE_OK <count> or PARSE_GATE_FAIL <count> with one PARSE_GATE_BAD line per file.

const ROOTS := ["res://scripts", "res://addons"]
const SKIP_PREFIXES := ["res://scripts/dev/"]


func _init() -> void:
	var files: Array[String] = []
	for root in ROOTS:
		_walk(root, files)
	files.sort()
	var bad: Array[String] = []
	for path in files:
		var res: Resource = ResourceLoader.load(path)
		if res == null or not (res is Script):
			bad.append(path)
			print("PARSE_GATE_BAD ", path)
	if bad.is_empty():
		print("PARSE_GATE_OK ", files.size())
		quit(0)
	else:
		print("PARSE_GATE_FAIL ", bad.size(), " of ", files.size())
		quit(1)


func _walk(dir_path: String, out: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		var full := dir_path.path_join(name)
		if dir.current_is_dir():
			if not name.begins_with("."):
				_walk(full, out)
		elif name.ends_with(".gd"):
			var skip := false
			for prefix in SKIP_PREFIXES:
				if full.begins_with(prefix):
					skip = true
					break
			if not skip:
				out.append(full)
		name = dir.get_next()
	dir.list_dir_end()
