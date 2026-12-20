extends SceneTree
## The soup pot's arithmetic: what items pay, that every pip is spent on something
## useful, and that low health really does pull pips toward HP and away from Moves.
## Run: godot --headless --path . --script res://scripts/dev/soup_rules_selftest.gd
## Expect SOUP_RULES_OK. SOUP_TABLE=1 also prints average pots.

const R := preload("res://scripts/soup_rules.gd")
const DEALT := {1: 6, 2: 2, 3: 2} ## Minions are offered here to prove they are never taken

var failed := false


func _init() -> void:
	## --- What items pay. ---
	_check("Common 2, Uncommon 4, Rare 6", R.pays(_it(1)) == 2 and R.pays(_it(2)) == 4 and R.pays(_it(3)) == 6)
	_check("Keep pays 1 at any rank", R.pays(_it(1, true)) == 1 and R.pays(_it(3, true)) == 1)
	_check("tokens and curses pay 0", R.pays({"card_id": "marble", "pack_tier": 1, "junk": true}) == 0)
	_check("Grandpa's Lantern pays 0", R.pays({"card_id": "tithe_lantern", "pack_tier": 3}) == 0)
	_check("a hand adds up", R.total([_it(1), _it(2), _it(3), _it(2, true)]) == 13)

	## --- Every pot is legal. ---
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var bad := ""
	for n in 12000:
		var pips: int = rng.randi_range(0, 40)
		var hp: int = rng.randi_range(1, 6)
		var room: int = rng.randi_range(0, 4)
		var ctx := {"hp": hp, "hp_max": 6, "room": room, "utility": rng.randf() < 0.5, "downgrade": DEALT}
		## Half with no ladle at all, half with one of the four: the same promises either way.
		if n % 2 == 1:
			ctx["ladle"] = ["none", "hearty", "chunky", "thin"][(n / 2) % 4]
		var pot: Dictionary = R.cook(pips, ctx, rng)
		var c := _count(pot)
		if int(c.cost) + int(pot.left) != pips:
			bad = "pips lost"
		if hp + int(c.hp) > 6:
			bad = "healed past full"
		if int(c.move) > R.MAX_MOVES_PER_POT:
			bad = "too many Moves"
		if int(c.item) + int(c.utility) > room:
			bad = "more items than fit"
		if int(c.utility) > 1 or (int(c.utility) > 0 and not bool(ctx.utility)):
			bad = "utility pick with nothing in it"
		if room > 0 and pips >= 2 and int(c.item) < 1:
			bad = "no item pick although it could be paid for"
		if int(c.downgrade) > 2:
			bad = "weakened more than one of a rank"
		if int(pot.left) > 0 and (hp + int(c.hp) < 6 or int(c.move) < R.MAX_MOVES_PER_POT):
			bad = "pips left over while HP or Moves were still for sale"
	for n in 2000:
		var pot2: Dictionary = R.cook(30, {"hp": 4, "hp_max": 6, "room": 4, "utility": true, "downgrade": DEALT}, rng)
		var line: Array = R.serving_order(pot2.orders)
		var last := -1
		for i in line:
			var o: Dictionary = pot2.orders[i]
			if str(o.kind) == "downgrade" and int(o.rank) < 2:
				bad = "a Minion was weakened"
			var place: int = ["hp", "move", "utility", "item", "downgrade"].find(str(o.kind)) * 10 + (int(o.rank) if str(o.kind) == "downgrade" else 0)
			if place < last:
				bad = "served out of order"
			last = place
		if line.size() != (pot2.orders as Array).size():
			bad = "a reward was never served"
	_check("12000 random pots are legal, with and without a ladle%s" % ("" if bad == "" else ": " + bad), bad == "")
	var one: Dictionary = R.cook(9, {"hp": 6, "hp_max": 6, "room": 0, "downgrade": {2: 1, 3: 1}}, rng)
	_check("no pick of two from a single monster", int(_count(one).downgrade) == 0)

	## --- The health curve. ---
	for hp in range(1, 5):
		_check("HP pull grows as health falls (%d)" % hp, R.hp_weight(hp, 6) > R.hp_weight(hp + 1, 6))
		_check("Move pull shrinks as health falls (%d)" % hp, R.move_weight(hp, 6) < R.move_weight(hp + 1, 6))
	_check("one short of full: HP and Moves about even", absf(R.hp_weight(5, 6) - R.move_weight(5, 6)) < 0.2)
	_check("full health never buys HP", R.hp_weight(6, 6) == 0.0)
	_check("at 1 HP a Move is at least 50 times less likely than HP", R.hp_weight(1, 6) > 50.0 * R.move_weight(1, 6))

	## --- The ladles. ---
	var base := {"hp": 3, "hp_max": 6, "room": 4, "utility": true, "downgrade": DEALT}
	var same := true
	for s in range(1, 400):
		var a := RandomNumberGenerator.new()
		a.seed = s
		var b := RandomNumberGenerator.new()
		b.seed = s
		var with_none: Dictionary = base.duplicate()
		with_none["ladle"] = "none"
		if str(R.cook(s % 37, base, a)) != str(R.cook(s % 37, with_none, b)) or a.state != b.state:
			same = false
	_check("no ladle and the 'none' ladle cook the very same pot", same)
	_check("a ladle pulls 3 on its own kinds and a half on the rest", R.ladle_pull("hearty", "hp") == 3.0 and R.ladle_pull("hearty", "item") == 0.5 and R.ladle_pull("thin", "downgrade") == 3.0 and R.ladle_pull("chunky", "utility") == 3.0 and R.ladle_pull("none", "hp") == 1.0 and R.ladle_pull("", "move") == 1.0)
	for pips in [8, 14, 24]:
		var avg := {}
		for ladle in ["none", "hearty", "chunky", "thin"]:
			var t := {"hearty": 0.0, "chunky": 0.0, "thin": 0.0}
			var ctx2: Dictionary = base.duplicate()
			ctx2["ladle"] = ladle
			for s in range(1, 3001):
				var dice := RandomNumberGenerator.new()
				dice.seed = s
				## Pips spent on each ladle's own kinds.
				for o in R.cook(pips, ctx2, dice).orders:
					for l in R.LADLES:
						if (R.LADLE_KINDS[l] as Array).has(str(o.kind)):
							t[l] += float(o.cost) / 3000.0
			avg[ladle] = t
		for l in R.LADLES:
			var others: bool = R.LADLES.all(func(o) -> bool: return o == l or float(avg[l][l]) > float(avg[o][l]))
			_check("%d pips: %s spends more its own way (%.1f) than no ladle (%.1f) or the other two" % [pips, l, avg[l][l], avg["none"][l]], float(avg[l][l]) > float(avg["none"][l]) + 0.5 and others)
	var offer: Dictionary = R.ladle_offer(12, base)
	_check("a full room below: all three ladles do something", bool(offer.hearty) and bool(offer.chunky) and bool(offer.thin))
	_check("nobody to water down: Thin is off", not bool(R.ladle_offer(12, {"hp": 3, "hp_max": 6, "room": 4, "downgrade": {2: 1, 3: 0}}).thin))
	_check("no room in hand: Chunky is off", not bool(R.ladle_offer(12, {"hp": 3, "hp_max": 6, "room": 0, "downgrade": DEALT}).chunky))
	_check("Thin needs 4 pips after the promised pick", not bool(R.ladle_offer(5, base).thin) and bool(R.ladle_offer(6, base).thin))
	_check("under 4 pips nobody is asked", not R.ladles_matter(3, base) and R.ladles_matter(4, base))
	_check("one useful ladle is no choice", not R.ladles_matter(12, {"hp": 3, "hp_max": 6, "room": 0, "downgrade": {}}))
	var bought: Dictionary = R.sums([{"kind": "hp"}, {"kind": "hp"}, {"kind": "move"}, {"kind": "item", "rank": 2}, {"kind": "utility"}, {"kind": "downgrade", "rank": 3}])
	_check("the sums count what was bought", bought == {"hp": 2, "move": 1, "pick": 2, "elite": 0, "boss": 1})

	if OS.get_environment("SOUP_TABLE") != "":
		for pips in [4, 10, 18, 28]:
			for hp in [1, 2, 3, 5, 6]:
				var s := {"hp": 0, "move": 0, "item": 0, "utility": 0, "downgrade": 0}
				var none := 0
				for n in 4000:
					var c2 := _count(R.cook(pips, {"hp": hp, "hp_max": 6, "room": 4, "utility": true, "downgrade": DEALT}, rng))
					for k in s:
						s[k] += int(c2[k])
					if int(c2.hp) == 0:
						none += 1
				print("%2d pips at %d HP: +%.2f HP, +%.2f Moves, %.2f picks, %.2f utility, %.2f weakened; no healing %d%%" % [
					pips, hp, s.hp / 4000.0, s.move / 4000.0, s.item / 4000.0, s.utility / 4000.0, s.downgrade / 4000.0, none / 40])
	print("SOUP_RULES_FAIL" if failed else "SOUP_RULES_OK")
	quit(1 if failed else 0)


func _it(r: int, keeps: bool = false) -> Dictionary:
	return {"card_id": "x", "pack_tier": r, "keeps": keeps}


func _count(pot: Dictionary) -> Dictionary:
	var c := {"hp": 0, "move": 0, "item": 0, "utility": 0, "downgrade": 0, "cost": 0}
	for o in pot.orders:
		c[str(o.kind)] += 1
		c["cost"] += int(o.cost)
	return c


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
	print("%s %s" % ["PASS" if ok else "FAIL", label])
