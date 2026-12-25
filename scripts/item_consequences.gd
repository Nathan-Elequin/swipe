extends RefCounted
## Everything one item use sets off, in the order the game does it.
##
## The item hover already shows the item's own result on the wheel. This lists the rest:
## what the item costs you, and what the monsters do in answer (Goblin Queen's Riot,
## Harpy, Amalgam, Scaredcrow, Lifelink). The last fact is marked lethal when the list
## ends with you at 0 HP.
##
## Pure rules: no nodes. `main.gd` fills the snapshot (`_item_consequence_snap`):
##   hp, hp_max, blk, facing
##   wheel   rows of {id, name, hp, atk, quiet, immune, pierce, hits, take, lifelink}
##           quiet = ability switched off; take = what the game says it would deal you
##           right now (-1 when not asked); lifelink = Lifelink is live on this seat
##   item    {id, kind, used, loud}  used = counts as an item use; loud = a click that
##           Goblin Queen and Harpy answer
##   blk_gain   Block the item gives, already doubled where the game doubles it
##   heal_to    HP the item itself sets you to (heals, Lollipop), -1 for none
##   hits       {seat: HP change} the item deals to monsters (negative numbers)
##   kills      seats the item defeats outright
##   kill_hp    {seat: HP just before the last blow}, only where that is not its HP now
##   overkill   Wrecking Ball's leftover damage
##   picks      seats Signpost may send at you
##   coin       {lo, hi, hp} for Lucky Nickel
##   bribe      Hired Hand is asking for an item right now
##   potion     a Healing Potion is in hand
##   glass      Glass Cannons in hand
##
## A fact is {cause, name, target, kind, amount, attack, maybe, lethal}.
##   kind: cost, set_hp, lifelink, overkill, pick, coin, double, riot, riot_self, hit,
##         flee, bribe, potion, glass
##   amount: HP you lose (or the HP you are set to, for set_hp and lifelink)
##   attack: the raw Attack number behind a hit
##   maybe: depends on a coin flip or on which monster you pick

const COPY := preload("res://scripts/player_copy.gd")

## Cards that fire by themselves. Goblin Queen and Harpy do not answer them.
const QUIET_IDS := ["big_boulder", "recycler", "cursed_scroll", "pacemaker", "hex", "toll", "venom_veins", "croc_duster"]
## What the item itself takes from you, after its own effect.
const COST_AFTER := {"arrow_head": 2, "rust": 1, "exhaustion": 2}
const POTION_HP := 4
const SCAREDCROW_GAIN := 2

const VERDICT_KILLS := "kills"
const VERDICT_MAY_KILL := "may_kill"


## The whole answer: {facts, hp, blk, verdict}. hp and blk are where you end up (the
## worst case when a coin or a pick decides). verdict is "", "kills" or "may_kill".
static func list(snap: Dictionary) -> Dictionary:
	var branches: Array = _branches(snap)
	var runs: Array = []
	for b in branches:
		runs.append(_run(snap, b))
	var worst: Dictionary = runs[0]
	var dead: int = 0
	for r in runs:
		if bool(r.dead):
			dead += 1
		if int(r.hp) < int(worst.hp) or (int(r.hp) == int(worst.hp) and int(r.blk) < int(worst.blk)):
			worst = r
	var facts: Array = []
	if runs.size() == 1:
		facts = worst.facts
	else:
		var coin: Dictionary = snap.get("coin", {})
		if not coin.is_empty():
			facts.append(_fact("item", "", "coin", int(coin.get("hp", 0)), 0, {"maybe": true, "lo": int(coin.get("lo", 0)), "hi": int(coin.get("hi", 0))}))
		else:
			for r2 in runs:
				for f in r2.facts:
					if str(f.stage) == "body":
						f["maybe"] = true
						f["lethal"] = false
						facts.append(f)
		for f2 in worst.facts:
			if str(f2.stage) != "after" or str(f2.kind) == "glass":
				continue
			if str(f2.target) == "you":
				f2["maybe"] = true
				f2["lethal"] = false
			facts.append(f2)
	var verdict := ""
	if dead == runs.size():
		verdict = VERDICT_KILLS
	elif dead > 0:
		verdict = VERDICT_MAY_KILL
	return {"facts": facts, "hp": int(worst.hp), "blk": int(worst.blk), "verdict": verdict}


## The lines under the item pop-up: rows of {text, red}. Empty when nothing happens.
static func lines(result: Dictionary) -> Array:
	var out: Array = []
	for f in result.get("facts", []):
		var t: String = _line(f)
		if t != "":
			out.append({"text": t, "red": false})
	var verdict: String = str(result.get("verdict", ""))
	if verdict != "":
		out.append({"text": COPY.text("consequence." + verdict), "red": true})
	return out


static func _line(f: Dictionary) -> String:
	var kind: String = str(f.kind)
	var n: int = int(f.amount)
	var atk: int = int(f.attack)
	var vars := {"name": str(f.name), "n": n, "hit": atk, "hp": int(f.get("hp", 0)), "lo": int(f.get("lo", 0)), "hi": int(f.get("hi", 0))}
	var key: String = kind
	match kind:
		"hit", "riot", "overkill", "pick":
			if bool(f.get("unsure", false)) or (bool(f.maybe) and kind != "pick"):
				key = kind + "_raw"
			elif n <= 0:
				key = kind + "_blocked"
			elif n < atk and kind != "pick":
				key = kind + "_part"
	return COPY.fill("consequence." + key, vars)


static func _branches(snap: Dictionary) -> Array:
	if bool(snap.get("bribe", false)):
		return [{}]
	if not (snap.get("coin", {}) as Dictionary).is_empty():
		return [{"coin": "lo"}, {"coin": "hi"}]
	var picks: Array = snap.get("picks", [])
	if picks.is_empty():
		return [{}]
	var out: Array = []
	for seat in picks:
		out.append({"pick": int(seat)})
	return out


static func _fact(cause: String, name: String, kind: String, amount: int, attack: int = 0, more: Dictionary = {}) -> Dictionary:
	var f := {
		"cause": cause,
		"name": name,
		"target": "you",
		"kind": kind,
		"amount": amount,
		"attack": attack,
		"maybe": false,
		"lethal": false,
		"stage": "body",
	}
	for k in more.keys():
		f[k] = more[k]
	return f


## One way the use can go. Returns {facts, hp, blk, dead}.
static func _run(snap: Dictionary, branch: Dictionary) -> Dictionary:
	var s := {
		"hp": int(snap.get("hp", 0)),
		"hp_max": int(snap.get("hp_max", 6)),
		"blk": int(snap.get("blk", 0)),
		"potion": bool(snap.get("potion", false)),
		"dead": false,
		"bled": false,
		"facts": [],
		"stage": "body",
	}
	var item: Dictionary = snap.get("item", {})
	var id: String = str(item.get("id", ""))
	var kind: String = str(item.get("kind", ""))
	var facing: int = int(snap.get("facing", -1))
	var wheel: Array = []
	for row in snap.get("wheel", []):
		wheel.append((row as Dictionary).duplicate(true))
	if bool(snap.get("bribe", false)):
		if facing >= 0 and facing < wheel.size():
			_add(s, _fact(str(wheel[facing].get("id", "")), str(wheel[facing].get("name", "")), "bribe", 0, 0, {"target": "monster"}))
		return _done(s, snap)

	## --- The item itself. ---
	## Ofuda bleeds first; a lethal bleed ends the use before its Attack.
	if kind == "atk_both_neighbors":
		_lose(s, _fact("item", "", "cost", 1), 1)
	if not s.dead and kind == "napalm" and int(s.hp) > 1:
		s.bled = true
		s.hp = 1
		_add(s, _fact("item", "", "set_hp", 1))
	if not s.dead and int(snap.get("heal_to", -1)) >= 0:
		if int(snap.get("heal_to", -1)) < int(s.hp):
			s.bled = true
		s.hp = mini(int(s.hp_max), int(snap.get("heal_to", -1)))
		_check_dead(s)
	if not s.dead:
		var gain: int = int(snap.get("blk_gain", 0))
		var coin: Dictionary = snap.get("coin", {})
		if branch.has("coin"):
			gain = int(coin.get(str(branch.coin), 0))
		s.blk = int(s.blk) + maxi(0, gain)
	## Monsters the item hits or defeats. Lifelink answers a defeat on the spot.
	var hits: Dictionary = snap.get("hits", {})
	var kills: Array = snap.get("kills", [])
	for seat_v in hits.keys():
		var hs: int = int(seat_v)
		if hs >= 0 and hs < wheel.size() and not kills.has(hs):
			wheel[hs]["hp"] = maxi(1, int(wheel[hs].get("hp", 0)) + int(hits[seat_v]))
	for k_v in kills:
		var ks: int = int(k_v)
		if ks < 0 or ks >= wheel.size() or s.dead:
			continue
		var km: Dictionary = wheel[ks]
		var before: int = int((snap.get("kill_hp", {}) as Dictionary).get(ks, int(km.get("hp", 0))))
		km["hp"] = 0
		if not bool(km.get("lifelink", false)):
			continue
		var to: int = clampi(before, 0, int(s.hp_max))
		if to == int(s.hp):
			continue
		if to < int(s.hp):
			s.bled = true
		s.hp = to
		_add(s, _fact(str(km.get("id", "")), str(km.get("name", "")), "lifelink", to))
		_check_dead(s)
	if not s.dead and int(snap.get("overkill", 0)) > 0:
		_swing(s, _fact("item", "", "overkill", 0), int(snap.get("overkill", 0)), 1, false)
	if not s.dead and branch.has("pick"):
		var pi: int = int(branch.pick)
		if pi >= 0 and pi < wheel.size():
			var pm: Dictionary = wheel[pi]
			## Only trust the simple sum when it matches what the game itself previews.
			var sure: bool = int(pm.get("take", -1)) == _plain_total(pm, int(snap.get("blk", 0)))
			_swing(s, _fact(str(pm.get("id", "")), str(pm.get("name", "")), "pick", 0, 0, {"unsure": not sure}), int(pm.get("atk", 0)), maxi(1, int(pm.get("hits", 1))), bool(pm.get("pierce", false)))
	if not s.dead:
		var cost: int = int(COST_AFTER.get(id, 0))
		if branch.has("coin") and str(branch.coin) == "hi":
			cost = int((snap.get("coin", {}) as Dictionary).get("hp", 0))
		if cost > 0:
			_lose(s, _fact("item", "", "cost", cost), cost)
	if s.dead or not bool(item.get("used", true)):
		return _done(s, snap)

	## --- What the monsters do in answer. ---
	s.stage = "after"
	var loud: bool = bool(item.get("loud", true)) and not QUIET_IDS.has(id)
	var runs_off := false
	if _awake(wheel, facing):
		var fm: Dictionary = wheel[facing]
		if str(fm.get("id", "")) == "amalgam":
			fm["hp"] = int(fm.get("hp", 0)) * 2
			fm["atk"] = int(fm.get("atk", 0)) * 2
			_add(s, _fact("amalgam", str(fm.get("name", "")), "double", 0, int(fm.atk), {"target": "monster", "hp": int(fm.hp)}))
		elif str(fm.get("id", "")) == "scaredcrow":
			fm["atk"] = int(fm.get("atk", 0)) + SCAREDCROW_GAIN
			runs_off = true
	if loud:
		for qi in range(wheel.size()):
			if s.dead:
				break
			if str(wheel[qi].get("id", "")) != "goblin_queen" or not _awake(wheel, qi):
				continue
			_riot(s, wheel, qi)
	if s.dead:
		return _done(s, snap)
	if loud and _awake(wheel, facing) and str(wheel[facing].get("id", "")) == "harpy":
		var harpy: Dictionary = wheel[facing]
		_swing(s, _fact("harpy", str(harpy.get("name", "")), "hit", 0), int(harpy.get("atk", 0)), 1, bool(harpy.get("pierce", false)))
	if not s.dead and runs_off and facing < wheel.size() and int(wheel[facing].get("hp", 0)) > 0:
		_add(s, _fact("scaredcrow", str(wheel[facing].get("name", "")), "flee", SCAREDCROW_GAIN, int(wheel[facing].get("atk", 0)), {"target": "monster"}))
	return _done(s, snap)


## Goblin Queen: every other monster, then herself, then you. A monster she would
## defeat becomes a Goblin, and that includes her, in which case you are skipped.
static func _riot(s: Dictionary, wheel: Array, qi: int) -> void:
	var q: Dictionary = wheel[qi]
	var atk: int = int(q.get("atk", 0))
	var q_name: String = str(q.get("name", ""))
	for i in range(wheel.size()):
		if i != qi:
			_riot_hit(wheel, i, atk)
	_riot_hit(wheel, qi, atk)
	if str(wheel[qi].get("id", "")) != "goblin_queen":
		_add(s, _fact("goblin_queen", q_name, "riot_self", 0, atk, {"target": "monster"}))
		return
	_swing(s, _fact("goblin_queen", q_name, "riot", 0), atk, 1, bool(q.get("pierce", false)))


static func _riot_hit(wheel: Array, i: int, atk: int) -> void:
	var m: Dictionary = wheel[i]
	if int(m.get("hp", 0)) <= 0 or bool(m.get("immune", false)) or atk <= 0:
		return
	m["hp"] = int(m.get("hp", 0)) - atk
	if int(m.hp) <= 0:
		m["id"] = "goblin"
		m["hp"] = 1
		m["quiet"] = false
		m["immune"] = true
		m["lifelink"] = false


static func _awake(wheel: Array, i: int) -> bool:
	if i < 0 or i >= wheel.size():
		return false
	return int(wheel[i].get("hp", 0)) > 0 and not bool(wheel[i].get("quiet", false))


## Monster Attack against you: Block soaks it, hit by hit.
static func _swing(s: Dictionary, f: Dictionary, atk: int, hits: int, pierce: bool) -> void:
	var lost: int = 0
	var raw: int = 0
	for _h in range(hits):
		raw += maxi(0, atk)
		if pierce:
			lost += maxi(0, atk)
		else:
			lost += maxi(0, atk - int(s.blk))
			s.blk = maxi(0, int(s.blk) - atk)
	f["attack"] = raw
	_lose(s, f, lost)


static func _plain_total(m: Dictionary, blk: int) -> int:
	var total: int = 0
	var atk: int = int(m.get("atk", 0))
	for _h in range(maxi(1, int(m.get("hits", 1)))):
		if bool(m.get("pierce", false)):
			total += maxi(0, atk)
		else:
			total += maxi(0, atk - blk)
			blk = maxi(0, blk - atk)
	return total


static func _lose(s: Dictionary, f: Dictionary, n: int) -> void:
	f["amount"] = maxi(0, n)
	if n > 0:
		s.bled = true
		s.hp = maxi(0, int(s.hp) - n)
	_add(s, f)
	_check_dead(s)


## A Healing Potion in hand catches the first killing blow, once.
static func _check_dead(s: Dictionary) -> void:
	if int(s.hp) > 0:
		return
	if bool(s.potion):
		s.potion = false
		s.hp = POTION_HP
		_add(s, _fact("healing_potion", "", "potion", POTION_HP))
		return
	s.dead = true
	var facts: Array = s.facts
	if not facts.is_empty():
		facts[facts.size() - 1]["lethal"] = true


static func _add(s: Dictionary, f: Dictionary) -> void:
	f["stage"] = str(s.stage)
	(s.facts as Array).append(f)


static func _done(s: Dictionary, snap: Dictionary) -> Dictionary:
	if not s.dead and bool(s.bled) and int(snap.get("glass", 0)) > 0:
		_add(s, _fact("glass_cannon", "", "glass", 0, 0, {"target": "item"}))
	return {"facts": s.facts, "hp": int(s.hp), "blk": int(s.blk), "dead": bool(s.dead)}
