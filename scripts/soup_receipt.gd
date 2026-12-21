extends RefCounted
## The soup's sums: one line when the pot is done, what went in and what it bought.
##
## Pure: no nodes. Orders are SoupRules.cook()'s rows ({kind, rank}). Words come from
## a `word(key, vars) -> String` callable so the text stays in data/player-copy.json.

const SOUP_RULES := preload("res://scripts/soup_rules.gd")
## Item rank words live under the old internal keys (their text is Common / Uncommon / Rare).
const RANK_ITEM := {1: "rank.weak", 2: "rank.tough", 3: "rank.deadly"}
const RANK_MONSTER := {2: "elite", 3: "boss"}


## How many of each reward the pot bought.
static func tally(orders: Array) -> Dictionary:
	var t := {"hp": 0, "move": 0, "utility": 0, "item": {}, "downgrade": {}}
	for raw in orders:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var o: Dictionary = raw
		var kind := str(o.get("kind", ""))
		var rank := int(o.get("rank", 0))
		match kind:
			SOUP_RULES.KIND_HP:
				t.hp = int(t.hp) + 1
			SOUP_RULES.KIND_MOVE:
				t.move = int(t.move) + 1
			SOUP_RULES.KIND_UTILITY:
				t.utility = int(t.utility) + 1
			SOUP_RULES.KIND_ITEM:
				(t.item as Dictionary)[rank] = int((t.item as Dictionary).get(rank, 0)) + 1
			SOUP_RULES.KIND_DOWNGRADE:
				(t.downgrade as Dictionary)[rank] = int((t.downgrade as Dictionary).get(rank, 0)) + 1
	return t


## The bought rewards as short phrases, in serving order: HP, Moves, items, monsters.
static func parts(t: Dictionary, word: Callable) -> Array[String]:
	var out: Array[String] = []
	if int(t.get("hp", 0)) > 0:
		out.append(word.call("soup.sums.hp", {"n": int(t.hp)}))
	if int(t.get("move", 0)) > 0:
		out.append(word.call("soup.sums.move" if int(t.move) == 1 else "soup.sums.moves", {"n": int(t.move)}))
	for r in [3, 2, 1]:
		var n := int((t.get("item", {}) as Dictionary).get(r, 0))
		if n > 0:
			var rank: String = word.call(str(RANK_ITEM[r]), {})
			out.append(word.call("soup.sums.pick" if n == 1 else "soup.sums.picks", {"n": n, "rank": rank}))
	if int(t.get("utility", 0)) > 0:
		out.append(word.call("soup.sums.utility", {"n": int(t.utility)}))
	for r in [3, 2]:
		var n := int((t.get("downgrade", {}) as Dictionary).get(r, 0))
		if n > 0:
			var rank: String = word.call("soup.rank." + str(RANK_MONSTER[r]), {})
			out.append(word.call("soup.sums.weaker" if n == 1 else "soup.sums.weakers", {"n": n, "rank": rank}))
	return out


## "a, b and c". `and_word` is the bare joining word ("and").
static func join(bits: Array[String], and_word: String) -> String:
	if bits.is_empty():
		return ""
	if bits.size() == 1:
		return bits[0]
	return ", ".join(bits.slice(0, bits.size() - 1)) + " " + and_word + " " + bits[bits.size() - 1]


## The whole line. Items counts what was thrown in (not Grandpa's Lantern).
static func line(items: int, pips: int, orders: Array, word: Callable) -> String:
	var items_w: String = word.call("soup.sums.item" if items == 1 else "soup.sums.items", {"n": items})
	var pips_w: String = word.call("soup.sums.pip" if pips == 1 else "soup.sums.pips", {"n": pips})
	var went_in: String = word.call("soup.sums.in", {"items": items_w, "pips": pips_w})
	var bits := parts(tally(orders), word)
	if bits.is_empty():
		return word.call("soup.sums.nothing", {"in": went_in})
	return word.call("soup.sums", {"in": went_in, "bought": join(bits, word.call("soup.sums.and", {}))})
