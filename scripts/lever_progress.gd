extends RefCounted
## How far the next trophy-board lever is from lighting, and what climbing home with
## the hand right now would add. Pure rules, loaded with preload.
##
## The rule it reads (data/campaign.json, scripts/cabin/trophy_board_model.gd): each
## area has a board; once `cabinet_quota` (5) different items of that board's area are
## home, its lever lights; pulling it opens the next area. An item counts for the board
## of the area printed on it, wherever it was found.
##
## `faces` are TrophyBoardModel.faces(): {pool_id, name, index, ids}.

const SHELL := preload("res://scripts/campaign_shell.gd")
const MODEL := preload("res://scripts/cabin/trophy_board_model.gd")
const COPY := preload("res://scripts/player_copy.gd")


## The lever the player is working towards.
## kind "need": not lit yet, `left` more new finds light it.
## kind "ready": lit, waiting to be pulled at home.
## kind "done": every lever has been pulled.
static func target(rules: Dictionary, state: Dictionary, faces: Array) -> Dictionary:
	var quota: int = SHELL.quota_of(rules)
	for raw in faces:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var face: Dictionary = raw
		if _pulled(rules, state, face):
			continue
		var have: int = MODEL.claimed_unique(state, face)
		var out := {
			"kind": "ready" if have >= quota else "need",
			"board": str(face.get("name", "")),
			"pool": str(face.get("pool_id", "")),
			"next": SHELL.biome_name(rules, MODEL.next_biome_id(rules, face)),
			"have": mini(have, quota),
			"quota": quota,
			"left": maxi(0, quota - have),
		}
		return out
	return {"kind": "done", "board": "", "pool": "", "next": "", "have": 0, "quota": quota, "left": 0}


## What banking `ids` (the hand) would add: how many new finds, which levers that
## lights, and how many the target lever would still need afterwards.
static func haul(rules: Dictionary, state: Dictionary, faces: Array, ids: Array) -> Dictionary:
	var banked: Variant = state.get("banked", {})
	if typeof(banked) != TYPE_DICTIONARY:
		banked = {}
	var quota: int = SHELL.quota_of(rules)
	var fresh := {}
	var lights: Array = []
	var after := -1
	var goal: Dictionary = target(rules, state, faces)
	for raw in faces:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var face: Dictionary = raw
		var members := {}
		for id in MODEL.face_ids_flat(face):
			members[str(id)] = true
		var adds := 0
		for raw_id in ids:
			var id: String = str(raw_id)
			if id == "" or not members.has(id) or (banked as Dictionary).has(id) or fresh.has(id):
				continue
			fresh[id] = true
			adds += 1
		var have: int = MODEL.claimed_unique(state, face)
		if not _pulled(rules, state, face) and have < quota and have + adds >= quota:
			lights.append(str(face.get("name", "")))
		if str(face.get("pool_id", "")) == str(goal.get("pool", "")) and str(goal.get("kind", "")) == "need":
			after = maxi(0, quota - have - adds)
	return {"new": fresh.size(), "lights": lights, "board": str(goal.get("board", "")), "left": after}


## The pause menu's line. "" when there is nothing to say.
static func pause_line(rules: Dictionary, state: Dictionary, faces: Array) -> String:
	var t: Dictionary = target(rules, state, faces)
	match str(t.get("kind", "")):
		"need":
			var key: String = "lever.pause.need_one" if int(t.left) == 1 else "lever.pause.need"
			var fb: String = "{board} lever: {have} of {quota} finds home. 1 more new find lights it." if int(t.left) == 1 else "{board} lever: {have} of {quota} finds home. {left} more new finds light it."
			return COPY.fill(key, {"board": t.board, "have": t.have, "quota": t.quota, "left": t.left}, fb)
		"ready":
			return COPY.fill("lever.pause.ready", {"board": t.board, "next": t.next}, "The {board} lever is lit. Pull it at home to open {next}.")
		"done":
			if faces.is_empty():
				return ""
			return COPY.text("lever.pause.done", "Every lever is pulled.")
	return ""


## The line under "Head home" at the rope: what climbing home now would add.
static func haul_line(rules: Dictionary, state: Dictionary, faces: Array, ids: Array) -> String:
	var h: Dictionary = haul(rules, state, faces, ids)
	var n: int = int(h.new)
	if n <= 0:
		return COPY.text("lever.haul.none", "No new finds in your hand.")
	var count: String = COPY.text("lever.haul.one", "1 new find.") if n == 1 else COPY.fill("lever.haul.many", {"n": n}, "{n} new finds.")
	var lights: Array = h.lights
	if not lights.is_empty():
		return count + " " + COPY.fill("lever.haul.lights", {"board": str(lights[0])}, "That lights the {board} lever.")
	if int(h.left) > 0:
		return count + " " + COPY.fill("lever.haul.short", {"board": h.board, "left": h.left}, "The {board} lever still needs {left}.")
	return count


## Convenience for callers that hold the catalog, not the faces.
static func faces_for(rules: Dictionary, items_by_id: Dictionary) -> Array:
	return MODEL.faces(rules, items_by_id)


## This board's lever has been pulled (its next area, or Endless, is open).
static func _pulled(rules: Dictionary, state: Dictionary, face: Dictionary) -> bool:
	return SHELL.portal_opened(state, MODEL.next_biome_id(rules, face))
