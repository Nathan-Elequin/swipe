extends RefCounted
## Grandpa's dares: one optional slip pinned to the map each outing. Doing it earns a
## stamp in the journal and a word from Nib, never power. Pure rules, loaded with preload.
##
## A dare only counts if the player comes home. Each one is checked against the outing's
## tally (see main.gd `_outing`), so add a dare only for something the tally records.

const COPY := preload("res://scripts/player_copy.gd")

## Dropped for now (Nathan, 2026-12-20): with the map slip gone the player could not see
## a dare until the postcard. Dares are still chosen, judged and stamped in the save, but
## nothing the player reads mentions them while this is false. Set true to bring them back.
static var shown: bool = false

## id, the words on the slip, and whether it needs a second area to be reachable.
const DARES := [
	["clean_clear", "Clear a dungeon without losing any HP.", false],
	["no_moves", "Come home without spending a single Move.", false],
	["boss_block", "Stop a Boss's whole attack with Block.", false],
	["exact_two", "Twice in one outing, hit a monster for exactly its HP.", false],
	["rare_unused", "Bring a Rare item home without using it once.", false],
	["full_hand", "Come home carrying ten items.", false],
	["last_heart", "Clear a dungeon with just 1 HP left.", false],
	["two_deep", "Clear two dungeons in one outing and come home.", true],
	["two_bosses", "Beat two Bosses in one outing.", true],
]


static func all_ids() -> Array:
	var out: Array = []
	for row in DARES:
		out.append(str(row[0]))
	return out


static func exists(id: String) -> bool:
	return all_ids().has(id)


static func text_of(id: String) -> String:
	for row in DARES:
		if str(row[0]) == id:
			return COPY.text("dare." + id, str(row[1]))
	return ""


## Which dare goes on the slip. `outing_n` is how many outings the player has started,
## `stamps` the dares already done, `deeper_open` whether a second area can be reached.
## Dares not yet done come first; once all are stamped they simply come round again.
static func pick(outing_n: int, stamps: Dictionary, deeper_open: bool) -> String:
	var ok: Array = []
	for row in DARES:
		if bool(row[2]) and not deeper_open:
			continue
		ok.append(str(row[0]))
	if ok.is_empty():
		return ""
	var fresh: Array = []
	for id in ok:
		if int(stamps.get(id, 0)) <= 0:
			fresh.append(id)
	var pool: Array = fresh if not fresh.is_empty() else ok
	return str(pool[posmod(outing_n, pool.size())])


## Was the dare done? `t` is the outing's tally plus what came home:
## home, dungeons, moves, exact, boss_blocked, last_heart, clean_clears, bosses (names),
## hand (count), rare_unused (bool).
static func done(id: String, t: Dictionary) -> bool:
	if not bool(t.get("home", false)):
		return false
	match id:
		"clean_clear":
			return int(t.get("clean_clears", 0)) >= 1
		"no_moves":
			return int(t.get("moves", 0)) == 0 and int(t.get("dungeons", 0)) >= 1
		"boss_block":
			return bool(t.get("boss_blocked", false))
		"exact_two":
			return int(t.get("exact", 0)) >= 2
		"rare_unused":
			return bool(t.get("rare_unused", false))
		"full_hand":
			return int(t.get("hand", 0)) >= 10
		"last_heart":
			return bool(t.get("last_heart", false))
		"two_deep":
			return int(t.get("dungeons", 0)) >= 2
		"two_bosses":
			return (t.get("bosses", []) as Array).size() >= 2
	return false
