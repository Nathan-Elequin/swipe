extends RefCounted
## G14: handed-out codes for Grandfather's lockbox. Nathan gives a code to one player (a
## winner, say) and it gives that save a reward, such as one card put in its cabinet
## early. Pure rules, no scene.
##
## The list lives in data/handout-codes.json. Like the tester codes, the repo keeps only
## each code's SHA-256, never the code. Nathan adds a row with
## `py tools/codes/add_handout_code.py <five digits> <card id>`.
## The lockbox tries the tester codes first, then this list.
##
## The save remembers the fingerprints it has opened in "handout_codes_used". Old saves
## have none, which reads as an empty list.

const SHELL := preload("res://scripts/campaign_shell.gd")
const CHEATS := preload("res://scripts/cabin/cheat_codes.gd")

const DATA_PATH := "res://data/handout-codes.json"
const SAVE_KEY := "handout_codes_used"
const REWARD_CARD := "unlock_card"


## Every row in the list, or [] when the file is missing or empty.
static func load_rows(path: String = DATA_PATH) -> Array:
	var data: Dictionary = SHELL.read_json(path)
	var rows: Variant = data.get("codes", [])
	if typeof(rows) != TYPE_ARRAY:
		return []
	var out: Array = []
	for raw in rows:
		if typeof(raw) == TYPE_DICTIONARY and str(raw.get("sha", "")).length() == 64:
			out.append(raw)
	return out


## The row a typed code opens, or {} when it opens nothing.
static func find_row(code: String, rows: Array) -> Dictionary:
	var c := code.strip_edges()
	if c.length() != CHEATS.CODE_DIGITS or not c.is_valid_int():
		return {}
	var sha := c.sha256_text()
	for raw in rows:
		if str(raw.get("sha", "")) == sha:
			return raw
	return {}


## Fingerprints this save has already opened.
static func used_list(state: Dictionary) -> Array:
	var raw: Variant = state.get(SAVE_KEY, [])
	var out: Array = []
	if typeof(raw) == TYPE_ARRAY or typeof(raw) == TYPE_PACKED_STRING_ARRAY:
		for v in raw:
			var s := str(v)
			if s != "" and not out.has(s):
				out.append(s)
	return out


static func is_used(state: Dictionary, sha: String) -> bool:
	return used_list(state).has(sha)


## Apply one handed-out code. Same result shape as CheatCodes.apply:
## {ok, id, toast_key, toast_vars, action, detail}; "status" true means "show the line in
## the lockbox instead of shaking". ctx: rules, state, entries ({id, pool} of live cards),
## and optionally items_by_id for the card's name.
static func apply(code: String, ctx: Dictionary, rows: Array) -> Dictionary:
	var row := find_row(code, rows)
	if row.is_empty():
		return _fail("", "cabin.dev.code.wrong", {}, false)
	var state: Dictionary = ctx.get("state", {})
	var rules: Dictionary = ctx.get("rules", {})
	if typeof(state) != TYPE_DICTIONARY:
		return _fail("", "cabin.dev.code.wrong", {}, false)
	var sha := str(row.get("sha", ""))
	match str(row.get("reward", "")):
		REWARD_CARD:
			return _unlock_card(rules, state, ctx, sha, str(row.get("card", "")))
		_:
			return _fail(sha, "cabin.code.handout.not_ready", {}, true)


static func _unlock_card(rules: Dictionary, state: Dictionary, ctx: Dictionary, sha: String, card: String) -> Dictionary:
	var pool := ""
	for raw in ctx.get("entries", []):
		if typeof(raw) == TYPE_DICTIONARY and str(raw.get("id", "")) == card:
			pool = str(raw.get("pool", ""))
			break
	## The card is not in this build yet (still being made, or on hold): keep the code
	## unused so it works once the card is live.
	if card == "" or pool == "":
		return _fail(sha, "cabin.code.handout.not_ready", {}, true)
	var vars := {"name": card_name(ctx, card)}
	var banked: Dictionary = state.get("banked", {}) if typeof(state.get("banked", {})) == TYPE_DICTIONARY else {}
	var already := banked.has(card)
	SHELL.bank(rules, state, [card], {card: pool})
	_mark_used(state, sha)
	var key := "cabin.code.handout.already" if already else "cabin.code.handout.card"
	return {"ok": true, "id": "handout", "toast_key": key, "toast_vars": vars, "action": "", "detail": card}


static func card_name(ctx: Dictionary, card: String) -> String:
	var items: Variant = ctx.get("items_by_id", {})
	if typeof(items) == TYPE_DICTIONARY and (items as Dictionary).has(card):
		var c: Variant = items[card]
		if typeof(c) == TYPE_DICTIONARY:
			var n := str((c as Dictionary).get("name", "")).strip_edges()
			if n != "":
				return n
	return card


static func _mark_used(state: Dictionary, sha: String) -> void:
	var used := used_list(state)
	if not used.has(sha):
		used.append(sha)
	state[SAVE_KEY] = used


static func _fail(sha: String, key: String, vars: Dictionary, status: bool) -> Dictionary:
	return {"ok": false, "id": "handout" if sha != "" else "", "toast_key": key, "toast_vars": vars, "action": "", "detail": "", "status": status}
