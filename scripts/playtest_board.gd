extends RefCounted
## Public board of playtesters (B03). Pure, no scene: what one player's line on the board says.
## main.gd sends it as the "board_progress" telemetry event when the player reaches the cabin
## and when the nickname changes. The worker keeps only each player's newest one and shows
## only players with a nickname, so clearing the nickname takes the player off the board.
## Only the nickname and progress go out: areas opened, how full each cabinet is, and
## whether the player holds a victory code.

const SHELL := preload("res://scripts/campaign_shell.gd")
const NICK := preload("res://scripts/playtest_nickname.gd")

const EVENT := "board_progress"


static func progress(rules: Dictionary, state: Dictionary, nickname: String, has_code: bool) -> Dictionary:
	var areas: Array = []
	var cabinets: Array = []
	var quota: int = SHELL.quota_of(rules)
	var i := 0
	for raw in SHELL.biomes_of(rules):
		if typeof(raw) != TYPE_DICTIONARY:
			i += 1
			continue
		var b: Dictionary = raw
		var id := str(b.get("id", ""))
		var area := str(b.get("name", id))
		if SHELL.biome_unlocked(rules, state, i):
			areas.append(area)
		cabinets.append({"area": area, "have": mini(quota, SHELL.cabinet_count(state, id)), "of": quota})
		i += 1
	return {
		"nickname": NICK.clean(nickname),
		"areas": areas,
		"cabinets": cabinets,
		"has_code": has_code,
	}
