extends SceneTree
## Spinheritance headless benchmark. How to run: tools/bench/README.md.
##
## Boots res://scenes/main.tscn, then plays BENCH_TURNS scripted turns. Each turn:
##   1. stage a fight (main.qa_staging_fight, log open)
##   2. use up to BENCH_ITEMS hotbar items           -> tag "item_use"
##   3. one monster callout slash (_announce_slice)  -> tag "slash"
##   4. Take (_on_done) and wait for the fight to settle -> tag "take"
##   5. open Grandpa's Map read-only, idle, close     -> tag "map_idle"
## Every frame is logged (wall ms, process ms, node count).
## Every action is logged (wall ms, worst frame, node delta, full/light
## `_refresh` passes, combat-log rows).
##
## Headless runs a dummy renderer: numbers are CPU-side (GDScript, layout,
## node churn), not GPU / WebGL draw cost. Compare runs on the same machine.
##
## Env (all optional):
##   BENCH_TURNS=12        turns to play
##   BENCH_ITEMS=3         item uses per turn
##   BENCH_MAP_FRAMES=90   idle frames with the map open
##   BENCH_SEED=1          global RNG seed (combat rolls)
##   BENCH_OUT=<dir>       output folder (default user://bench)
##   BENCH_LABEL=<text>    free text copied into summary.json

const MAIN_SCENE := "res://scenes/main.tscn"
const SEATS := ["goblin", "ogre", "bandit", "dire_wolf", "skeleton", "wizard"]
## Chooser-free items so every use runs the full resolve path without a picker.
const ITEMS := ["arrow_head", "sai", "shield", "spiked_flail", "sledgehammer", "breastplate"]
const SETTLE_PHASES := ["ready", "fighting", "rest", "victory", "defeat", "title", "endless_clear"]
const BUDGET_MS := 16.7

var main: Node
var turns: int = 12
var items_per_turn: int = 3
var map_frames: int = 90
var rng_seed: int = 1
var out_dir: String = "user://bench"
var label: String = ""

var _t_start_us: int = 0
var _last_us: int = 0
var _frame_i: int = 0
var _turn: int = -1
var _tag: String = "boot"
var _frames_csv: PackedStringArray = PackedStringArray()
var _rec_frames: PackedFloat32Array = PackedFloat32Array()
var _rec_proc: PackedFloat32Array = PackedFloat32Array()
var _rows: Array = []
var _node_track: Array = []


func _initialize() -> void:
	turns = _env_int("BENCH_TURNS", turns)
	items_per_turn = _env_int("BENCH_ITEMS", items_per_turn)
	map_frames = _env_int("BENCH_MAP_FRAMES", map_frames)
	rng_seed = _env_int("BENCH_SEED", rng_seed)
	if OS.get_environment("BENCH_OUT") != "":
		out_dir = OS.get_environment("BENCH_OUT")
	label = OS.get_environment("BENCH_LABEL")
	seed(rng_seed)
	change_scene_to_file(MAIN_SCENE)
	for i in 600:
		await process_frame
		main = root.get_node_or_null("Main")
		if main != null and ("_campaign" in main) and main._campaign != null:
			break
	if main == null:
		print("BENCH_FAIL no Main node")
		quit(1)
		return
	for i in 60:
		await process_frame
	_frames_csv.append("i,t_ms,frame_ms,proc_ms,nodes,refresh_full,refresh_light,turn,tag")
	_t_start_us = Time.get_ticks_usec()
	_last_us = _t_start_us
	process_frame.connect(_tick)
	var nodes0 := _nodes()
	_node_track.append({"turn": -1, "nodes": nodes0, "log_nodes": 0, "log_lines": 0})
	for t in turns:
		_turn = t
		await _play_turn(t)
		var lg := _log_stats()
		_node_track.append({"turn": t, "nodes": _nodes(), "log_nodes": lg.nodes, "log_lines": lg.lines})
		print("BENCH_TURN %d nodes=%d log_nodes=%d log_lines=%d phase=%s" % [t, _nodes(), lg.nodes, lg.lines, str(main.phase)])
	process_frame.disconnect(_tick)
	_write_outputs()
	quit(0)


func _play_turn(t: int) -> void:
	_tag = "stage"
	var face: String = SEATS[t % SEATS.size()]
	var picks: Array = []
	for k in ITEMS.size():
		picks.append(ITEMS[(t + k) % ITEMS.size()])
	main.qa_staging_fight(SEATS, face, picks, true)
	## Cabin / playtest hub pause the tree at boot; staging does not unpause.
	paused = false
	await _settle(20)
	var used := 0
	for it in main.hotbar.duplicate():
		if used >= items_per_turn:
			break
		if str(main.phase) != "fighting" or typeof(it) != TYPE_DICTIONARY:
			break
		if bool(it.get("spent", false)):
			continue
		var uid: int = int(it.get("uid", -1))
		await _measure("item_use", str(it.get("card_id", "")), func(): await main._use_item(uid), 2400)
		used += 1
	if str(main.phase) == "fighting" and int(main.facing_index) >= 0:
		var fi: int = int(main.facing_index)
		var card: String = str(main.wheel[fi].get("card_id", "")) if fi < main.wheel.size() else ""
		await _measure("slash", card, func(): await main._announce_slice(fi), 600)
	if str(main.phase) == "fighting":
		await _measure("take", face, func():
			await main._on_done()
			var w := 0
			while not SETTLE_PHASES.has(str(main.phase)) and w < 900:
				await process_frame
				w += 1
		, 2400)
	if main.campaign_map != null and main._campaign != null:
		await _measure("map_idle", "", func():
			main.campaign_map.show_map(main._campaign.rules, main._campaign.state, main.monsters_by_id, {"read_only": true})
			await _settle(map_frames)
			main.campaign_map.hide_map()
		, map_frames + 60)
	paused = false


func _measure(tag: String, card: String, f: Callable, max_frames: int) -> void:
	_tag = tag
	var ph0: String = str(main.phase)
	var n0 := _nodes()
	var rf0 := _counter("bench_refresh_full")
	var rl0 := _counter("bench_refresh_light")
	var ru0 := _counter("bench_refresh_full_us")
	_rec_frames = PackedFloat32Array()
	_rec_proc = PackedFloat32Array()
	var done := {"v": false}
	var t0 := Time.get_ticks_usec()
	var runner := func():
		await f.call()
		done["v"] = true
	runner.call()
	var k := 0
	while not done["v"] and k < max_frames:
		await process_frame
		k += 1
	var wall := float(Time.get_ticks_usec() - t0) / 1000.0
	## Let call_deferred / next-frame refreshes land inside this action's window.
	await _settle(10)
	var mx := 0.0
	var mxp := 0.0
	var sum := 0.0
	var over := 0
	for v in _rec_frames:
		mx = maxf(mx, v)
		sum += v
		if v > 33.3:
			over += 1
	for v in _rec_proc:
		mxp = maxf(mxp, v)
	var rf := _counter("bench_refresh_full")
	var row := {
		"turn": _turn,
		"tag": tag,
		"card": card,
		"wall_ms": snappedf(wall, 0.1),
		"frames": _rec_frames.size(),
		"max_frame_ms": snappedf(mx, 0.01),
		"avg_frame_ms": snappedf(sum / maxf(1.0, float(_rec_frames.size())), 0.01),
		"max_proc_ms": snappedf(mxp, 0.01),
		"over_33": over,
		"nodes_before": n0,
		"nodes_after": _nodes(),
		"refresh_full": (rf - rf0) if rf >= 0 else -1,
		"refresh_light": (_counter("bench_refresh_light") - rl0) if rl0 >= 0 else -1,
		"refresh_full_ms": snappedf(float(_counter("bench_refresh_full_us") - ru0) / 1000.0, 0.01) if ru0 >= 0 else -1.0,
		"phase_before": ph0,
		"phase_after": str(main.phase),
		"hang": not done["v"],
		"paused_after": paused,
	}
	_rows.append(row)
	if not done["v"]:
		print("BENCH_HANG turn=%d tag=%s card=%s phase=%s paused=%s" % [_turn, tag, card, str(main.phase), str(paused)])
	_tag = "idle"


func _tick() -> void:
	var now := Time.get_ticks_usec()
	var ms := float(now - _last_us) / 1000.0
	_last_us = now
	var proc := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var nodes := _nodes()
	_frame_i += 1
	_frames_csv.append("%d,%.2f,%.3f,%.3f,%d,%d,%d,%d,%s" % [_frame_i, float(now - _t_start_us) / 1000.0, ms, proc, nodes, _counter("bench_refresh_full"), _counter("bench_refresh_light"), _turn, _tag])
	_rec_frames.push_back(ms)
	_rec_proc.push_back(proc)


func _settle(n: int) -> void:
	for i in n:
		await process_frame


func _nodes() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))


func _counter(name: String) -> int:
	if main == null or not (name in main):
		return -1
	return int(main.get(name))


func _log_stats() -> Dictionary:
	var lg: Node = main.get("log_label") if main != null else null
	if lg == null:
		return {"nodes": 0, "lines": 0}
	var lines := 0
	if lg.has_method("line_count"):
		lines = int(lg.line_count())
	elif "_plain" in lg:
		var plain: PackedStringArray = lg.get("_plain")
		lines = plain.size()
	return {"nodes": _count_desc(lg), "lines": lines}


func _count_desc(n: Node) -> int:
	var c := 0
	for ch in n.get_children():
		c += 1 + _count_desc(ch)
	return c


func _env_int(key: String, fallback: int) -> int:
	var v := OS.get_environment(key)
	return int(v) if v.is_valid_int() else fallback


func _write_outputs() -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	var by: Dictionary = {}
	for r in _rows:
		var t: String = r.tag
		if not by.has(t):
			by[t] = {"n": 0, "wall": [], "max": [], "avg": [], "rf": [], "rl": [], "rfms": [], "over": 0, "hang": 0, "over_budget_ms": 0.0}
		var b: Dictionary = by[t]
		b.n += 1
		b.wall.append(r.wall_ms)
		b.max.append(r.max_frame_ms)
		b.avg.append(r.avg_frame_ms)
		b.rf.append(r.refresh_full)
		b.rl.append(r.refresh_light)
		b.rfms.append(r.refresh_full_ms)
		b.over += int(r.over_33)
		b.hang += 1 if r.hang else 0
	## Over-budget ms per tag from the per-frame series (frames > 16.7 ms).
	for line in _frames_csv.slice(1):
		var p := line.split(",")
		var tg := p[8]
		if by.has(tg):
			by[tg].over_budget_ms += maxf(0.0, float(p[2]) - BUDGET_MS)
	var tags: Dictionary = {}
	for t in by.keys():
		var b: Dictionary = by[t]
		tags[t] = {
			"n": b.n,
			"wall_ms_med": _med(b.wall),
			"frame_max_ms_med": _med(b.max),
			"frame_max_ms_max": _mx(b.max),
			"frame_avg_ms_med": _med(b.avg),
			"frames_over_33": b.over,
			"over_budget_ms_total": snappedf(b.over_budget_ms, 0.1),
			"refresh_full_med": _med(b.rf),
			"refresh_full_max": _mx(b.rf),
			"refresh_light_med": _med(b.rl),
			"refresh_full_ms_med": _med(b.rfms),
			"hangs": b.hang,
		}
		print("BENCH_SUM %s n=%d wall_med=%.1f frame_max_med=%.2f frame_max_max=%.2f avg_med=%.2f over33=%d over_budget_ms=%.1f refresh_full_med=%s refresh_full_max=%s refresh_light_med=%s refresh_full_ms_med=%s hangs=%d" % [
			t, b.n, _med(b.wall), _med(b.max), _mx(b.max), _med(b.avg), b.over, b.over_budget_ms,
			str(_med(b.rf)), str(_mx(b.rf)), str(_med(b.rl)), str(_med(b.rfms)), b.hang])
	var hot: Array = tags.keys()
	hot.sort_custom(func(a, b): return float(tags[a].over_budget_ms_total) > float(tags[b].over_budget_ms_total))
	for i in mini(3, hot.size()):
		print("BENCH_HOT %d %s over_budget_ms=%.1f" % [i + 1, hot[i], float(tags[hot[i]].over_budget_ms_total)])
	var first: Dictionary = _node_track[0]
	var last: Dictionary = _node_track[-1]
	var growth := float(int(last.nodes) - int(first.nodes)) / maxf(1.0, float(turns))
	print("BENCH_NODES start=%d end=%d per_turn=%.1f log_nodes_end=%d log_lines_end=%d" % [int(first.nodes), int(last.nodes), growth, int(last.log_nodes), int(last.log_lines)])
	var summary := {
		"label": label,
		"engine": Engine.get_version_info().get("string", ""),
		"turns": turns,
		"items_per_turn": items_per_turn,
		"map_frames": map_frames,
		"seed": rng_seed,
		"frames": _frame_i,
		"tags": tags,
		"nodes": {"start": first.nodes, "end": last.nodes, "per_turn": snappedf(growth, 0.1)},
		"per_turn": _node_track,
		"hot": hot.slice(0, 3),
	}
	_write(out_dir.path_join("summary.json"), JSON.stringify(summary, "  "))
	_write(out_dir.path_join("frames.csv"), "\n".join(_frames_csv))
	var cols := ["turn", "tag", "card", "wall_ms", "frames", "max_frame_ms", "avg_frame_ms", "max_proc_ms", "over_33", "nodes_before", "nodes_after", "refresh_full", "refresh_light", "refresh_full_ms", "phase_before", "phase_after", "hang", "paused_after"]
	var lines := PackedStringArray([",".join(cols)])
	for r in _rows:
		var vals := PackedStringArray()
		for c in cols:
			vals.append(str(r[c]))
		lines.append(",".join(vals))
	_write(out_dir.path_join("actions.csv"), "\n".join(lines))
	print("BENCH_OUT ", ProjectSettings.globalize_path(out_dir))
	print("BENCH_OK")


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		print("BENCH_WRITE_FAIL ", path)
		return
	f.store_string(text)
	f.close()


func _med(a: Array) -> float:
	if a.is_empty():
		return 0.0
	var s := a.duplicate()
	s.sort()
	return float(s[s.size() / 2])


func _mx(a: Array) -> float:
	var m := -INF
	for v in a:
		m = maxf(m, float(v))
	return m if m != -INF else 0.0
