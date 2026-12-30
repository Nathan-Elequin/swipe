extends SceneTree
## Headless: matchup_engine quick/full pairing, budget, rows, noisy sim smoke.
## Run: godot --headless --path . --script res://scripts/dev/matchup_engine_selftest.gd

const ENG_PATH := "res://scripts/matchup/matchup_engine.gd"
const CAT_PATH := "res://scripts/matchup/matchup_catalog.gd"
const CATALOG_JSON := "res://data/catalog.json"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	if not ResourceLoader.exists(ENG_PATH):
		push_error("missing matchup_engine.gd")
		quit(1)
		return
	var Eng = load(ENG_PATH)
	failed = _check("budget_0", Eng.full_budget(0) == 0) or failed
	failed = _check("budget_1", Eng.full_budget(1) == 0) or failed
	failed = _check("budget_2", Eng.full_budget(2) == 1) or failed
	failed = _check("budget_3", Eng.full_budget(3) == 3) or failed
	## 1.5n total pairs (≈3 appearances/card), capped at C(n,2), floored at n-1.
	failed = _check("budget_4", Eng.full_budget(4) == 6) or failed
	failed = _check("budget_20", Eng.full_budget(20) == 30) or failed
	failed = _check("budget_34", Eng.full_budget(34) == 51) or failed
	failed = _check("budget_39", Eng.full_budget(39) == 59) or failed
	failed = _check("budget_19", Eng.full_budget(19) == 29) or failed
	failed = _check("budget_35", Eng.full_budget(35) == 53) or failed
	failed = _check("budget_40", Eng.full_budget(40) == 60) or failed

	var eng = Eng.new()
	## Quick: 10 rounds, no repeats, both sides flip across seeds.
	var pool := {
		1: ["a1", "a2", "a3", "a4"],
		2: ["b1", "b2", "b3", "b4"],
		3: ["c1", "c2", "c3", "c4"],
	}
	eng.start_quick("item", pool, 10, {}, 7)
	var seen_pairs: Dictionary = {}
	var left_first := 0
	var rounds := 0
	while not eng.is_done():
		var pair: Dictionary = eng.next_pair()
		if pair.is_empty():
			break
		rounds += 1
		var key := _key(str(pair.left), str(pair.right))
		failed = _check("quick_no_repeat_%s" % key, not seen_pairs.has(key)) or failed
		seen_pairs[key] = true
		if str(pair.left) < str(pair.right):
			left_first += 1
		## Always pick left.
		var pick: Dictionary = eng.record(str(pair.left), 12)
		failed = _check("quick_pick_mode", str(pick.get("mode", "")) == "quick") or failed
		failed = _check("quick_pick_session", str(pick.get("session", "")) == eng.session()) or failed
	failed = _check("quick_rounds", rounds == 10) or failed
	failed = _check("quick_done", eng.is_done()) or failed
	failed = _check("quick_picks", eng.picks().size() == 10) or failed

	## Full Swiss: every id appears, graph connected, row keys present.
	var ids: Array = []
	for i in range(12):
		ids.append("x%02d" % i)
	eng.start_full("monster", 2, ids, {}, 99)
	var first: Dictionary = eng.next_pair()
	failed = _check("full_total_field", int(first.get("total", -1)) == Eng.full_budget(ids.size())) or failed
	failed = _check("full_round1", int(first.get("round", -1)) == 1) or failed
	## Restart so the walk owns every pair from a clean pending state.
	eng.start_full("monster", 2, ids, {}, 99)
	var degree: Dictionary = {}
	for id in ids:
		degree[id] = 0
	var edges: Array = []
	while not eng.is_done():
		var p2: Dictionary = eng.next_pair()
		if p2.is_empty():
			break
		failed = _check("full_group", int(p2.get("group", 0)) == 2) or failed
		## Deterministic: prefer the lexicographically larger id.
		var w: String = str(p2.left)
		if str(p2.right) > w:
			w = str(p2.right)
		eng.record(w, 5)
		degree[str(p2.left)] = int(degree[str(p2.left)]) + 1
		degree[str(p2.right)] = int(degree[str(p2.right)]) + 1
		edges.append([str(p2.left), str(p2.right)])
	failed = _check("full_pick_count", eng.picks().size() == Eng.full_budget(12)) or failed
	var unseen := 0
	for id2 in ids:
		if int(degree[id2]) <= 0:
			unseen += 1
	failed = _check("full_all_seen", unseen == 0) or failed
	failed = _check("full_connected", _connected(ids, edges)) or failed
	var rows: Dictionary = eng.rows()
	for r in ["S", "A", "B", "C", "D", "F"]:
		failed = _check("row_%s" % r, rows.has(r)) or failed
	var placed := 0
	for r2 in rows.keys():
		placed += (rows[r2] as Array).size()
	failed = _check("rows_cover", placed == 12) or failed

	## Close win moves mid-run ratings less than a normal win; flag on pick; omitted = false.
	eng.start_full("item", 1, ["p1", "p2", "p3", "p4"], {}, 42)
	var pair_n: Dictionary = eng.next_pair()
	var left_n: String = str(pair_n.get("left", ""))
	var right_n: String = str(pair_n.get("right", ""))
	var before_w: float = eng.rating_of(left_n)
	var before_l: float = eng.rating_of(right_n)
	var normal_pick: Dictionary = eng.record(left_n, 5, false)
	failed = _check("normal_no_close_key", not normal_pick.has("close") or not bool(normal_pick.get("close", false))) or failed
	var delta_normal_w: float = absf(eng.rating_of(left_n) - before_w)
	var delta_normal_l: float = absf(eng.rating_of(right_n) - before_l)
	eng.start_full("item", 1, ["p1", "p2", "p3", "p4"], {}, 42)
	var pair_c: Dictionary = eng.next_pair()
	var left_c: String = str(pair_c.get("left", ""))
	var right_c: String = str(pair_c.get("right", ""))
	var before_cw: float = eng.rating_of(left_c)
	var before_cl: float = eng.rating_of(right_c)
	var close_pick: Dictionary = eng.record(left_c, 5, true)
	failed = _check("close_flag_set", bool(close_pick.get("close", false))) or failed
	var delta_close_w: float = absf(eng.rating_of(left_c) - before_cw)
	var delta_close_l: float = absf(eng.rating_of(right_c) - before_cl)
	failed = _check("close_moves_winner_less", delta_close_w < delta_normal_w - 0.01) or failed
	failed = _check("close_moves_loser_less", delta_close_l < delta_normal_l - 0.01) or failed
	## Old picks without close still resume.
	eng.start_full("item", 1, ["p1", "p2", "p3", "p4"], {}, 55)
	var pair_old: Dictionary = eng.next_pair()
	var old_rec: Dictionary = eng.record(str(pair_old.get("left", "")), 3)
	old_rec.erase("close")
	eng._picks[eng._picks.size() - 1] = old_rec
	var pend_old: Dictionary = eng.next_pair()
	var eng_old = Eng.new()
	var ok_old: bool = eng_old.resume_full(
		"item", 1, ["p1", "p2", "p3", "p4"], {}, 55, eng.session(), [old_rec], pend_old
	)
	failed = _check("resume_without_close", ok_old) or failed
	failed = _check("resume_old_no_close", not bool((eng_old.picks()[0] as Dictionary).get("close", false))) or failed

	## Resume after N picks restores the same pending pair (same seed).
	eng.start_full("item", 1, ids, {}, 777)
	var seed_r: int = int(eng.seed_value())
	var sess_r: String = str(eng.session())
	var saved_picks: Array = []
	for _k in 4:
		var pr: Dictionary = eng.next_pair()
		var rec: Dictionary = eng.record(str(pr.get("left", "")), 9)
		rec["extra_flag"] = 1
		eng._picks[eng._picks.size() - 1] = rec
		saved_picks.append(rec)
	var pending_r: Dictionary = eng.next_pair()
	var eng_r = Eng.new()
	var resumed: bool = eng_r.resume_full(
		"item", 1, ids, {}, seed_r, sess_r, saved_picks, pending_r
	)
	failed = _check("resume_ok", resumed) or failed
	failed = _check("resume_completed", eng_r.completed() == 4) or failed
	var pend_r: Dictionary = eng_r.pending_pair()
	failed = _check("resume_left", str(pend_r.get("left", "")) == str(pending_r.get("left", ""))) or failed
	failed = _check("resume_right", str(pend_r.get("right", "")) == str(pending_r.get("right", ""))) or failed
	failed = _check("resume_extra_flag", int((eng_r.picks()[0] as Dictionary).get("extra_flag", 0)) == 1) or failed

	## Noisy synthetic player on a real group size — smoke that budget finishes.
	failed = _sim_smoke(Eng, failed) or failed

	## Catalog counts still match engine expectations for live Rare items.
	if ResourceLoader.exists(CAT_PATH):
		var Cat = load(CAT_PATH)
		var cat = Cat.new()
		var items: Dictionary = {}
		var monsters: Dictionary = {}
		_load_catalog(items, monsters)
		cat.setup(items, monsters, null)
		var rare: Array = []
		for c in cat.cards("item", 3):
			rare.append(str(c.get("id", "")))
		failed = _check("rare_n", rare.size() == 19) or failed
		failed = _check("rare_budget", Eng.full_budget(rare.size()) == 29) or failed

	if failed:
		push_error("matchup_engine self-test failed")
		quit(1)
	else:
		print("MATCHUP_ENGINE_OK")
		quit(0)


func _sim_smoke(Eng, failed: bool) -> bool:
	var eng = Eng.new()
	var ids: Array = []
	for i in range(22):
		ids.append("s%02d" % i)
	## Latent strength = index (higher id suffix stronger). Low noise so BT
	## should put the top cards in the high rows.
	eng.start_full("item", 1, ids, {}, 123)
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	while not eng.is_done():
		var pair: Dictionary = eng.next_pair()
		if pair.is_empty():
			break
		var a: String = str(pair.left)
		var b: String = str(pair.right)
		var sa := float(a.substr(1))
		var sb := float(b.substr(1))
		var p_a := 1.0 / (1.0 + exp(-(sa - sb) / 1.25))
		var winner: String = a if rng.randf() < p_a else b
		eng.record(winner, 1)
	failed = _check("sim_budget", eng.picks().size() == Eng.full_budget(22)) or failed
	var rows: Dictionary = eng.rows()
	## Mean latent of S should beat mean latent of F.
	var mean_s := _row_mean_latent(rows.get("S", []))
	var mean_f := _row_mean_latent(rows.get("F", []))
	failed = _check("sim_s_beats_f", mean_s > mean_f) or failed
	return failed


func _row_mean_latent(ids: Array) -> float:
	if ids.is_empty():
		return 0.0
	var sum := 0.0
	for raw in ids:
		sum += float(str(raw).substr(1))
	return sum / float(ids.size())


func _connected(ids: Array, edges: Array) -> bool:
	var parent: Dictionary = {}
	for id in ids:
		parent[str(id)] = str(id)
	for e in edges:
		var a: String = str(e[0])
		var b: String = str(e[1])
		var ra := _find(parent, a)
		var rb := _find(parent, b)
		if ra != rb:
			parent[rb] = ra
	var root := ""
	for id2 in ids:
		var r: String = _find(parent, str(id2))
		if root == "":
			root = r
		elif r != root:
			return false
	return true


func _find(parent: Dictionary, id: String) -> String:
	var r: String = str(parent.get(id, id))
	if r != id:
		r = _find(parent, r)
		parent[id] = r
	return r


func _key(a: String, b: String) -> String:
	if a < b:
		return "%s|%s" % [a, b]
	return "%s|%s" % [b, a]


func _load_catalog(items: Dictionary, monsters: Dictionary) -> void:
	var f := FileAccess.open(CATALOG_JSON, FileAccess.READ)
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return
	for it in (data as Dictionary).get("items", []):
		if typeof(it) == TYPE_DICTIONARY and str(it.get("id", "")) != "":
			items[str(it["id"])] = it
	for m in (data as Dictionary).get("monsters", []):
		if typeof(m) == TYPE_DICTIONARY and str(m.get("id", "")) != "":
			monsters[str(m["id"])] = m


func _check(name: String, ok: bool) -> bool:
	print("CASE %s ok=%s" % [name, ok])
	if not ok:
		push_error("CASE failed: %s" % name)
	return not ok
