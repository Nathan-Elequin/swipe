extends SceneTree
## Every item in play gets used once in a small staged fight. Fails if the game gets
## stuck, if the item has no picture or no rule text, or if an item that should do
## something leaves the fight exactly as it was.
## Run: godot --headless --path . --script res://scripts/dev/every_card_items_selftest.gd
## Expect EVERY_ITEM_OK. EVERY_CARD_ONLY=<id,id> runs just those.

const LIB := preload("res://scripts/dev/every_card_lib.gd")

## Items whose use changes nothing in this plain fight, and why. Keep the reason honest:
## an item belongs here only when "nothing happens" is the rule, not a bug.
const NOTHING_EXPECTED := {
	"recycler": "It counts the items you discard. Clicking it does nothing.",
	## Passive On-Spin — click is refused; fires from Spin only (same idea as Pacemaker's Unplayable line).
	"big_boulder": "The Boulder is passive. Clicking it does nothing; it fires on Spin.",
	"ouroboros_band": "Ouroboros Band is unplayable. Clicking it does nothing; it fires on Spin.",
	"venom_veins": "Venom Veins is On Spin only. Clicking it does nothing.",
}

## The fight an item is used in when the plain one does not suit it.
## Keys: hp, blk, face (monster to face), side (the monsters beside it), face_hp, face_atk, hand (the other items held),
## deck (fight inside a dungeon with monsters still waiting), use_first (items used
## before it), move_left_first, last_spun_atk, item (values set on the item itself).
const SCENES := {
	"da_boot": {"face_hp": 2},
	"bag_of_holding": {"face_hp": 2},
	"sledgehammer": {"face_atk": 6},
	"grimoire": {"last_spun_atk": 3},
	"grief_jar": {"hand": ["shield", "arrow_head"], "use_first": ["arrow_head"]},
	"quiet_bell": {"face": "dragon"},
	"last_match": {"hand": ["shield"]},
	"chakram": {"hand": [], "main": {"chakram_bank": 4}},
	"mirror_shard": {"main": {"peak_blk_gain": 3}},
	"blood_bank": {"face_hp": 2, "main": {"hp_lost_dungeon": 5}},
	"freeze_ray": {"hand": ["shield", "double_axe"], "freeze_hand": true},
	"nebula": {"hand": ["shield", "double_axe"]},
	"homunculus": {"hand": ["shield", "arrow_head", "sai"]},
	"measuring_tape": {"hp": 2},
	"orb": {"blk": 5},
	"tesla_coil": {"blk": 6},
	"catapult": {"deck": true},
	"padlock": {"deck": true},
	"spinning_top": {"item": {"spinning_top_n": 2}},
	"shardplate": {"deck": true, "move_left_first": true},
	## Seed stored Block so Use can cash out; Move+Petrify covered by anchor_selftest.
	"anchor": {"item": {"anchor_blk": 3}},
	## Open Bounty is Unplayable; seed a Completed Bounty facing her so Use defeats her.
	"bounty": {
		"face": "bounty_hunter",
		"item": {
			"bounty_done": true,
			"bounty_target_name": "Golem",
			"bounty_target_id": "golem",
			"name": "Completed Bounty",
			"ability": "Defeat the Bounty Hunter",
		},
	},
	## Cube Curse needs facing HP strictly below its HP (default 5); plain Golem is 7.
	"gelatinous_cube_curse": {"face_hp": 4},
	## It Silences a Neighbor, so a Neighbor needs an ability to Silence. The plain ones have none.
	"wand_of_nope": {"side": "bandit"},
	## Wave 2: Scary Mask only fires when Take would kill you.
	"scary_mask": {"hp": 4, "blk": 0, "face_atk": 5},
}

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("EVERY_ITEM_FAIL")
		quit(1)
		return
	var ids: Array = lib.ids_to_run("items")
	for id in ids:
		await _one(str(id))
	lib.summary("EVERY_ITEM", ids.size())
	quit(1 if not lib.fails.is_empty() else 0)


func _one(id: String) -> void:
	var main: Node = lib.main
	var row: Dictionary = main.items_by_id.get(id, {})
	if row.is_empty():
		lib.fail(id, "not in the card list")
		return
	## Picture and text.
	var tex = main.tex_by_item.get(id, null)
	if tex == null:
		lib.fail(id, "has no picture, not even the stand-in")
	elif main.art.is_placeholder(tex):
		lib.note(id, "is wearing the stand-in picture")
	lib.check_sound("items", id)

	var scene: Dictionary = SCENES.get(id, {})
	var hand: Array = []
	hand.append_array(scene.get("hand", ["shield", "double_axe"]))
	hand.append(id)
	var face: String = str(scene.get("face", LIB.PLAIN_A))
	var side: String = str(scene.get("side", LIB.PLAIN_B))
	if not lib.stage([face, side, LIB.PLAIN_A, LIB.PLAIN_B, LIB.PLAIN_A, side], face, hand):
		lib.fail(id, "the fight could not be staged")
		return
	main.hp = int(scene.get("hp", 4))
	main.blk = int(scene.get("blk", 2))
	main.moves_left = 3
	main.last_mob_atk = int(scene.get("last_spun_atk", 0))
	main.delve_deck.clear()
	if bool(scene.get("deck", false)):
		main.in_delve = true
		main.delve_deck.append(LIB.PLAIN_A)
		main.delve_deck.append(LIB.PLAIN_B)
	lib.set_face(int(scene.get("face_hp", -1)), int(scene.get("face_atk", -1)))
	for mk in scene.get("main", {}).keys():
		main.set(str(mk), scene["main"][mk])
	if bool(scene.get("freeze_hand", false)):
		for other in main.hotbar:
			if str(other.get("card_id", "")) == id:
				continue
			other["petrified"] = true
			other["petrify_source"] = "freeze_ray"
	var uid: int = lib.uid_of(id)
	if uid < 0:
		lib.fail(id, "did not arrive in the hand")
		return
	var it: Dictionary = main._find_item(uid)
	for key in scene.get("item", {}).keys():
		it[key] = scene["item"][key]
	for first_id in scene.get("use_first", []):
		var first_uid: int = lib.uid_of(str(first_id))
		var first_stuck: String = await lib.act(func() -> void: await main._use_item(first_uid))
		if first_stuck != "":
			lib.fail(id, "setting up its fight got stuck (%s)" % first_stuck)
			return
	if bool(scene.get("move_left_first", false)):
		var move_stuck: String = await lib.act(func() -> void: await main._try_move(1))
		if move_stuck != "":
			lib.fail(id, "setting up its fight got stuck (%s)" % move_stuck)
			return
	it = main._find_item(uid)
	if it.is_empty():
		lib.fail(id, "left the hand while its fight was being set up")
		return
	var rule: Dictionary = main._item_rule(it)
	if str(rule.get("title", "")).strip_edges() == "" or str(rule.get("body", "")).strip_edges() == "":
		lib.fail(id, "has no name or no rule text when inspected")
	var printed: String = str(row.get("ability", ""))
	var unplayable: bool = printed.begins_with("Unplayable")

	lib.log_clear()
	var before: String = lib.snapshot()
	var stuck: String = await lib.act(func() -> void: await main._use_item(uid))
	if stuck != "":
		lib.fail(id, "the game did not go quiet after using it (%s)" % stuck)
		return
	var after: String = lib.snapshot()
	var refused: bool = lib.refused()
	var changed: bool = before != after and not refused
	if unplayable:
		if changed:
			lib.fail(id, "says Unplayable but clicking it changed the fight")
	elif NOTHING_EXPECTED.has(id):
		if changed:
			lib.fail(id, "is listed as doing nothing in a plain fight, but it did something. Take it off the list.")
	elif not changed:
		if refused:
			lib.fail(id, "the game refused to use it in this fight. Give it a fight that suits it in SCENES.")
		else:
			lib.fail(id, "using it changed nothing at all")
	## The fight must still be playable afterwards.
	var phase: String = str(main.phase)
	if not ["fighting", "ready", "rest", "won", "title", "cleared"].has(phase):
		lib.note(id, "left the game in phase '%s'" % phase)
