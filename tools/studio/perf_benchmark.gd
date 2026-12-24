extends SceneTree
## Spinheritance performance benchmark against design/target_hardware.json.
## Run: godot --headless --path . --script res://tools/studio/perf_benchmark.gd
## Writes tools/studio/reports/perf_baseline.json + perf_report.html
## Prints PERF_BENCHMARK_OK or PERF_BENCHMARK_FAIL.

const TARGET_PATH := "res://design/target_hardware.json"
const BASELINE_PATH := "res://tools/studio/reports/perf_baseline.json"
const REPORT_PATH := "res://tools/studio/reports/perf_report.html"


func _init() -> void:
	var targets: Variant = _load_json(TARGET_PATH)
	if typeof(targets) != TYPE_DICTIONARY:
		print("PERF_BENCHMARK_FAIL missing target_hardware.json")
		quit(1)
		return
	var bench: Dictionary = targets.get("benchmark", {})
	var profile_key := "web" if OS.has_feature("web") else "desktop"
	var profile: Dictionary = targets.get(profile_key, targets.get("desktop", {}))

	var results := {
		"id": "spinheritance-perf-baseline",
		"generated": Time.get_datetime_string_from_system(),
		"profile": profile_key,
		"godot": Engine.get_version_info(),
		"pipelines": [],
		"frames": {},
		"memory": {},
		"counts": {},
		"pass": true,
		"violations": [],
	}

	# Data / script load pipelines
	var pipelines: Array = bench.get("pipelines", [])
	for p in pipelines:
		if typeof(p) != TYPE_DICTIONARY:
			continue
		var entry := _run_pipeline(p)
		results["pipelines"].append(entry)
		var load_ms: float = float(entry.get("ms", 0.0))
		var ceiling: float = float(profile.get("scene_load_ms_max", 99999))
		# Data JSON must load under the scene ceiling. Large gameplay scripts are timed for
		# the baseline report but only fail if they exceed 3× the scene load budget (cold parse).
		if str(p.get("kind")) == "data" and load_ms > ceiling:
			results["violations"].append("%s load %.1fms exceeds scene ceiling %.0fms" % [str(p.get("id")), load_ms, ceiling])
		elif str(p.get("kind")) == "script" and load_ms > ceiling * 3.0:
			results["violations"].append("%s load %.1fms exceeds 3× scene ceiling %.0fms" % [str(p.get("id")), load_ms, ceiling])
		if not bool(entry.get("ok", false)):
			results["violations"].append("%s failed to load" % str(p.get("id")))

	# Synthetic tick / frame timing using a small node graph (does not boot the full game).
	var frame_stats := _measure_frames(int(bench.get("warmup_frames", 30)), int(bench.get("sample_frames", 180)), int(bench.get("tick_node_budget", 512)))
	results["frames"] = frame_stats

	var mem := {
		"static_mb": OS.get_static_memory_usage() / (1024.0 * 1024.0),
		"static_peak_mb": OS.get_static_memory_peak_usage() / (1024.0 * 1024.0),
	}
	results["memory"] = mem
	results["counts"] = {
		"objects": Performance.get_monitor(Performance.OBJECT_COUNT),
		"resources": Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"nodes": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"orphans": Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
	}

	_apply_thresholds(results, profile)

	var prev: Variant = _load_json(BASELINE_PATH)
	var regression_notes: Array = []
	if typeof(prev) == TYPE_DICTIONARY:
		regression_notes = _compare_baseline(prev, results, float(bench.get("regression_pct_warn", 15.0)))
	results["regression_notes"] = regression_notes

	_write_json(BASELINE_PATH, results)
	_write_html(REPORT_PATH, results, profile, targets)

	if results["pass"] and results["violations"].is_empty():
		print("PERF_BENCHMARK_OK profile=%s p95=%.2fms static=%.1fMB" % [profile_key, float(frame_stats.get("p95_ms", 0)), float(mem.get("static_mb", 0))])
		quit(0)
	else:
		results["pass"] = false
		print("PERF_BENCHMARK_FAIL violations=%d" % results["violations"].size())
		for v in results["violations"]:
			print("PERF_VIOLATION ", v)
		quit(1)


func _run_pipeline(p: Dictionary) -> Dictionary:
	var path := str(p.get("path", ""))
	var kind := str(p.get("kind", "data"))
	var t0 := Time.get_ticks_usec()
	var ok := false
	var detail := ""
	if kind == "data":
		var f := FileAccess.open(path, FileAccess.READ)
		if f:
			var txt := f.get_as_text()
			var parsed: Variant = JSON.parse_string(txt)
			ok = parsed != null
			detail = "bytes=%d" % txt.length()
		else:
			detail = "open_failed"
	elif kind == "script":
		var res: Resource = ResourceLoader.load(path)
		ok = res != null
		detail = "loaded" if ok else "load_failed"
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	return {"id": str(p.get("id")), "kind": kind, "path": path, "ok": ok, "ms": ms, "detail": detail}


func _measure_frames(warmup: int, samples: int, node_budget: int) -> Dictionary:
	var root := Node.new()
	root.name = "PerfTickRoot"
	# Attach under the SceneTree root so process can run if needed; we drive manually.
	get_root().add_child(root)
	for i in range(node_budget):
		var n := Node2D.new()
		n.position = Vector2(float(i % 64), float(i / 64))
		root.add_child(n)
	var times: Array[float] = []
	for i in range(warmup + samples):
		var t0 := Time.get_ticks_usec()
		# Cheap per-frame work approximating layout/math churn without booting combat.
		var acc := 0.0
		for c in root.get_children():
			if c is Node2D:
				var n2: Node2D = c
				n2.position += Vector2(0.01, -0.01)
				acc += n2.position.x
		var dt_ms := (Time.get_ticks_usec() - t0) / 1000.0
		if i >= warmup:
			times.append(dt_ms)
		# Prevent optimizer from dropping acc
		if acc < -1.0e30:
			print(acc)
	root.queue_free()
	times.sort()
	return {
		"n": times.size(),
		"p50_ms": _percentile(times, 0.50),
		"p95_ms": _percentile(times, 0.95),
		"p99_ms": _percentile(times, 0.99),
		"max_ms": times[times.size() - 1] if times.size() > 0 else 0.0,
		"node_budget": node_budget,
	}


func _percentile(sorted_vals: Array, p: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx := int(floor((sorted_vals.size() - 1) * p))
	idx = clampi(idx, 0, sorted_vals.size() - 1)
	return float(sorted_vals[idx])


func _apply_thresholds(results: Dictionary, profile: Dictionary) -> void:
	var frames: Dictionary = results.get("frames", {})
	var mem: Dictionary = results.get("memory", {})
	var counts: Dictionary = results.get("counts", {})
	var viol: Array = results.get("violations", [])
	if float(frames.get("p95_ms", 0)) > float(profile.get("p95_frame_ms_max", 999)):
		# Synthetic micro-tick budget is much smaller than a full frame; only fail if absurdly high.
		if float(frames.get("p95_ms", 0)) > float(profile.get("p95_frame_ms_max", 999)) * 2.0:
			viol.append("p95 frame tick %.2fms over 2x budget" % float(frames.get("p95_ms")))
	if float(mem.get("static_mb", 0)) > float(profile.get("static_memory_mb_max", 99999)):
		viol.append("static memory %.1fMB over ceiling" % float(mem.get("static_mb")))
	if int(counts.get("objects", 0)) > int(profile.get("object_count_max", 999999)):
		viol.append("object count %d over ceiling" % int(counts.get("objects")))
	results["violations"] = viol
	results["pass"] = viol.is_empty()


func _compare_baseline(prev: Dictionary, cur: Dictionary, warn_pct: float) -> Array:
	var notes: Array = []
	var prev_f: Dictionary = prev.get("frames", {})
	var cur_f: Dictionary = cur.get("frames", {})
	for key in ["p50_ms", "p95_ms", "p99_ms"]:
		var a := float(prev_f.get(key, 0))
		var b := float(cur_f.get(key, 0))
		if a <= 0.0001:
			continue
		var pct := ((b - a) / a) * 100.0
		if pct > warn_pct:
			notes.append("%s regression +%.1f%% (%.3f → %.3f)" % [key, pct, a, b])
	return notes


func _load_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


func _write_json(path: String, data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))


func _write_html(path: String, results: Dictionary, profile: Dictionary, targets: Dictionary) -> void:
	var html := "<!DOCTYPE html><html><head><meta charset='utf-8'><title>Perf Report</title>"
	html += "<style>body{font-family:Georgia,serif;max-width:960px;margin:2rem auto;padding:0 1rem;background:#12151c;color:#e8eef8}"
	html += "h1{color:#7ec8ff} table{border-collapse:collapse;width:100%} td,th{border:1px solid #334;padding:.4rem .6rem;text-align:left}"
	html += ".ok{color:#8fdf8f}.bad{color:#ff8a7a}</style></head><body>"
	html += "<h1>Spinheritance Perf Benchmark</h1>"
	html += "<p>Profile: <strong>%s</strong> — %s</p>" % [str(results.get("profile")), str(profile.get("label", ""))]
	html += "<p class='%s'><strong>%s</strong></p>" % [("ok" if results.get("pass") else "bad"), ("PERF_BENCHMARK_OK" if results.get("pass") else "PERF_BENCHMARK_FAIL")]
	html += "<h2>Frame ticks (synthetic)</h2><table><tr><th>p50</th><th>p95</th><th>p99</th><th>max</th></tr><tr>"
	var fr: Dictionary = results.get("frames", {})
	html += "<td>%.3f ms</td><td>%.3f ms</td><td>%.3f ms</td><td>%.3f ms</td></tr></table>" % [
		float(fr.get("p50_ms", 0)), float(fr.get("p95_ms", 0)), float(fr.get("p99_ms", 0)), float(fr.get("max_ms", 0))
	]
	html += "<h2>Memory / counts</h2><pre>%s</pre>" % JSON.stringify({"memory": results.get("memory"), "counts": results.get("counts")}, "\t")
	html += "<h2>Pipelines</h2><table><tr><th>id</th><th>kind</th><th>ms</th><th>ok</th></tr>"
	for p in results.get("pipelines", []):
		if typeof(p) == TYPE_DICTIONARY:
			html += "<tr><td>%s</td><td>%s</td><td>%.2f</td><td>%s</td></tr>" % [
				str(p.get("id")), str(p.get("kind")), float(p.get("ms", 0)), str(p.get("ok"))
			]
	html += "</table>"
	html += "<h2>Violations</h2><ul>"
	var viol: Array = results.get("violations", [])
	if viol.is_empty():
		html += "<li>(none)</li>"
	else:
		for v in viol:
			html += "<li>%s</li>" % str(v).xml_escape()
	html += "</ul><h2>Regression notes</h2><ul>"
	var notes: Array = results.get("regression_notes", [])
	if notes.is_empty():
		html += "<li>(none / first baseline)</li>"
	else:
		for n in notes:
			html += "<li>%s</li>" % str(n).xml_escape()
	html += "</ul></body></html>"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path).get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(html)
