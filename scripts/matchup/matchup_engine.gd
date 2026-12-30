extends RefCounted
## Matchup pair scheduler — quick (10 info-max rounds) and full (Swiss seed → S–F rows).
## No class_name. Shell loads with ResourceLoader / load().

const ROW_IDS: PackedStringArray = ["S", "A", "B", "C", "D", "F"]
const ELO_START := 1500.0
const ELO_K := 32.0


var _kind: String = ""
var _mode: String = "" ## "quick" | "full"
var _session: String = ""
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
var _ratings: Dictionary = {} ## id -> float
var _games: Dictionary = {} ## id -> int
var _parent: Dictionary = {} ## union-find for connectivity
var _done_flag: bool = false


## Target ~1.5 appearances/card (= 0.75n pairs), raised to n-1 so the graph can connect,
## capped at C(n,2). See docs/dev/matchup-math.md.
static func full_budget(n: int) -> int:
	if n < 2:
		return 0
	var info_target: int = int(ceil(0.75 * float(n)))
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
	_total = full_budget(_ids.size())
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


func record(winner: String, ms: int) -> Dictionary:
	if _pending.is_empty():
		return {}
	var left: String = str(_pending.get("left", ""))
	var right: String = str(_pending.get("right", ""))
	var w: String = str(winner)
	if w != left and w != right:
		return {}
	var loser: String = right if w == left else left
	var g: int = int(_pending.get("group", _group))
	_apply_result(w, loser)
	_mark_seen(left, right)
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
	ids.sort_custom(func(a, b) -> bool:
		var ra: float = float(_ratings.get(str(a), ELO_START))
		var rb: float = float(_ratings.get(str(b), ELO_START))
		if ra == rb:
			return str(a) < str(b)
		return ra > rb
	)
	return _split_six(ids)


func session() -> String:
	return _session


func _reset(kind: String, mode: String, seed: int) -> void:
	_kind = _norm_kind(kind)
	_mode = mode
	_session = "m-%d-%d" % [Time.get_unix_time_from_system(), abs(seed) if seed != 0 else Time.get_ticks_usec()]
	if seed != 0:
		_rng.seed = seed
	else:
		_rng.randomize()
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
	_games = {}
	_parent = {}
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
	var picked: PackedStringArray = _best_pair(ids, community, false)
	if picked.size() < 2:
		return {}
	return _make_pair(picked[0], picked[1], g)


func _next_full_pair() -> Dictionary:
	if _ids.size() < 2:
		return {}
	var picked: PackedStringArray = _best_pair(_ids, _community, true)
	if picked.size() < 2:
		return {}
	return _make_pair(picked[0], picked[1], _group)


func _best_pair(ids: Array, community: Dictionary, bridge_components: bool) -> PackedStringArray:
	var best_a := ""
	var best_b := ""
	var best_score := -1.0e30
	var ncomp: int = 1
	if bridge_components:
		ncomp = _component_count(ids)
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
			## Prefer close ratings when any community signal exists (or mid-run Elo).
			var close: float = -absf(ra - rb)
			var bridge: float = 0.0
			if bridge_components and ncomp > 1 and _uf_find(a) != _uf_find(b):
				bridge = 1000.0 * float(ncomp)
			## Tiny jitter so ties don't always pick alphabetical order.
			var jitter: float = _rng.randf() * 0.01
			var score: float = bridge + under * 50.0 + close * 0.05 + jitter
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


func _apply_result(winner: String, loser: String) -> void:
	var rw: float = float(_ratings.get(winner, ELO_START))
	var rl: float = float(_ratings.get(loser, ELO_START))
	var expected: float = 1.0 / (1.0 + pow(10.0, (rl - rw) / 400.0))
	_ratings[winner] = rw + ELO_K * (1.0 - expected)
	_ratings[loser] = rl + ELO_K * (0.0 - (1.0 - expected))
	_games[winner] = int(_games.get(winner, 0)) + 1
	_games[loser] = int(_games.get(loser, 0)) + 1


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


func _ids_for_rows() -> Array:
	if _mode == "full":
		return _ids.duplicate()
	## Quick: rank every card that appeared in a pick.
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
