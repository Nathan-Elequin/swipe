extends RefCounted
## First-time Grandpa's Will value for an item in hand or on the Rest floor.
## Pure read helpers — does not change will_rules point math or mutate the save.
## Used by Rest Area tags, homecoming haul lines, and review staging.

const WILL := preload("res://scripts/will_rules.gd")


## Rank points for bringing a new item home (full). 0 if rank is out of range.
static func home_full(rules: Dictionary, rank: int) -> int:
	var row: Variant = WILL.settings(rules).get("home", [])
	if typeof(row) != TYPE_ARRAY or rank < 1 or rank > (row as Array).size():
		return 0
	return int(row[rank - 1])


## Legacy helper. Used items no longer pay half — always 0 under current Will rules.
static func home_half(_rules: Dictionary, _rank: int) -> int:
	return 0


## What this item would still pay toward Grandpa's Will.
## Returns {"pts": int, "mode": "full"|"already"|"none"|"used", "how": "full"|""}.
## - unused + never homed → full (first shelf home)
## - already in will.homed → already (pts = 0)
## - used this outing → used (pts = 0; did not come home)
## - lantern / empty id / Will off path callers pass rank 0 → none
static func preview(rules: Dictionary, will: Dictionary, id: String, rank: int, used: bool = false) -> Dictionary:
	if id == "" or id == "tithe_lantern" or id == "grandpas_lantern" or rank <= 0:
		return {"pts": 0, "mode": "none", "how": ""}
	var homed: Dictionary = will.get("homed", {}) if typeof(will.get("homed", null)) == TYPE_DICTIONARY else {}
	if homed.has(id):
		return {"pts": 0, "mode": "already", "how": str(homed[id])}
	if used:
		## Used finds earn nothing — they did not climb home unused.
		return {"pts": 0, "mode": "used", "how": ""}
	var full: int = home_full(rules, rank)
	return {"pts": full, "mode": "full" if full > 0 else "none", "how": "full"}


## True when rope-home would still pay first-time Will points for this item.
static func pays_if_home(rules: Dictionary, will: Dictionary, id: String, rank: int, used: bool = false) -> bool:
	var row: Dictionary = preview(rules, will, id, rank, used)
	return int(row.get("pts", 0)) > 0


## Sum of first-time Will points still available if every unpaid item is brought home unused.
static func haul_home_total(rules: Dictionary, will: Dictionary, rows: Array) -> int:
	var n := 0
	for raw in rows:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw
		var id: String = str(row.get("id", row.get("card_id", "")))
		var rank: int = int(row.get("rank", row.get("tier", 0)))
		var used: bool = bool(row.get("used", false))
		n += int(preview(rules, will, id, rank, used).get("pts", 0))
	return n
