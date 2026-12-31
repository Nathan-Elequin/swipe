extends RefCounted
## Matchup pair scheduler — quick (10 info-max rounds) and full (Swiss + BT → S–F).
## No class_name. Shell loads with ResourceLoader / load().

const ROW_IDS: PackedStringArray = ["S", "A", "B", "C", "D", "F"]
const ELO_START := 1500.0
const ELO_K := 32.0
const BT_L2 := 0.25
const BT_ITERS := 100
const BT_LR := 0.4


var _kind: String = ""
var _mode: String = "" ## "quick" | "full"
var _session: String = ""
var _seed: int = 0
var _rng := RandomNumberGenerator.new()

var _pool_by_group: Dictionary = {} ## quick: {1:[ids],2:[ids],3:[ids]}
var _community_by_group: Dictionary = {} ## quick
var _group: int = 0 ## full
var _ids: Array = [] ## full active ids
var _community: Dictionary = {} ## full one-group community

var _total: int = 0
var _round: int = 0 ## completed pairs; next pair uses round+1
var _picks: Array = []
var _seen: Dictionary = {} ## "a|b" -> true
var _pending: Dictionary = {} ## current Pair or {}
var _ratings: Dictionary = {} ## id -> float (online Elo for mid-run pairing)
var _wins: Dictionary = {} ## id -> int
var _games: Dictionary = {} ## id -> int
var _parent: Dictionary = {} ## union-find for connectivity
var _results: Array = [] ## [{w,l}] for end BT refit
var _swiss_queue: Array = [] ## pending [a,b] pairs for current Swiss round
var _done_flag: bool = false


## Total matchups ≈ 1.5n (≈3 appearances/card), never below n-1 (connectivity),
## never above C(n,2). See docs/dev/matchup-math.md.
static func full_budget(n: int) -> int:
	if n < 2:
		return 0
	var info_target: int = int(round(1.5 * float(n)))
	var want: int = maxi(n - 1, info_target)
	var max_pairs: int = n * (n - 1) / 2
	return mini(want, max_pairs)


func start_quick(
	kind: String,
	pool_by_group: Dictionary,
	rounds: int = 10,
	community_by_group: Dictionary = {},
	seed: int = 0
) -> void:
	_reset(kind, "quick", seed)
	_pool_by_group = pool_by_group.duplicate(true)
	_community_by_group = community_by_group.duplicate(true)
	_total = maxi(0, rounds)
	for g in [1, 2, 3]:
		var ids: Array = _pool_by_group.get(g, [])
		var community: Dictionary = _community_by_group.get(g, {})
		for raw in ids:
			_ensure_card(str(raw), community)
	_pending = {}
	_done_flag = _total <= 0 or _eligible_groups().is_empty()


func start_full(
	kind: String,
	group: int,
	ids: Array,
	community: Dictionary = {},
	seed: int = 0
) -> void:
	_reset(kind, "full", seed)
	_group = clampi(group, 1, 3)
	_ids = []
	for raw in ids:
		var id: String = str(raw)
		if id == "" or _ids.has(id):
			continue
		_ids.append(id)
	_ids.sort()
	_community = community.duplicate(true)
	for id in _ids:
		_ensure_card(id, _community)
		_parent[id] = id
		_wins[id] = 0
	_total = full_budget(_ids.size())
	_swiss_queue = []
	_pending = {}
	_done_flag = _total <= 0


func next_pair() -> Dictionary:
	if _done_flag or _round >= _total:
		_done_flag = true
		_pending = {}
		return {}
	if not _pending.is_empty():
		return _pending.duplicate(true)
	var pair: Dictionary = {}
	if _mode == "quick":
		pair = _next_quick_pair()
	else:
		pair = _next_full_pair()
	if pair.is_empty():
		_done_flag = true
		_pending = {}
		return {}
	_pending = pair
	return pair.duplicate(true)


## Record a pick. Optional close=true → soft 0.75/0.25 outcome for BT + mid-run Elo
## (wins/games stay integer). Missing close on old saves reads as a normal win.
func record(winner: String, ms: int, close: bool = false) -> Dictionary:
	if _pending.is_empty():
		return {}
	var left: String = str(_pending.get("left", ""))
	var right: String = str(_pending.get("right", ""))
	var w: String = str(winner)
	if w != left and w != right:
		return {}
	var loser: String = right if w == left else left
	var g: int = int(_pending.get("group", _group))
	var is_close: bool = bool(close)
	_apply_result(w, loser, is_close)
	_mark_seen(left, right)
	var y: float = 0.75 if is_close else 1.0
	_results.append({"w": w, "l": loser, "y": y})
	if _mode == "full":
		_uf_union(left, right)
	var pick := {
		"winner": w,
		"loser": loser,
		"kind": _kind,
		"group": g,
		"mode": _mode,
		"round": int(_pending.get("round", _round + 1)),
		"ms": maxi(0, ms),
		"session": _session,
	}
	if is_close:
		pick["close"] = true
	_picks.append(pick)
	_round += 1
	_pending = {}
	if _round >= _total:
		_done_flag = true
	return pick.duplicate(true)


func is_done() -> bool:
	return _done_flag or _round >= _total


func picks() -> Array:
	return _picks.duplicate(true)


func rows() -> Dictionary:
	var ids: Array = _ids_for_rows()
	if ids.is_empty():
		return _empty_rows()
	var strengths: Dictionary = _bradley_terry(ids)
	ids.sort_custom(func(a, b) -> bool:
		var ra: float = float(strengths.get(str(a), 0.0))
		var rb: float = float(strengths.get(str(b), 0.0))
		if is_equal_approx(ra, rb):
			return str(a) < str(b)
		return ra > rb
	)
	return _split_six(ids)


func session() -> String:
	return _session


func seed_value() -> int:
	return _seed


func total() -> int:
	return _total


func completed() -> int:
	return _round


func pending_pair() -> Dictionary:
	return _pending.duplicate(true) if not _pending.is_empty() else {}


func ids() -> Array:
	if _mode == "full":
		return _ids.duplicate()
	var out: Array = []
	for g in [1, 2, 3]:
		for raw in _pool_by_group.get(g, []):
			out.append(str(raw))
	return out


## Replay a saved full run to the same pending pair. Returns false if the save
## cannot be rebuilt (catalog drift, corrupt picks, or seed mismatch).
func resume_full(
	kind: String,
	group: int,
	ids: Array,
	community: Dictionary,
	seed: int,
	session_id: String,
	saved_picks: Array,
	saved_pending: Dictionary
) -> bool:
	if seed == 0:
		return false
	start_full(kind, group, ids, community, seed)
	if session_id.strip_edges() != "":
		_session = session_id
	for raw in saved_picks:
		if typeof(raw) != TYPE_DICTIONARY:
			return false
		var saved: Dictionary = raw
		var pair: Dictionary = next_pair()
		if pair.is_empty():
			return false
		var winner: String = str(saved.get("winner", ""))
		var left: String = str(pair.get("left", ""))
		var right: String = str(pair.get("right", ""))
		if winner != left and winner != right:
			return false
		var ms: int = int(saved.get("ms", 0))
		var was_close: bool = bool(saved.get("close", false))
		var recorded: Dictionary = record(winner, ms, was_close)
		if recorded.is_empty():
			return false
		## Preserve the whole saved Pick dictionary (close and any extras).
		var keep: Dictionary = saved.duplicate(true)
		keep["session"] = _session
		keep["kind"] = _kind
		keep["mode"] = "full"
		keep["group"] = int(keep.get("group", _group))
		if was_close:
			keep["close"] = true
		elif keep.has("close") and not bool(keep.get("close", false)):
			keep.erase("close")
		_picks[_picks.size() - 1] = keep
	if is_done():
		return saved_pending.is_empty()
	var rebuilt: Dictionary = next_pair()
	if rebuilt.is_empty():
		return saved_pending.is_empty()
	if saved_pending.is_empty():
		return true
	var want_l: String = str(saved_pending.get("left", ""))
	var want_r: String = str(saved_pending.get("right", ""))
	var rl: String = str(rebuilt.get("left", ""))
	var rr: String = str(rebuilt.get("right", ""))
	## Same unordered pair required — orientation may be restored from the save.
	if not ((rl == want_l and rr == want_r) or (rl == want_r and rr == want_l)):
		return false
	_pending = {
		"left": want_l,
		"right": want_r,
		"group": int(saved_pending.get("group", _group)),
		"round": int(saved_pending.get("round", _round + 1)),
		"total": _total,
	}
	return true


func _reset(kind: String, mode: String, seed: int) -> void:
	_kind = _norm_kind(kind)
	_mode = mode
	if seed != 0:
		_seed = seed
		_rng.seed = seed
	else:
		_rng.randomize()
		## Persist a concrete seed so full-run saves can resume the same schedule.
		_seed = int(_rng.randi())
		if _seed == 0:
			_seed = 1
		_rng.seed = _seed
	_session = "m-%d-%d" % [Time.get_unix_time_from_system(), abs(_seed)]
	_pool_by_group = {}
	_community_by_group = {}
	_group = 0
	_ids = []
	_community = {}
	_total = 0
	_round = 0
	_picks = []
	_seen = {}
	_pending = {}
	_ratings = {}
	_wins = {}
	_games = {}
	_parent = {}
	_results = []
	_swiss_queue = []
	_done_flag = false


func _norm_kind(kind: String) -> String:
	var k: String = kind.strip_edges().to_lower()
	if k == "items" or k == "item":
		return "item"
	return "monster"


func _ensure_card(id: String, community: Dictionary) -> void:
	if _ratings.has(id):
		return
	var rating: float = ELO_START
	var cards: Variant = community.get("cards", {})
	if typeof(cards) == TYPE_DICTIONARY and (cards as Dictionary).has(id):
		var row: Variant = (cards as Dictionary)[id]
		if typeof(row) == TYPE_DICTIONARY and (row as Dictionary).has("rating"):
			rating = float((row as Dictionary).get("rating", ELO_START))
	_ratings[id] = rating
	_games[id] = 0
	_wins[id] = int(_wins.get(id, 0))


func _eligible_groups() -> Array:
	var out: Array = []
	for g in [1, 2, 3]:
		var ids: Array = _pool_by_group.get(g, [])
		if _has_open_pair(ids):
			out.append(g)
	return out


func _has_open_pair(ids: Array) -> bool:
	var n: int = ids.size()
	if n < 2:
		return false
	for i in range(n):
		for j in range(i + 1, n):
			if not _seen.has(_pair_key(str(ids[i]), str(ids[j]))):
				return true
	return false


func _next_quick_pair() -> Dictionary:
	var groups: Array = _eligible_groups()
	if groups.is_empty():
		return {}
	var g: int = int(groups[_rng.randi_range(0, groups.size() - 1)])
	var ids: Array = []
	for raw in _pool_by_group.get(g, []):
		ids.append(str(raw))
	var community: Dictionary = _community_by_group.get(g, {})
	var picked: PackedStringArray = _best_info_pair(ids, community)
	if picked.size() < 2:
		return {}
	return _make_pair(picked[0], picked[1], g)


func _next_full_pair() -> Dictionary:
	if _ids.size() < 2:
		return {}
	while _swiss_queue.is_empty() and _round + _swiss_queue.size() < _total:
		_fill_swiss_round()
		if _swiss_queue.is_empty():
			break
	if _swiss_queue.is_empty():
		## Fallback: any open informative pair.
		var picked: PackedStringArray = _best_info_pair(_ids, _community)
		if picked.size() < 2:
			return {}
		return _make_pair(picked[0], picked[1], _group)
	var slot: Array = _swiss_queue.pop_front()
	return _make_pair(str(slot[0]), str(slot[1]), _group)


## Balanced Swiss round: bridge components while disconnected, else pair by
## similar win totals / games among unpaired cards. Stops at remaining budget.
func _fill_swiss_round() -> void:
	_swiss_queue = []
	var remaining_budget: int = _total - _round
	if remaining_budget <= 0 or _ids.size() < 2:
		return
	var ncomp: int = _component_count(_ids)
	var order: Array = _ids.duplicate()
	## Strict weak order only — never use RNG inside the comparator.
	var flip_ties: bool = (_rng.randi() % 2) == 1
	order.sort_custom(func(a, b) -> bool:
		var wa: int = int(_wins.get(str(a), 0))
		var wb: int = int(_wins.get(str(b), 0))
		if wa != wb:
			return wa > wb
		var ga: int = int(_games.get(str(a), 0))
		var gb: int = int(_games.get(str(b), 0))
		if ga != gb:
			return ga < gb
		if flip_ties:
			return str(a) > str(b)
		return str(a) < str(b)
	)
	var used: Dictionary = {}
	## 1) Bridges first while the comparison graph is disconnected.
	if ncomp > 1:
		for i in range(order.size()):
			if _swiss_queue.size() >= remaining_budget:
				break
			var a: String = str(order[i])
			if used.has(a):
				continue
			for j in range(i + 1, order.size()):
				var b: String = str(order[j])
				if used.has(b):
					continue
				if _uf_find(a) == _uf_find(b):
					continue
				if _seen.has(_pair_key(a, b)):
					continue
				used[a] = true
				used[b] = true
				_swiss_queue.append([a, b])
				break
	## 2) Swiss: walk the standings list and pair each free card with the
	## nearest free opponent it has not already faced.
	for i in range(order.size()):
		if _swiss_queue.size() >= remaining_budget:
			break
		var a2: String = str(order[i])
		if used.has(a2):
			continue
		for j2 in range(i + 1, order.size()):
			var b2: String = str(order[j2])
			if used.has(b2):
				continue
			if _seen.has(_pair_key(a2, b2)):
				continue
			## Avoid re-queuing a pair already staged this round.
			var already := false
			for slot in _swiss_queue:
				if _pair_key(str(slot[0]), str(slot[1])) == _pair_key(a2, b2):
					already = true
					break
			if already:
				continue
			used[a2] = true
			used[b2] = true
			_swiss_queue.append([a2, b2])
			break


func _best_info_pair(ids: Array, community: Dictionary) -> PackedStringArray:
	var best_a := ""
	var best_b := ""
	var best_score := -1.0e30
	var community_games: Dictionary = {}
	var cards: Variant = community.get("cards", {})
	if typeof(cards) == TYPE_DICTIONARY:
		for cid in (cards as Dictionary).keys():
			var row: Variant = (cards as Dictionary)[cid]
			if typeof(row) == TYPE_DICTIONARY:
				community_games[str(cid)] = int((row as Dictionary).get("games", 0))
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			var a: String = str(ids[i])
			var b: String = str(ids[j])
			if _seen.has(_pair_key(a, b)):
				continue
			_ensure_card(a, community)
			_ensure_card(b, community)
			var ga: int = int(_games.get(a, 0)) + int(community_games.get(a, 0))
			var gb: int = int(_games.get(b, 0)) + int(community_games.get(b, 0))
			var under: float = -float(ga + gb)
			var ra: float = float(_ratings.get(a, ELO_START))
			var rb: float = float(_ratings.get(b, ELO_START))
			var close: float = -absf(ra - rb)
			var jitter: float = _rng.randf() * 0.01
			var score: float = under * 50.0 + close * 0.05 + jitter
			if score > best_score:
				best_score = score
				best_a = a
				best_b = b
	if best_a == "" or best_b == "":
		return PackedStringArray()
	return PackedStringArray([best_a, best_b])


func _make_pair(a: String, b: String, group: int) -> Dictionary:
	var left := a
	var right := b
	if _rng.randf() < 0.5:
		left = b
		right = a
	return {
		"left": left,
		"right": right,
		"group": group,
		"round": _round + 1,
		"total": _total,
	}


func _apply_result(winner: String, loser: String, close: bool = false) -> void:
	## Mid-run Elo uses the same soft target as end-of-run BT (0.75 close / 1.0 normal).
	var yw: float = 0.75 if close else 1.0
	var yl: float = 1.0 - yw
	var rw: float = float(_ratings.get(winner, ELO_START))
	var rl: float = float(_ratings.get(loser, ELO_START))
	var expected: float = 1.0 / (1.0 + pow(10.0, (rl - rw) / 400.0))
	_ratings[winner] = rw + ELO_K * (yw - expected)
	_ratings[loser] = rl + ELO_K * (yl - (1.0 - expected))
	_games[winner] = int(_games.get(winner, 0)) + 1
	_games[loser] = int(_games.get(loser, 0)) + 1
	## Win/game counts stay integers — a close pick still counts as one win.
	_wins[winner] = int(_wins.get(winner, 0)) + 1


## Online / mid-run rating for tests and pairing diagnostics.
func rating_of(id: String) -> float:
	return float(_ratings.get(str(id), ELO_START))


func _mark_seen(a: String, b: String) -> void:
	_seen[_pair_key(a, b)] = true


func _pair_key(a: String, b: String) -> String:
	if a < b:
		return "%s|%s" % [a, b]
	return "%s|%s" % [b, a]


func _uf_find(id: String) -> String:
	if not _parent.has(id):
		_parent[id] = id
		return id
	var root: String = str(_parent[id])
	if root != id:
		root = _uf_find(root)
		_parent[id] = root
	return root


func _uf_union(a: String, b: String) -> void:
	var ra: String = _uf_find(a)
	var rb: String = _uf_find(b)
	if ra != rb:
		_parent[rb] = ra


func _component_count(ids: Array) -> int:
	var roots: Dictionary = {}
	for raw in ids:
		roots[_uf_find(str(raw))] = true
	return roots.size()


## Regularized Bradley–Terry refit over recorded results (end-of-run ranking).
func _bradley_terry(ids: Array) -> Dictionary:
	var s: Dictionary = {}
	for id in ids:
		s[str(id)] = 0.0
	if _results.is_empty():
		## Fall back to online Elo mapped around 0 when no BT data.
		for id2 in ids:
			s[str(id2)] = (float(_ratings.get(str(id2), ELO_START)) - ELO_START) / 400.0
		return s
	var id_set: Dictionary = {}
	for id3 in ids:
		id_set[str(id3)] = true
	for _iter in range(BT_ITERS):
		var grad: Dictionary = {}
		for id4 in ids:
			var key: String = str(id4)
			grad[key] = -BT_L2 * float(s[key])
		for row in _results:
			var w: String = str(row.get("w", ""))
			var l: String = str(row.get("l", ""))
			if not id_set.has(w) or not id_set.has(l):
				continue
			var diff: float = float(s[w]) - float(s[l])
			## sigmoid(diff) = P(w beats l)
			var p: float = 1.0 / (1.0 + exp(clampf(-diff, -60.0, 60.0)))
			## Soft target: 1.0 normal win, 0.75 close win (see matchup-math.md).
			var y: float = float(row.get("y", 1.0))
			var err: float = y - p
			grad[w] = float(grad[w]) + err
			grad[l] = float(grad[l]) - err
		for id5 in ids:
			var k2: String = str(id5)
			s[k2] = float(s[k2]) + BT_LR * float(grad[k2])
	## Center strengths.
	var mean: float = 0.0
	for id6 in ids:
		mean += float(s[str(id6)])
	mean /= float(maxi(ids.size(), 1))
	for id7 in ids:
		s[str(id7)] = float(s[str(id7)]) - mean
	return s


func _ids_for_rows() -> Array:
	if _mode == "full":
		return _ids.duplicate()
	var seen_ids: Dictionary = {}
	for p in _picks:
		seen_ids[str(p.get("winner", ""))] = true
		seen_ids[str(p.get("loser", ""))] = true
	var out: Array = []
	for id in seen_ids.keys():
		if str(id) != "":
			out.append(str(id))
	return out


func _empty_rows() -> Dictionary:
	var rows := {}
	for r in ROW_IDS:
		rows[r] = []
	return rows


func _split_six(ranked_ids: Array) -> Dictionary:
	var rows: Dictionary = _empty_rows()
	var n: int = ranked_ids.size()
	if n <= 0:
		return rows
	var base: int = n / 6
	var rem: int = n % 6
	var idx: int = 0
	for i in range(ROW_IDS.size()):
		var take: int = base + (1 if i < rem else 0)
		var bucket: Array = []
		for _k in range(take):
			if idx >= n:
				break
			bucket.append(str(ranked_ids[idx]))
			idx += 1
		rows[ROW_IDS[i]] = bucket
	return rows
