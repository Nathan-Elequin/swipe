extends RefCounted
## Cheers: the short gold banners for clever plays. Which cheers exist, how rare each one
## is, and when each is earned. Pure rules, loaded with preload. main.gd gathers the
## facts, keeps a `Tally`, and shows the banner (`_cheer`), at most one per fight.
##
## Every cheer has a rank: the higher, the rarer. When several are earned at once only the
## highest shows, and the highest of the whole outing goes on the postcard. Fight cheers
## share the fight's one banner; dungeon and home cheers show at the clear or on the way
## home, whatever the fight already showed.
##
## The words live in data/player-copy.json under "moment.<id>". A cheer whose id is in the
## "off" list of data/cheers.json never shows and is never remembered.

const MOMENT := preload("res://scripts/moment_rules.gd")
const OFF_PATH := "res://data/cheers.json"

const FIGHT := "fight"
const DUNGEON := "dungeon"
const HOME := "home"

## Overkill by at least this much is "Way too much!".
const WAY_TOO_MUCH := 10
## A fully blocked hit of at least this much is a "Wall!".
const WALL_MIN := 8
## Items used in one fight before a kill counts as a combo, and a big one.
const COMBO := 3
const BIG_COMBO := 4
## A Keep item used this many times in one fight.
const OLD_FAITHFUL := 3
## Landing on the same monster this many Spins in a row.
const AGAIN := 3
## Clears in a row with no healing in the rest room between them.
const TOUGH_AS_BOOTS := 2
## Areas carried through with Grandpa's Lantern still unused.
const STEADY_HANDS := 3
## Dungeons in one run for "All the way down!".
const ALL_THE_WAY := 5
const FULL_POCKETS := 10
const HAUL := 3

## id: [rank, when it shows]. Higher rank = rarer = wins.
const CHEERS := {
	"exact": [10, FIGHT],
	"overkill": [12, FIGHT],
	"no_takebacks": [8, DUNGEON],
	"fresh_pot": [14, FIGHT],
	"again": [16, FIGHT],
	"way_too_much": [18, FIGHT],
	"combo": [20, FIGHT],
	"perfect_block": [22, FIGHT],
	"old_faithful": [24, FIGHT],
	"slow_steady": [26, FIGHT],
	"fumes": [27, DUNGEON],
	"wall": [28, FIGHT],
	"last_item": [30, FIGHT],
	"didnt_budge": [31, DUNGEON],
	"still_standing": [32, FIGHT],
	"big_combo": [34, FIGHT],
	"tough_boots": [35, DUNGEON],
	"whisker": [36, FIGHT],
	"full_pockets": [37, HOME],
	"two_for_one": [38, FIGHT],
	"didnt_need": [39, DUNGEON],
	"not_so_fast": [40, FIGHT],
	"haul": [41, HOME],
	"watered_down": [42, FIGHT],
	"friendly_fire": [44, FIGHT],
	"shiny": [45, HOME],
	"boss_blocked": [46, FIGHT],
	"untouched": [47, DUNGEON],
	"no_shield": [48, FIGHT],
	"straight_point": [50, FIGHT],
	"boss_exact": [52, FIGHT],
	"one_hit": [56, FIGHT],
	"nothing_touched": [58, DUNGEON],
	"steady_hands": [60, DUNGEON],
	"close_one": [62, FIGHT],
	"brink": [64, FIGHT],
	"poison_whisker": [66, FIGHT],
	"boss_parade": [68, DUNGEON],
	"clean_sweep": [70, FIGHT],
	"boss_whisker": [72, FIGHT],
	"last_heart": [80, DUNGEON],
	"all_the_way": [95, DUNGEON],
	"abyss_clear": [100, DUNGEON],
}

static var _off: Array = []
static var _off_loaded := false


static func all_ids() -> Array:
	return CHEERS.keys()


static func exists(id: String) -> bool:
	return CHEERS.has(id)


static func rank(id: String) -> int:
	return int((CHEERS[id] as Array)[0]) if CHEERS.has(id) else 0


static func scope(id: String) -> String:
	return str((CHEERS[id] as Array)[1]) if CHEERS.has(id) else FIGHT


static func copy_key(id: String) -> String:
	return MOMENT.copy_key(id)


## The switched-off ids from data/cheers.json, read once.
static func off_list() -> Array:
	if _off_loaded:
		return _off
	_off_loaded = true
	_off = []
	var f := FileAccess.open(OFF_PATH, FileAccess.READ)
	if f == null:
		return _off
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY and typeof((parsed as Dictionary).get("off", null)) == TYPE_ARRAY:
		for v in (parsed as Dictionary)["off"]:
			var s: String = str(v).strip_edges()
			if s != "":
				_off.append(s)
	return _off


## For self-tests: pretend the off list says this.
static func set_off(ids: Array) -> void:
	_off = ids.duplicate()
	_off_loaded = true


static func is_on(id: String) -> bool:
	return CHEERS.has(id) and not off_list().has(id)


## The rarest switched-on cheer in `ids` ("" when there is none).
static func best(ids: Array) -> String:
	var out := ""
	for raw in ids:
		var id: String = str(raw)
		if is_on(id) and rank(id) > rank(out):
			out = id
	return out


## The better of two remembered cheers, switch or no switch (the postcard keeps old ones).
static func better(a: String, b: String) -> String:
	if not CHEERS.has(a):
		return b if CHEERS.has(b) else ""
	if not CHEERS.has(b):
		return a
	return a if rank(a) >= rank(b) else b


## --- When each cheer is earned. Each takes plain facts and returns the ids earned. ---

## A monster is beaten. Facts:
##   cause: "item" (your item was resolving), "poison", "monster" (another monster attacked
##          it: Hydra's bite, a bribed Hired Hand), "block" (beaten with HP left) or "other".
##   rank, card_id, hp_before and dmg (the killing hit; -1 when it was not a hit),
##   player_hp, player_poison, fight_uses (items used this fight, this one too),
##   last_item, from_soup, uses_on_it (item uses that ever hit it, this one too),
##   ever_hit, first_spin (beaten in the Spin it was first faced), fled_once,
##   block_items (Block items in your hand), watered (a Boss the soup turned into this).
static func kill_cheers(f: Dictionary) -> Array:
	var out: Array = []
	var cause: String = str(f.get("cause", ""))
	var r: int = int(f.get("rank", 1))
	var boss: bool = r >= MOMENT.BOSS_RANK
	var id: String = str(f.get("card_id", ""))
	var hp_before: int = int(f.get("hp_before", -1))
	var dmg: int = int(f.get("dmg", -1))
	if hp_before > 0 and dmg > 0:
		var k: String = MOMENT.kill_kind(hp_before, dmg)
		if k != "":
			out.append(k)
		if k == "exact" and boss:
			out.append("boss_exact")
		if dmg - hp_before >= WAY_TOO_MUCH:
			out.append("way_too_much")
	if cause == "monster":
		out.append("friendly_fire")
		return out
	if cause == "poison" and not bool(f.get("ever_hit", false)):
		out.append("slow_steady")
	if int(f.get("player_hp", 0)) == 1:
		out.append("whisker")
		if boss:
			out.append("boss_whisker")
		if int(f.get("player_poison", 0)) > 0:
			out.append("poison_whisker")
	if boss and bool(f.get("first_spin", false)):
		out.append("straight_point")
	if bool(f.get("watered", false)) and r == 2:
		out.append("watered_down")
	if id == "dragon" and int(f.get("block_items", 0)) == 0:
		out.append("no_shield")
	if id == "scaredcrow" or (id == "commander" and bool(f.get("fled_once", false))):
		out.append("not_so_fast")
	if cause == "item":
		var uses: int = int(f.get("fight_uses", 0))
		if uses >= BIG_COMBO:
			out.append("big_combo")
		elif uses == COMBO:
			out.append("combo")
		if bool(f.get("from_soup", false)):
			out.append("fresh_pot")
		if bool(f.get("last_item", false)):
			out.append("last_item")
		if boss and int(f.get("uses_on_it", 0)) == 1:
			out.append("one_hit")
	return out


## One item use has finished; `kills` monsters fell while it resolved.
static func use_end_cheers(kills: int) -> Array:
	if kills >= 3:
		return ["clean_sweep"]
	if kills == 2:
		return ["two_for_one"]
	return []


## An item is used; it has now been used `times` this fight (only Keep items come back).
static func use_cheers(times: int) -> Array:
	return ["old_faithful"] if times == OLD_FAITHFUL else []


## One hit of a monster's swing landed on you: its Attack, what got through, whether it
## ignored Block, and your Block before and after.
static func swing_cheers(attack: int, incoming: int, pierce: bool, block_before: int, block_after: int) -> Array:
	var out: Array = []
	if attack <= 0 or incoming > 0 or pierce or block_before <= 0:
		return out
	if attack >= WALL_MIN:
		out.append("wall")
	if block_after == 0:
		out.append("perfect_block")
	return out


## You just lost HP and are still up.
static func hp_lost_cheers(hp_after: int) -> Array:
	return ["still_standing"] if hp_after == 1 else []


## You were healed. `low` is the lowest HP you had this dungeon.
static func heal_cheers(hp: int, hp_max: int, low: int) -> Array:
	return ["brink"] if hp >= hp_max and low == 1 else []


## You spent a Move to walk away from a monster with `threat` Attack.
static func move_cheers(moves_after: int, threat: int, hp: int, blk: int, pierce: bool) -> Array:
	if moves_after != 0 or threat <= 0:
		return []
	return ["close_one"] if threat >= hp + (0 if pierce else blk) else []


## The Spin landed on the same monster `in_a_row` times running.
static func spin_cheers(in_a_row: int) -> Array:
	return ["again"] if in_a_row == AGAIN else []


## A dungeon is cleared. Facts: hp, moves_spent, moves_left, full_moves, hp_lost (times
## you lost HP), blocked (Block ever stopped a hit), bosses (Bosses beaten here), streak
## (clears in a row with no rest-room healing, this one too), dungeons (cleared this run,
## this one too), final_area (the last area, first time this outing), lantern_areas
## (areas carried through with the Lantern unused, this one too), undos.
static func clear_cheers(f: Dictionary) -> Array:
	var out: Array = []
	var spent: int = int(f.get("moves_spent", 0))
	var left: int = int(f.get("moves_left", 0))
	if MOMENT.last_heart_clear(int(f.get("hp", 0))):
		out.append("last_heart")
	if spent == 0 and left > 0:
		out.append("didnt_budge")
		if left >= int(f.get("full_moves", 4)):
			out.append("didnt_need")
	if left == 0 and spent > 0:
		out.append("fumes")
	if int(f.get("hp_lost", 0)) == 0:
		out.append("untouched")
		if not bool(f.get("blocked", false)):
			out.append("nothing_touched")
	if int(f.get("bosses", 0)) >= 3:
		out.append("boss_parade")
	if int(f.get("streak", 0)) >= TOUGH_AS_BOOTS:
		out.append("tough_boots")
	if bool(f.get("final_area", false)):
		out.append("abyss_clear")
		if int(f.get("dungeons", 0)) >= ALL_THE_WAY:
			out.append("all_the_way")
	if int(f.get("lantern_areas", 0)) == STEADY_HANDS:
		out.append("steady_hands")
	if int(f.get("undos", 0)) == 0:
		out.append("no_takebacks")
	return out


## Coming home: how many items, how many new finds, and whether a new find is Rare.
static func home_cheers(items: int, fresh: int, rare_new: bool) -> Array:
	var out: Array = []
	if items >= FULL_POCKETS:
		out.append("full_pockets")
	if fresh >= HAUL:
		out.append("haul")
	if rare_new:
		out.append("shiny")
	return out


## What the game remembers to earn the cheers above: per outing, per dungeon, per fight
## and per item use. Plain counters, no scene needed.
class Tally:
	## Outing.
	var soup_uids := {}
	var watered := {}
	var streak := 0
	var lantern_areas := 0
	var final_done := false
	## Dungeon.
	var moves_spent := 0
	var undos := 0
	var blocked := false
	var bosses := 0
	var low_hp := 99
	var brink_done := false
	## Fight (one Spin).
	var spins := 0
	var fight_uses := 0
	var item_uses := {}
	var last_face := -1
	var face_row := 0
	var first_faced := {}
	var hit_by := {}
	## One item use.
	var use_open := false
	var use_serial := 0
	var use_uid := -1
	var use_kills := 0
	var use_last := false
	var use_soup := false

	func begin_outing() -> void:
		soup_uids = {}
		watered = {}
		streak = 0
		lantern_areas = 0
		final_done = false
		spins = 0
		last_face = -1
		face_row = 0
		first_faced = {}
		hit_by = {}
		begin_dungeon()
		begin_fight()

	func begin_dungeon() -> void:
		moves_spent = 0
		undos = 0
		blocked = false
		bosses = 0
		low_hp = 99
		brink_done = false

	## A Spin starts a new fight.
	func begin_fight() -> void:
		close_use()
		spins += 1
		fight_uses = 0
		item_uses = {}

	## The Spin landed. Returns how many Spins in a row it has been this monster.
	func land(seat_uid: int) -> int:
		face_row = face_row + 1 if seat_uid == last_face and seat_uid >= 0 else 1
		last_face = seat_uid
		if seat_uid >= 0 and not first_faced.has(seat_uid):
			first_faced[seat_uid] = spins
		return face_row

	func first_spin(seat_uid: int) -> bool:
		return seat_uid >= 0 and int(first_faced.get(seat_uid, -1)) == spins

	## An item is used. `hand_left` counts the usable items in hand, this one too.
	## Returns how often this item has been used this fight, or 0 when it is the same
	## use being logged again.
	func note_use(uid: int, hand_left: int) -> int:
		if use_open and uid == use_uid:
			return 0
		use_open = true
		use_serial += 1
		use_uid = uid
		use_kills = 0
		use_last = hand_left <= 1
		use_soup = soup_uids.has(uid)
		fight_uses += 1
		item_uses[uid] = int(item_uses.get(uid, 0)) + 1
		return int(item_uses[uid])

	## The use is over. Returns how many monsters fell during it.
	func close_use() -> int:
		var k: int = use_kills if use_open else 0
		use_open = false
		use_uid = -1
		use_kills = 0
		use_last = false
		use_soup = false
		return k

	## Your item's Attack reached this monster.
	func note_hit(seat_uid: int) -> void:
		if not use_open or seat_uid < 0:
			return
		if not hit_by.has(seat_uid):
			hit_by[seat_uid] = {}
		(hit_by[seat_uid] as Dictionary)[use_serial] = true

	func ever_hit(seat_uid: int) -> bool:
		return hit_by.has(seat_uid)

	func uses_on(seat_uid: int) -> int:
		return (hit_by[seat_uid] as Dictionary).size() if hit_by.has(seat_uid) else 0

	## A monster fell while your item was resolving.
	func note_item_kill(seat_uid: int) -> void:
		if not use_open:
			return
		note_hit(seat_uid)
		use_kills += 1

	func note_hp(hp: int) -> void:
		low_hp = mini(low_hp, hp)

	## True once per dungeon, the first time it is asked after you hit 1 HP.
	func take_brink() -> bool:
		if brink_done or low_hp != 1:
			return false
		brink_done = true
		return true

	func note_rest_heal() -> void:
		streak = 0

	func note_soup_item(uid: int) -> void:
		soup_uids[uid] = true

	func note_watered(card_id: String) -> void:
		if card_id != "":
			watered[card_id] = true

	## The dungeon is cleared. Moves the run counters on and returns the facts they add.
	func clear(lantern_held: bool, final_area: bool) -> Dictionary:
		streak += 1
		lantern_areas = lantern_areas + 1 if lantern_held else 0
		var final_now: bool = final_area and not final_done
		if final_area:
			final_done = true
		return {
			"moves_spent": moves_spent,
			"blocked": blocked,
			"bosses": bosses,
			"streak": streak,
			"final_area": final_now,
			"lantern_areas": lantern_areas,
			"undos": undos,
		}
