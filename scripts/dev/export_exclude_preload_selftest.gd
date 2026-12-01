extends SceneTree
## Fail if a shipped runtime script const-preloads / const-loads an export-excluded path.
## Catches blank-web-build breaks like #582 cheat_codes under scripts/dev/*.
## Run: godot --headless --path . --script res://scripts/dev/export_exclude_preload_selftest.gd

const OK_MARK := "EXPORT_EXCLUDE_PRELOAD_OK"
const FAIL_MARK := "EXPORT_EXCLUDE_PRELOAD_FAIL"
const PRESETS := "res://export_presets.cfg"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var patterns: PackedStringArray = _exclude_patterns()
	failed = _check(failed, "patterns.loaded", patterns.size() > 0) or failed
	failed = _check(failed, "patterns.has.scripts_dev", _patterns_include(patterns, "scripts/dev/*")) or failed
	failed = _check(failed, "tip_smoke.wired", FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh").find("export_exclude_preload_selftest.gd") >= 0) or failed

	var hits: Array = _scan_runtime_hits(patterns)
	for h in hits:
		print("FAIL hit %s:%s %s" % [str(h.get("file", "")), str(h.get("line", 0)), str(h.get("path", ""))])
		failed = true
	failed = _check(failed, "no.runtime.excluded.preload", hits.is_empty()) or failed

	## Explicit lock: cheat table must live outside scripts/dev for web export.
	failed = _check(failed, "cheat_codes.in.cabin", FileAccess.file_exists("res://scripts/cabin/cheat_codes.gd")) or failed
	failed = _check(failed, "cheat_codes.not.in.dev", not FileAccess.file_exists("res://scripts/dev/cheat_codes.gd")) or failed

	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _exclude_patterns() -> PackedStringArray:
	var out: PackedStringArray = []
	var txt := FileAccess.get_file_as_string(PRESETS)
	if txt == "":
		return out
	## Use the first exclude_filter= (both Web presets share the same scripts/dev/* rule).
	var key := "exclude_filter=\""
	var i := txt.find(key)
	if i < 0:
		return out
	var start := i + key.length()
	var end := txt.find("\"", start)
	if end < 0:
		return out
	var raw := txt.substr(start, end - start)
	for part in raw.split(","):
		var p := str(part).strip_edges()
		if p != "":
			out.append(p)
	return out


func _patterns_include(patterns: PackedStringArray, needle: String) -> bool:
	for p in patterns:
		if str(p) == needle:
			return true
	return false


func _scan_runtime_hits(patterns: PackedStringArray) -> Array:
	var hits: Array = []
	var root := "res://scripts"
	var dir := DirAccess.open(root)
	if dir == null:
		return hits
	_walk(root, patterns, hits)
	return hits


func _walk(path: String, patterns: PackedStringArray, hits: Array) -> void:
	var dir := DirAccess.open(path)
	if dir == null:
		return
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if name.begins_with("."):
			name = dir.get_next()
			continue
		var full := path.path_join(name)
		if dir.current_is_dir():
			## Skip folders that are themselves export-excluded (selftests live under scripts/dev).
			var rel_dir := full.trim_prefix("res://")
			if _path_matches_any(rel_dir + "/", patterns) or _path_matches_any(rel_dir + "/*", patterns) or _dir_excluded(rel_dir, patterns):
				name = dir.get_next()
				continue
			_walk(full, patterns, hits)
		elif name.ends_with(".gd"):
			_scan_file(full, patterns, hits)
		name = dir.get_next()
	dir.list_dir_end()


func _dir_excluded(rel_dir: String, patterns: PackedStringArray) -> bool:
	## scripts/dev is covered by scripts/dev/*
	for pat in patterns:
		var p := str(pat)
		if p.ends_with("/*") and rel_dir == p.substr(0, p.length() - 2):
			return true
		if p.ends_with("/*") and rel_dir.begins_with(p.substr(0, p.length() - 1)):
			return true
	return false


func _scan_file(res_path: String, patterns: PackedStringArray, hits: Array) -> void:
	var text := FileAccess.get_file_as_string(res_path)
	if text == "":
		return
	var lines := text.split("\n")
	## preload("res://...") always; const … load("res://...") only (runtime load is OK if gated).
	var preload_re := RegEx.new()
	preload_re.compile("preload\\(\\s*\"(res://[^\"]+)\"\\s*\\)")
	var const_load_re := RegEx.new()
	const_load_re.compile("(?m)^\\s*const\\s+\\w+[\\w\\s:=.]*\\bload\\(\\s*\"(res://[^\"]+)\"\\s*\\)")
	for i in lines.size():
		var line := str(lines[i])
		for m in preload_re.search_all(line):
			_note_hit(hits, res_path, i + 1, str(m.get_string(1)), patterns)
		for m2 in const_load_re.search_all(line):
			_note_hit(hits, res_path, i + 1, str(m2.get_string(1)), patterns)


func _note_hit(hits: Array, file: String, line: int, target: String, patterns: PackedStringArray) -> void:
	var rel := target.trim_prefix("res://")
	if not _path_matches_any(rel, patterns):
		return
	hits.append({"file": file, "line": line, "path": target})


func _path_matches_any(rel: String, patterns: PackedStringArray) -> bool:
	for pat in patterns:
		if _glob_match(rel, str(pat)):
			return true
	return false


## Minimal glob: * matches any run of chars (including '/'), ? one char.
func _glob_match(text: String, pattern: String) -> bool:
	var ti := 0
	var pi := 0
	var star_p := -1
	var star_t := -1
	var t := text
	var p := pattern
	while ti < t.length():
		if pi < p.length() and (p[pi] == "?" or p[pi] == t[ti]):
			ti += 1
			pi += 1
		elif pi < p.length() and p[pi] == "*":
			star_p = pi
			star_t = ti
			pi += 1
		elif star_p >= 0:
			pi = star_p + 1
			star_t += 1
			ti = star_t
		else:
			return false
	while pi < p.length() and p[pi] == "*":
		pi += 1
	return pi == p.length()


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
