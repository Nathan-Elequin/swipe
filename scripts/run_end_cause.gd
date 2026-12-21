extends RefCounted
## What ended a run, in the words the playtest board reads. Pure: no scene needed.
##
## main.gd passes `_player_down` a short cause when something other than the monster in
## front of the player did it:
##   ""                the monster being fought (the usual case)
##   "poison"          Poison ticked the last HP away
##   "item:<id>"       an item's own cost (Bleed from using it, Toll hitting 0)
##   "monster:<id>"    a named monster that was not the one faced (Lifelink and the like)
##   "bleed"           lost HP with no item or monster to name
## describe() turns that into what run_end sends: cause, killer, and the fight it happened in.

const CAUSES := ["monster", "poison", "item_cost", "curse", "bleed", "unknown"]


## `facing_id`: the monster the player faced when they went down ("" if none).
## `item_is_curse`: whether the named item is a Curse (only read for "item:<id>").
static func describe(cause: String, facing_id: String, item_is_curse: bool = false) -> Dictionary:
	var c: String = cause.strip_edges()
	var fight: String = facing_id.strip_edges()
	if c == "":
		if fight == "":
			return {"cause": "unknown", "killer": "", "fight": ""}
		return {"cause": "monster", "killer": fight, "fight": fight}
	if c == "poison":
		return {"cause": "poison", "killer": "", "fight": fight}
	if c.begins_with("item:"):
		var id: String = c.substr(5).strip_edges()
		if id == "":
			return {"cause": "bleed", "killer": "", "fight": fight}
		return {"cause": "curse" if item_is_curse else "item_cost", "killer": id, "fight": fight}
	if c.begins_with("monster:"):
		var mid: String = c.substr(8).strip_edges()
		if mid == "":
			mid = fight
		return {"cause": "monster" if mid != "" else "unknown", "killer": mid, "fight": fight}
	if c == "bleed":
		return {"cause": "bleed", "killer": "", "fight": fight}
	return {"cause": "unknown", "killer": "", "fight": fight}


## The item named in a cause ("item:<id>"), or "".
static func item_of(cause: String) -> String:
	var c: String = cause.strip_edges()
	return c.substr(5).strip_edges() if c.begins_with("item:") else ""


## The cut-short run ended at boot, as run_end sends it. `run` is the save's run entry
## from before it was thrown away.
static func closed_props(run: Dictionary) -> Dictionary:
	return {
		"outcome": "closed",
		"at_boot": true,
		"area": int(run.get("biome_index", 0)),
		"endless": bool(run.get("endless", false)),
	}
