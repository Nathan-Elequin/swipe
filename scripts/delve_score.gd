extends RefCounted
## Dungeon Delve Score: soup pips banked across one outing.
## Pure rules — no nodes. Rest Area pylon and death/postcard read this via the outing.

const KEY := "delve_score"
const KEY_LAST_COOK := "delve_score_last_cook"


## Running total on an outing dict (or any bag that holds the score).
static func of(bag: Dictionary) -> int:
	return maxi(0, int(bag.get(KEY, 0)))


## Add this cook's soup pips to the outing total. Returns the new total.
static func add_cook(bag: Dictionary, pips: int) -> int:
	var n: int = maxi(0, pips)
	bag[KEY_LAST_COOK] = n
	bag[KEY] = of(bag) + n
	return of(bag)


## Final pour after Shadow Abyss: leftover hand pips + leftover HP/moves pip values.
## hp_pips / move_pips are already converted to soup-pip units by the caller.
static func add_final_pour(bag: Dictionary, leftover_item_pips: int, hp_pips: int, move_pips: int) -> int:
	var n: int = maxi(0, leftover_item_pips) + maxi(0, hp_pips) + maxi(0, move_pips)
	bag["delve_score_final_pour"] = n
	bag[KEY] = of(bag) + n
	return of(bag)


## Clean exposure for Postcard / Death flow (read-only). Never invent copy here.
static func line_vars(bag: Dictionary) -> Dictionary:
	return {
		"score": of(bag),
		"last_cook": maxi(0, int(bag.get(KEY_LAST_COOK, 0))),
		"final_pour": maxi(0, int(bag.get("delve_score_final_pour", 0))),
	}
