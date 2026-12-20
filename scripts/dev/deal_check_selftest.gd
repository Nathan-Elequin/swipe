extends SceneTree
## The dealer checks the deal: a trap monster with no answer in the opening hand gets
## one item swapped for an answer of the same rank, and nothing else is touched.
## Run: godot --headless --path . --script res://scripts/dev/deal_check_selftest.gd
## Expect DEAL_CHECK_OK. DEAL_TABLE=1 also prints how often each trap makes a swap.

const D := preload("res://scripts/deal_check.gd")

var failed := false
var items := {}
var monsters := {}
var live_items: Array = []
var table := {}


func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var runtime: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/runtime.json"))
	for row in catalog.get("items", []):
		items[str(row.get("id", ""))] = row
	for row in catalog.get("monsters", []):
		monsters[str(row.get("id", ""))] = row
	for raw in runtime.get("items", []):
		var id := str(raw)
		var r: int = D.rank_of(id, items)
		var st := str((items.get(id, {}) as Dictionary).get("status", "live"))
		if r >= 1 and r <= 3 and st == "live" and id != "smoke_bomb" and id != "tithe_lantern" and id != "bounty":
			live_items.append(id)
	table = D.load_table()

	## --- The table is sound. ---
	var traps: Dictionary = table.get("traps", {})
	_check("the table loads and names traps", not traps.is_empty())
	var bad := ""
	for mid in traps:
		if not monsters.has(mid):
			bad = "%s is not a monster" % mid
	for iid in (table.get("items", {}) as Dictionary):
		if not items.has(iid):
			bad = "%s is not an item" % iid
	_check("every trap is a real monster and every listed item a real item %s" % bad, bad == "")
	bad = ""
	for mid in traps:
		for r in [1, 2]:
			var any := false
			for iid in live_items:
				if D.rank_of(iid, items) == r and D.answered(mid, [iid], table, items):
					any = true
			if not any:
				bad = "%s has no rank %d answer" % [mid, r]
	_check("every trap has a Common and an Uncommon answer in the live items %s" % bad, bad == "")

	## --- Reading tags. ---
	_check("Shield is 4 Block, Arrow Head is 6 Attack",
		D.tags_of("shield", table, items).has("block:4") and D.tags_of("arrow_head", table, items).has("attack:6"))
	_check("attack:6 answers attack:3 and not attack:8",
		D.tags_match(["attack:6"], ["attack:3"]) and not D.tags_match(["attack:6"], ["attack:8"]))
	_check("Block never answers an Attack ask", not D.tags_match(["block:9"], ["attack:3", "away"]))

	## --- A Block-only hand against Dragon gets one Attack answer. ---
	var blocks: Array = ["shield", "abacus", "bracers", "lucky_nickel", "mirror_shard", "stone_wall"]
	var pool := {1: ["lollipop", "crowbar", "throwing_knife"], 2: ["victory_flask", "arrow_head"], 3: ["glass_cannon", "lantern"]}
	_check("a Block-only hand does not answer Dragon", D.unanswered(["golem", "dragon"], blocks, table, items) == ["dragon"])
	var ok := true
	for seed_n in 60:
		var res: Dictionary = D.fix(["golem", "dragon"], blocks, pool, table, items, [], _rng(seed_n))
		var swaps: Array = res.swaps
		if swaps.size() != 1 or not (res.left as Array).is_empty():
			ok = false
			continue
		var s: Dictionary = swaps[0]
		if not D.tags_match(D.tags_of(str(s["in"]), table, items), ["attack:3"]):
			ok = false
		if int(s.rank_in) != int(s.rank_out) or _ranks(res.hand) != _ranks(blocks):
			ok = false
		if not D.unanswered(["golem", "dragon"], res.hand, table, items).is_empty():
			ok = false
		if _differs(res.hand, blocks) != 1:
			ok = false
	_check("Dragon: exactly one item becomes an Attack answer, ranks kept", ok)

	## --- A hand that already answers is untouched. ---
	var fine: Array = ["shield", "abacus", "arrow_head", "lucky_nickel", "mirror_shard", "stone_wall"]
	var same: Dictionary = D.fix(["dragon"], fine, pool, table, items, [], _rng(1))
	_check("a hand with an answer is untouched", same.hand == fine and (same.swaps as Array).is_empty())
	var held: Dictionary = D.fix(["dragon"], blocks, pool, table, items, ["arrow_head"], _rng(1))
	_check("an answer already held counts too", held.hand == blocks and (held.swaps as Array).is_empty())
	var none: Dictionary = D.fix(["golem", "wizard"], blocks, pool, table, items, [], _rng(1))
	_check("no trap in the dungeon, nothing happens", none.hand == blocks and (none.swaps as Array).is_empty())

	## --- The Lantern is never swapped. ---
	var with_lantern: Array = ["crowbar", "sai", "iron_chain", "arrow_head", "cleaver", "tithe_lantern"]
	_check("this hand has no answer to Blood Diamond", D.unanswered(["blood_diamond"], with_lantern, table, items) == ["blood_diamond"])
	ok = true
	for seed_n in 60:
		var res2: Dictionary = D.fix(["blood_diamond"], with_lantern, {3: ["blight_flight"]}, table, items, [], _rng(seed_n))
		if not (res2.hand as Array).has("tithe_lantern") or (res2.swaps as Array).size() != 1:
			ok = false
		elif int(res2.swaps[0].rank_out) != 2:
			ok = false
	_check("the Lantern stays; with no same-rank answer the rank next door is used", ok)

	## --- An item that answers another trap is never given away. ---
	var two: Array = ["da_boot", "shield", "abacus", "lucky_nickel", "mirror_shard", "stone_wall"]
	ok = D.unanswered(["lich", "dragon"], two, table, items) == ["dragon"]
	for seed_n in 60:
		var res3: Dictionary = D.fix(["lich", "dragon"], two, pool, table, items, [], _rng(seed_n))
		if not (res3.hand as Array).has("da_boot") or not (res3.hand as Array).has("stone_wall"):
			ok = false
		if not D.unanswered(["lich", "dragon"], res3.hand, table, items).is_empty():
			ok = false
	_check("Lich's answers stay in hand while Dragon gets his", ok)

	## --- Nothing to swap in: left alone and reported. ---
	var stuck: Dictionary = D.fix(["dragon"], blocks, {1: ["lollipop"], 2: ["victory_flask"]}, table, items, [], _rng(1))
	_check("no answer in the bag: hand untouched, Dragon reported", stuck.hand == blocks and stuck.left == ["dragon"])

	## --- The bag stays honest. ---
	var bag: Array = ["throwing_knife", "lollipop"]
	var seen := {"1": ["shield", "abacus"], "2": [], "3": []}
	D.settle_bag([{"in": "throwing_knife", "out": "shield", "rank_in": 1, "rank_out": 1}], bag, seen)
	_check("the new item leaves the bag and the old one goes back",
		not bag.has("throwing_knife") and bag.has("shield") and seen["1"] == ["abacus", "throwing_knife"])

	## --- Any deal, any trap: fixed with one swap, ranks kept. ---
	var rng := _rng(2026)
	var acted := {}
	var rounds := 400
	bad = ""
	for mid in traps:
		acted[mid] = 0
		for n in rounds:
			var deal: Dictionary = _deal(rng)
			var res4: Dictionary = D.fix([mid], deal.hand, deal.pool, table, items, [], rng)
			var n_swaps: int = (res4.swaps as Array).size()
			if n_swaps > 0:
				acted[mid] += 1
			if n_swaps > 1:
				bad = "%s took two swaps" % mid
			if not (res4.left as Array).is_empty() or not D.unanswered([mid], res4.hand, table, items).is_empty():
				bad = "%s was left unanswered with a full bag" % mid
			if _ranks(res4.hand) != _ranks(deal.hand):
				bad = "%s changed the ranks of the hand" % mid
			if _differs(res4.hand, deal.hand) != n_swaps:
				bad = "%s changed more than it said" % mid
	_check("400 random deals per trap: one swap at most, ranks kept, always answered %s" % bad, bad == "")
	if OS.get_environment("DEAL_TABLE") != "":
		for mid in traps:
			print("%-14s swaps in %2d%% of deals that hold it" % [mid, int(round(100.0 * acted[mid] / rounds))])
	print("DEAL_CHECK_FAIL" if failed else "DEAL_CHECK_OK")
	quit(1 if failed else 0)


## A plain opening hand (3 Common, 2 Uncommon, 1 Rare) and the rest as the bag.
func _deal(rng: RandomNumberGenerator) -> Dictionary:
	var by_rank := {1: [], 2: [], 3: []}
	for iid in live_items:
		(by_rank[D.rank_of(iid, items)] as Array).append(iid)
	var hand: Array = []
	for r in [1, 1, 1, 2, 2, 3]:
		var bucket: Array = by_rank[r]
		var at: int = rng.randi_range(0, bucket.size() - 1)
		hand.append(bucket[at])
		bucket.remove_at(at)
	return {"hand": hand, "pool": by_rank}


func _ranks(hand: Array) -> Array:
	var out: Array = []
	for iid in hand:
		out.append(D.rank_of(str(iid), items))
	out.sort()
	return out


func _differs(a: Array, b: Array) -> int:
	var n := 0
	for i in a.size():
		if str(a[i]) != str(b[i]):
			n += 1
	return n


func _rng(seed_n: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_n
	return rng


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
