extends RefCounted
class_name CarryPurse
## Pip purse: point-buy carrying between dungeons (replaces Carry-3).
##
## Each transition room adds ALLOWANCE pips to what was saved. Packing an item
## costs 2 / 4 / 6 by rank. Items left behind pay half (1 / 2 / 3). An item that
## was carried through one portal is on its last trip: at the next room it pays
## its full cost and cannot be packed again. Grandpa's Lantern costs 0, pays 0
## and never expires. Curses cost 0 and pay 0. Leftover pips are saved for the
## next room, capped at SAVE_CAP (the extra fizzles).
##
## Pure rules: no nodes. Items are hand dictionaries with uid, card_id,
## pack_tier, optional carry_trips and optional curse (bool). Main stamps the
## curse flag before calling, because curse lookup needs the item catalog.

const ALLOWANCE := 8
const SAVE_CAP := 24
const COST_BY_RANK := {1: 2, 2: 4, 3: 6}
const LANTERN_ID := "tithe_lantern"


static func is_lantern(it: Dictionary) -> bool:
	return str(it.get("card_id", "")) == LANTERN_ID


static func is_curse(it: Dictionary) -> bool:
	return bool(it.get("curse", false))


static func rank(it: Dictionary) -> int:
	return clampi(int(it.get("pack_tier", 1)), 1, 3)


## Pips to pack this item.
static func cost(it: Dictionary) -> int:
	if is_lantern(it) or is_curse(it):
		return 0
	return int(COST_BY_RANK.get(rank(it), 2))


## Pips for leaving this item behind (half its cost).
static func leave_value(it: Dictionary) -> int:
	return int(cost(it) / 2)


## Pips when a last-trip item expires at a room (its full cost).
static func expire_value(it: Dictionary) -> int:
	return cost(it)


static func trips(it: Dictionary) -> int:
	return maxi(0, int(it.get("carry_trips", 0)))


## Carried once already: expires at the next transition room.
static func is_last_trip(it: Dictionary) -> bool:
	if is_lantern(it) or is_curse(it):
		return false
	return trips(it) >= 1


## Entering a transition room. saved = pips saved from earlier rooms.
## Returns {purse, expiring_uids, expire_pips, allowance}.
static func enter_room(saved: int, hand: Array) -> Dictionary:
	var expiring: Array = []
	var pips := 0
	for it in _items(hand):
		if is_last_trip(it):
			expiring.append(int(it.get("uid", -1)))
			pips += expire_value(it)
	return {
		"purse": maxi(0, saved) + ALLOWANCE + pips,
		"expiring_uids": expiring,
		"expire_pips": pips,
		"allowance": ALLOWANCE,
	}


## Items that can be packed this room (not expiring).
static func packable(hand: Array, expiring_uids: Array) -> Array:
	var gone := _uid_set(expiring_uids)
	var out: Array = []
	for it in _items(hand):
		if not gone.has(int(it.get("uid", -1))):
			out.append(it)
	return out


static func spent(hand: Array, packed_uids: Array) -> int:
	var want := _uid_set(packed_uids)
	var n := 0
	for it in _items(hand):
		if want.has(int(it.get("uid", -1))):
			n += cost(it)
	return n


static func can_afford(purse: int, hand: Array, packed_uids: Array) -> bool:
	return spent(hand, packed_uids) <= purse


## Pips left in the purse plus pips from leaving the unpacked, packable items.
## Expiring items already paid on entry. Not capped: see saved_after.
static func leftover(purse: int, hand: Array, packed_uids: Array, expiring_uids: Array = []) -> int:
	var want := _uid_set(packed_uids)
	var n := purse - spent(hand, packed_uids)
	for it in packable(hand, expiring_uids):
		if not want.has(int(it.get("uid", -1))):
			n += leave_value(it)
	return n


static func saved_after(purse: int, hand: Array, packed_uids: Array, expiring_uids: Array = []) -> int:
	return clampi(leftover(purse, hand, packed_uids, expiring_uids), 0, SAVE_CAP)


## Default load when the player walks through without packing: Lantern first,
## then highest rank first (hand order breaks ties) while it fits.
static func default_pack(purse: int, hand: Array, expiring_uids: Array = []) -> Array:
	var rows: Array = []
	var i := 0
	for it in packable(hand, expiring_uids):
		rows.append({"it": it, "i": i})
		i += 1
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var la: bool = is_lantern(a.it)
		var lb: bool = is_lantern(b.it)
		if la != lb:
			return la
		var ca: bool = is_curse(a.it)
		var cb: bool = is_curse(b.it)
		if ca != cb:
			return cb
		var ra: int = rank(a.it)
		var rb: int = rank(b.it)
		if ra != rb:
			return ra > rb
		return int(a.i) < int(b.i)
	)
	var out: Array = []
	var left := purse
	for row in rows:
		var it: Dictionary = row.it
		if is_curse(it):
			continue
		var c := cost(it)
		if c <= left:
			out.append(int(it.get("uid", -1)))
			left -= c
	return out


## Going through the portal. Returns {ok, kept, removed, expired, saved, fizzled}.
## kept items are copies with carry_trips + 1. ok is false when packed_uids is
## not a legal pick (unknown / expiring / duplicate uid, or costs too much);
## then the caller must not touch the hand.
static func resolve_portal(purse: int, hand: Array, packed_uids: Array, expiring_uids: Array = []) -> Dictionary:
	var fail := {"ok": false, "kept": [], "removed": [], "expired": [], "saved": 0, "fizzled": 0}
	var gone := _uid_set(expiring_uids)
	var avail := {}
	for it in _items(hand):
		avail[int(it.get("uid", -1))] = true
	var want := {}
	for raw in packed_uids:
		var u := int(raw)
		if want.has(u) or not avail.has(u) or gone.has(u):
			return fail
		want[u] = true
	if not can_afford(purse, hand, packed_uids):
		return fail
	var kept: Array = []
	var removed: Array = []
	var expired: Array = []
	for it in _items(hand):
		var u := int(it.get("uid", -1))
		if gone.has(u):
			expired.append(it)
		elif want.has(u):
			var copy: Dictionary = it.duplicate(true)
			if not is_lantern(copy):
				copy["carry_trips"] = trips(copy) + 1
			kept.append(copy)
		else:
			removed.append(it)
	var left := leftover(purse, hand, packed_uids, expiring_uids)
	var saved := clampi(left, 0, SAVE_CAP)
	return {
		"ok": true,
		"kept": kept,
		"removed": removed,
		"expired": expired,
		"saved": saved,
		"fizzled": maxi(0, left - SAVE_CAP),
	}


static func _items(hand: Array) -> Array:
	var out: Array = []
	for it in hand:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if int(it.get("uid", -1)) < 0:
			continue
		out.append(it)
	return out


static func _uid_set(uids: Array) -> Dictionary:
	var out := {}
	for raw in uids:
		out[int(raw)] = true
	return out
