extends SceneTree
## Beggar rework: "When I enter, I steal one of your items until you defeat me."
## The stolen item leaves the hand whole, rides on Beggar's wheel entry, and comes back
## exactly once: Defeat, Catapult, Polymorph, Bag of Holding, leaving the dungeon.
## Run: godot --headless --path . --script res://scripts/dev/beggar_steal_selftest.gd
## Expect: BEGGAR_STEAL_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const HOLD := preload("res://scripts/fx/beggar_hold.gd")
const STATES := preload("res://scripts/monster_states.gd")
const KEYWORDS := preload("res://scripts/keyword_defs.gd")
const WHEEL := ["beggar", "golem", "wizard", "golem", "wizard", "golem"]
const KILL_ATTACK := "arrow_head"

var lib
var main: Node
var failed := false


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("BEGGAR_STEAL_FAIL")
		quit(1)
		return
	main = lib.main
	await _a_uniform_pick()
	await _a_steals_any_item()
	await _b_waits_for_opening_hand()
	await _b_empty_hand_whiffs()
	await _c_counters_pause()
	await _d_defeat_returns()
	await _d_real_kill_returns()
	await _d_over_cap_toss()
	await _d_catapult_returns()
	await _d_polymorph_returns()
	await _d_bag_returns()
	await _d_dungeon_exit_returns()
	await _e_silence_keeps_item()
	await _f_undo()
	await _g_tooltip_and_art()
	await _h_two_beggars()
	await _i_animated_path_finishes()
	print("BEGGAR_STEAL_FAIL" if failed else "BEGGAR_STEAL_OK")
	quit(1 if failed else 0)


## --- helpers ---

func _check(label: String, ok: bool, why: String = "") -> void:
	if ok:
		print("  ok  %s" % label)
		return
	print("  FAIL %s%s" % [label, ("  (%s)" % why) if why != "" else ""])
	failed = true


## Stage a fight with Beggar's enter held back, so the test picks the moment.
func _stage(monsters: Array, face: String, items: Array) -> bool:
	main._beggar_hold = true
	if not lib.stage(monsters, face, items):
		_check("stage %s" % face, false, "could not stage")
		return false
	return true


## Let the held-back enter resolve. `want` forces which item he takes (-1 = random).
func _enter(want: int = -1) -> void:
	if want >= 0:
		main.set_meta("qa_beggar_uid", want)
	main._beggar_hold = false
	main._refresh()
	var stuck: String = await lib.settle()
	if stuck != "":
		_check("enter settles", false, stuck)
	if main.has_meta("qa_beggar_uid"):
		main.remove_meta("qa_beggar_uid")


func _seat() -> int:
	return lib.seat_of("beggar")


func _held(seat: int = -1) -> Dictionary:
	var i: int = seat if seat >= 0 else _seat()
	if i < 0 or i >= main.wheel.size():
		return {}
	return HOLD.item_of(main.wheel[i])


func _in_hand(uid: int) -> int:
	var n := 0
	for it in main.hotbar:
		if int(it.get("uid", -1)) == uid:
			n += 1
	return n


## How many copies of this item exist anywhere: the hand plus every wheel entry.
func _copies(uid: int) -> int:
	var n: int = _in_hand(uid)
	for m in main.wheel:
		if int(HOLD.item_of(m).get("uid", -1)) == uid:
			n += 1
	return n


## Stage Beggar facing, let him take `card_id`, return that item's uid.
func _stage_holding(card_id: String, items: Array, monsters: Array = WHEEL) -> int:
	if not _stage(monsters, "beggar", items):
		return -1
	var uid: int = lib.uid_of(card_id)
	await _enter(uid)
	if int(_held().get("uid", -1)) != uid:
		_check("setup: Beggar holds %s" % card_id, false, "holds %s" % str(_held().get("card_id", "nothing")))
		return -1
	return uid


## --- (a) the pick ---

func _a_uniform_pick() -> void:
	if not _stage(WHEEL, "beggar", ["shield", "hex", "breastplate", "echo_bell", "longbow"]):
		return
	var counts := {}
	for it in main.hotbar:
		counts[int(it.get("uid", -1))] = 0
	var draws := 5000
	for _n in draws:
		var slot: int = main._beggar_pick_slot()
		counts[int(main.hotbar[slot].get("uid", -1))] += 1
	var want: float = float(draws) / float(counts.size())
	var even := true
	for uid in counts.keys():
		if absf(float(counts[uid]) - want) > want * 0.2:
			even = false
	_check("a: every item is picked about equally (no worst-item bias)", even, str(counts.values()))
	main._beggar_hold = false
	await _enter()


func _a_steals_any_item() -> void:
	## Frozen, Curse, Keep, Echo and a loaded Bag of Holding can all be taken, whole.
	for kind in ["frozen", "curse", "keep", "echo", "bag"]:
		if not _stage(WHEEL, "beggar", ["shield", "hex", "breastplate", "echo_bell", "bag_of_holding", "longbow"]):
			return
		var id: String = {"frozen": "shield", "curse": "hex", "keep": "breastplate", "echo": "echo_bell", "bag": "bag_of_holding"}[kind]
		var it: Dictionary = main._find_item(lib.uid_of(id))
		if kind == "frozen":
			it["petrified"] = true
			it["petrify_n"] = 2
		if kind == "bag":
			main._fill_bag(it, main._make_monster("golem"))
		it["stack_probe"] = 7
		var uid: int = int(it.get("uid", -1))
		var before: Dictionary = it.duplicate(true)
		var hand_n: int = main.hotbar.size()
		await _enter(uid)
		var held: Dictionary = _held()
		var whole: bool = held.hash() == before.hash()
		_check("a: steals a %s item, whole" % kind, int(held.get("uid", -1)) == uid and whole and _in_hand(uid) == 0 and main.hotbar.size() == hand_n - 1,
			"held=%s hand=%d" % [str(held.get("card_id", "nothing")), main.hotbar.size()])
		_check("a: stolen %s item is out of the hand's lookups" % kind, main._find_item(uid).is_empty())


## --- (b) when he enters ---

func _b_waits_for_opening_hand() -> void:
	## A dungeon's starting monsters are seated while the phase is still "draft",
	## before the opening items are dealt.
	if not _stage(WHEEL, "beggar", []):
		return
	main.phase = "draft"
	main.facing_index = -1
	main._beggar_hold = false
	main._refresh()
	for _i in 20:
		await process_frame
	_check("b: no steal while the opening items are still being dealt",
		not bool(main.wheel[_seat()].get("beggar_seen", false)) and _held().is_empty() and not main._beggar_intro_running)
	main.hotbar.append(main._make_item("shield"))
	main.hotbar.append(main._make_item("longbow"))
	main.phase = "ready"
	main._await_first_spin = true
	main._refresh()
	_check("b: the first Spin waits for him", main._beggar_busy())
	var stuck: String = await lib.settle()
	_check("b: steals once the items are dealt, before the first Spin",
		stuck == "" and not _held().is_empty() and main.hotbar.size() == 1 and main._await_first_spin and not main._beggar_busy(), stuck)
	main._await_first_spin = false


func _b_empty_hand_whiffs() -> void:
	if not _stage(WHEEL, "beggar", []):
		return
	await _enter()
	_check("b: empty hand mid-dungeon is a whiff", bool(main.wheel[_seat()].get("beggar_seen", false)) and _held().is_empty())
	main.hotbar.append(main._make_item("shield"))
	main._refresh()
	await lib.settle()
	_check("b: he stays empty-handed afterwards", _held().is_empty() and main.hotbar.size() == 1)


## --- (c) paused while stolen ---

func _c_counters_pause() -> void:
	if not _stage(WHEEL, "beggar", ["toll", "toll", "hex", "hex", "shield"]):
		return
	var tolls: Array = []
	var hexes: Array = []
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "toll":
			tolls.append(it)
		elif str(it.get("card_id", "")) == "hex":
			hexes.append(it)
	if tolls.size() < 2 or hexes.size() < 2:
		_check("c: stage two Tolls and two Hexes", false)
		return
	await _enter(int(tolls[0].get("uid", -1)))
	var toll_was: int = int(tolls[0].get("toll_n", 0))
	var free_was: int = int(tolls[1].get("toll_n", 0))
	main._tick_tolls()
	main._tick_tolls()
	_check("c: a stolen Toll does not count down", int(_held().get("toll_n", -1)) == toll_was and int(tolls[1].get("toll_n", 0)) == free_was - 2,
		"held %s, in hand %s" % [str(_held().get("toll_n")), str(tolls[1].get("toll_n"))])
	## A second Beggar's worth of proof with a per-Spin counter.
	var seat: int = _seat()
	main._beggar_release_now(main.wheel[seat])
	main.wheel[seat]["beggar_seen"] = false
	main._beggar_hold = true
	await _enter(int(hexes[0].get("uid", -1)))
	var hex_was: int = int(hexes[0].get("hex_n", 0))
	var hex_free: int = int(hexes[1].get("hex_n", 0))
	main._tick_hex_countdowns()
	_check("c: a stolen Hex does not count down", int(_held().get("hex_n", -1)) == hex_was and int(hexes[1].get("hex_n", 0)) == hex_free - 1,
		"held %s, in hand %s" % [str(_held().get("hex_n")), str(hexes[1].get("hex_n"))])
	## The general Frozen rule is untouched: a Frozen item still in the hand keeps counting.
	hexes[1]["petrified"] = true
	var frozen_was: int = int(hexes[1].get("hex_n", 0))
	main._tick_hex_countdowns()
	_check("c: Frozen alone still does not pause a counter", int(hexes[1].get("hex_n", 0)) == frozen_was - 1)


## --- (d) return paths ---

func _d_defeat_returns() -> void:
	var uid: int = await _stage_holding("shield", ["shield", "longbow"])
	if uid < 0:
		return
	_held()["stack_probe"] = 9
	var seat: int = _seat()
	main.wheel[seat]["hp"] = 0
	var stuck: String = await lib.act(func() -> void: await main._on_owner_defeated(seat))
	var back: Dictionary = main._find_item(uid)
	_check("d: Defeat returns the item intact", stuck == "" and _in_hand(uid) == 1 and int(back.get("stack_probe", 0)) == 9 and _held(seat).is_empty(), stuck)
	await lib.act(func() -> void: await main._on_owner_defeated(seat))
	await lib.act(func() -> void: await main._beggar_give_back(seat))
	_check("d: a second Defeat call returns nothing more", _copies(uid) == 1 and main.hotbar.size() == 2)


func _d_real_kill_returns() -> void:
	## Boot (a Defeat item) and a plain Attack both go through the real kill.
	for killer in ["da_boot", KILL_ATTACK]:
		var uid: int = await _stage_holding("shield", ["shield", killer])
		if uid < 0:
			return
		main.hp = 6
		main.blk = 0
		lib.set_face(1, -1)
		var use_uid: int = lib.uid_of(killer)
		var stuck: String = await lib.act(func() -> void: await main._use_item(use_uid))
		var seat_now: int = _seat()
		var gone: bool = seat_now < 0 or int(main.wheel[seat_now].get("hp", 0)) <= 0
		_check("d: beating him with %s returns the stolen item" % killer, stuck == "" and gone and _in_hand(uid) == 1,
			"%s copies=%d beggar_seat=%d" % [stuck, _copies(uid), seat_now])
		_check("d: ... exactly once (%s)" % killer, _copies(uid) == 1 and _in_hand(uid) == 1)


func _d_over_cap_toss() -> void:
	var uid: int = await _stage_holding("shield", ["shield", "longbow"])
	if uid < 0:
		return
	while main.hotbar.size() < main.HAND_LIMIT:
		main.hotbar.append(main._make_item("longbow"))
	main._refresh()
	var seat: int = _seat()
	main.wheel[seat]["hp"] = 0
	var stuck: String = await lib.act(func() -> void: await main._on_owner_defeated(seat))
	_check("d: full hand: the item still returns, then one is tossed down to ten",
		stuck == "" and main.hotbar.size() == main.HAND_LIMIT and _held(seat).is_empty() and _copies(uid) <= 1, "%s hand=%d" % [stuck, main.hotbar.size()])


func _d_catapult_returns() -> void:
	var uid: int = await _stage_holding("shield", ["shield", "longbow"])
	if uid < 0:
		return
	var seat: int = _seat()
	main.in_delve = true
	var deck_n: int = main.delve_deck.size()
	## Catapult leaves the wheel "busy" for the Spin that follows it in a real run.
	var done: bool = await lib.run(func() -> void: await main._apply_catapult(), 30.0)
	var stuck: String = "" if done else "catapult never finished"
	main._walker_busy = false
	main.in_delve = false
	var top: Variant = main.delve_deck[main.delve_deck.size() - 1] if main.delve_deck.size() > deck_n else {}
	var clean: bool = typeof(top) == TYPE_DICTIONARY and str(top.get("id", "")) == "beggar" and not top.has(HOLD.KEY)
	_check("d: Catapult returns the item and Beggar goes to the deck empty-handed",
		stuck == "" and _in_hand(uid) == 1 and _copies(uid) == 1 and clean and str(main.wheel[seat].get("kind", "")) == "empty", stuck)
	main.delve_deck.clear()
	main._spin_after_holes = false


func _d_polymorph_returns() -> void:
	var uid: int = await _stage_holding("shield", ["shield", "longbow", "polymorph"])
	if uid < 0:
		return
	var seat: int = _seat()
	var poly: Dictionary = main._find_item(lib.uid_of("polymorph"))
	var src: int = lib.seat_of("golem")
	var stuck: String = await lib.act(func() -> void: await main._apply_polymorph(src, poly))
	_check("d: Polymorph returns the item",
		stuck == "" and _in_hand(uid) == 1 and _copies(uid) == 1 and str(main.wheel[seat].get("card_id", "")) == "golem" and not main.wheel[seat].has(HOLD.KEY), stuck)


func _d_bag_returns() -> void:
	var uid: int = await _stage_holding("shield", ["shield", "longbow", "bag_of_holding"])
	if uid < 0:
		return
	var bag_uid: int = lib.uid_of("bag_of_holding")
	main.hp = 6
	var bag: Dictionary = main._find_item(bag_uid)
	var stuck: String = await lib.act(func() -> void: await main._use_bag_hold(bag))
	bag = main._find_item(bag_uid)
	var inside: Variant = bag.get("bagged", {})
	var bagged_ok: bool = typeof(inside) == TYPE_DICTIONARY and str(inside.get("card_id", "")) == "beggar" and not inside.has(HOLD.KEY) and not bool(inside.get("beggar_seen", true))
	_check("d: Bag of Holding returns the item; the bagged Beggar holds nothing",
		stuck == "" and _in_hand(uid) == 1 and _copies(uid) == 1 and bagged_ok, "%s bagged=%s" % [stuck, str(inside.get("card_id", "?")) if typeof(inside) == TYPE_DICTIONARY else "?"])


func _d_dungeon_exit_returns() -> void:
	var uid: int = await _stage_holding("shield", ["shield", "longbow"])
	if uid < 0:
		return
	var n: int = main._beggar_return_all()
	_check("d: leaving the dungeon returns the item", n == 1 and _in_hand(uid) == 1 and _copies(uid) == 1 and main._beggar_return_all() == 0)
	uid = await _stage_holding("shield", ["shield", "longbow"])
	if uid < 0:
		return
	main._soup_take_hand()
	_check("d: the soup takes the held item with the rest of the hand", _copies(uid) == 0 and _held().is_empty() and main.hotbar.is_empty())


## --- (e) Silence ---

func _e_silence_keeps_item() -> void:
	var uid: int = await _stage_holding("shield", ["shield", "longbow"])
	if uid < 0:
		return
	var seat: int = _seat()
	main._apply_bola_silence(main.wheel[seat])
	main._refresh()
	await lib.settle()
	_check("e: Silence does not return an item he already holds",
		main._is_silenced(main.wheel[seat]) and int(_held(seat).get("uid", -1)) == uid and _in_hand(uid) == 0)
	main.wheel[seat]["hp"] = 0
	await lib.act(func() -> void: await main._on_owner_defeated(seat))
	_check("e: defeating the Silenced Beggar still returns it", _in_hand(uid) == 1 and _copies(uid) == 1)
	## A Beggar who is Silenced before his enter resolves does not steal.
	if not _stage(WHEEL, "beggar", ["shield", "longbow"]):
		return
	main._mark_silenced(main.wheel[_seat()], true)
	await _enter()
	_check("e: a Silenced Beggar does not steal on enter", _held().is_empty() and main.hotbar.size() == 2)


## --- (f) Undo ---

func _f_undo() -> void:
	if not _stage(WHEEL, "beggar", ["shield", "longbow"]):
		return
	var uid: int = lib.uid_of("shield")
	var before_steal: Dictionary = main._capture_run()
	await _enter(uid)
	var after_steal: Dictionary = main._capture_run()
	## Hold his enter back while the board is rewound, so each state can be read as restored.
	main._beggar_hold = true
	main._restore_run(before_steal)
	main._beggar_hold = true
	_check("f: Undo to before the steal: item in hand, Beggar empty-handed",
		_in_hand(uid) == 1 and _held().is_empty() and _copies(uid) == 1, "hand=%d held=%s" % [_in_hand(uid), str(_held().get("card_id", "nothing"))])
	main._restore_run(after_steal)
	main._beggar_hold = true
	_check("f: Undo to after the steal: Beggar holds it, hand does not",
		_in_hand(uid) == 0 and int(_held().get("uid", -1)) == uid and _copies(uid) == 1)
	## The snapshot is a deep copy: changing the live item must not reach it.
	_held()["stack_probe"] = 3
	main._restore_run(after_steal)
	main._beggar_hold = true
	_check("f: the Undo snapshot is its own copy", not _held().has("stack_probe"))
	var seat: int = _seat()
	var before_return: Dictionary = main._capture_run()
	main.wheel[seat]["hp"] = 0
	await lib.act(func() -> void: await main._on_owner_defeated(seat))
	var after_return: Dictionary = main._capture_run()
	main._restore_run(before_return)
	main._beggar_hold = true
	_check("f: Undo to before the return: Beggar holds it again, no copy in hand",
		_in_hand(uid) == 0 and int(_held().get("uid", -1)) == uid and _copies(uid) == 1)
	main._restore_run(after_return)
	main._beggar_hold = true
	_check("f: Undo to after the return: exactly one, in hand", _in_hand(uid) == 1 and _copies(uid) == 1 and _held().is_empty())
	main._beggar_hold = false


## --- (g) what the player sees ---

func _g_tooltip_and_art() -> void:
	var uid: int = await _stage_holding("shield", ["shield", "longbow"])
	if uid < 0:
		return
	var seat: int = _seat()
	var s: Dictionary = main.wheel[seat]
	var item_name: String = str(_held().get("name", "?"))
	var want: String = "Holding: %s" % item_name
	_check("g: card text is the new ability", str(s.get("ability", "")) == "When I enter, I steal one of your items until you defeat me.", str(s.get("ability", "")))
	_check("g: state line names the held item", "holding" in STATES.keys_for(s) and want in STATES.holding_line(s))
	var rule: Dictionary = main._monster_rule(s)
	_check("g: hover and callout plate text says \"%s\"" % want, want in str(rule.get("speech", "")), str(rule.get("speech", "")))
	_check("g: the plate shows the item's icon", "[img=" in str(rule.get("speech", "")))
	main._hover_slice = seat
	main._fill_inspect_from_slice(seat)
	var shown: Dictionary = main.fly_tip.last_shown if main.fly_tip != null else {}
	_check("g: hover tooltip on the wheel says it", want in str(shown.get("body", "")), str(shown.get("body", "")))
	main._hover_slice = -1
	## Wheel seat: the held item's picture and where it is drawn.
	var wv = main.wheel_view
	_check("g: wheel seat reads the held item", HOLD.holding(wv.slices[seat]) and wv._held_item_tex(HOLD.item_of(wv.slices[seat])) != null)
	var frame := Rect2(100, 100, 96, 96)
	var r0: Rect2 = HOLD.held_rect(frame, 0)
	var r2: Rect2 = HOLD.held_rect(frame, 2)
	var side_px: float = r0.size.x / (frame.size.x / HOLD.SPRITE_PX)
	_check("g: held item is 14-16px in sprite space, inside the sprite", side_px >= 14.0 and side_px <= 16.0 and frame.encloses(r0))
	_check("g: hand anchor follows the idle bob (f2 one pixel up)", is_equal_approx(r2.position.y, r0.position.y - frame.size.y / HOLD.SPRITE_PX) and HOLD.HAND_ANCHORS.size() == 4)
	_check("g: mirrored anchor stays on the sprite", frame.encloses(HOLD.held_rect(frame, 1, true)))
	## Held-item pose frames: used when on disk, idle frames until then.
	var art = main.art
	var hold_frames: Array = art.monster_hold_frames("beggar")
	var on_disk: bool = ResourceLoader.exists(HOLD.HOLD_FRAME_PATH % ["beggar", 0])
	var wheel_tex: Texture2D = wv._wheel_tex(seat)
	if on_disk:
		_check("g: held-item pose frames load (4)", hold_frames.size() == HOLD.HOLD_FRAME_COUNT and wheel_tex in hold_frames)
	else:
		var idle: Array = wv.tex_wheel_frames.get("beggar", [])
		_check("g: no pose frames yet: falls back to the idle frames", hold_frames.is_empty() and wheel_tex != null and wheel_tex in idle
			and art.monster_portrait_frames("beggar", true).size() == idle.size())
	## Fight portrait (callout): same item, same anchor.
	main._sync_beggar_stage()
	var stage = main.combat_stage
	stage._place_sprite()
	var at: Rect2 = stage.held_item_rect()
	_check("g: fight portrait shows the held item at his hands", stage.held_item() != null and at.size.x >= 1.0
		and Rect2(Vector2.ZERO, stage.size).grow(8.0).encloses(at),
		"rect %s held=%s mode=%s origin=%s card=%s facing=%d seat=%d" % [str(at), str(stage.held_item()), str(stage._mode), str(stage._idle_origin), str(stage.card_id), main.facing_index, seat])
	main.wheel[seat]["hp"] = 0
	await lib.act(func() -> void: await main._on_owner_defeated(seat))
	main._sync_beggar_stage()
	_check("g: nothing is drawn once the item is back", stage.held_item() == null and not ("Holding" in str(main._monster_rule(main.wheel[seat]).get("speech", ""))))
	## The old mark is gone from the hotbar card and the keyword list.
	var card: Control = main._hotbar_card_by_uid(uid)
	_check("g: old hotbar mark badge is gone", card == null or (not card.has_method("set_beggar_mark") and not card.has_method("play_beggar_pick")))
	_check("g: old Beggar keyword is gone", not ("beggar" in KEYWORDS.ids()))


## --- (h) several Beggars ---

func _h_two_beggars() -> void:
	if not _stage(["beggar", "beggar", "golem", "wizard", "golem", "wizard"], "beggar", ["shield"]):
		return
	var uid: int = lib.uid_of("shield")
	await _enter()
	var holders := 0
	for m in main.wheel:
		if HOLD.holding(m):
			holders += 1
	_check("h: two Beggars, one item: one steals it, the other whiffs (never from each other)", holders == 1 and _copies(uid) == 1 and main.hotbar.is_empty())


## --- (i) the walk, the snatch and the flight home, with animations on ---

func _i_animated_path_finishes() -> void:
	if not _stage(WHEEL, "beggar", ["shield", "longbow"]):
		return
	var uid: int = lib.uid_of("shield")
	main.wheel_view.set_meta("qa_instant", false)
	main.set_meta("qa_beggar_uid", uid)
	main._beggar_hold = false
	main._refresh()
	var stuck: String = await lib.settle(60.0)
	_check("i: animated steal finishes headless", stuck == "" and int(_held().get("uid", -1)) == uid and not main._walker_busy, stuck)
	var seat: int = _seat()
	main.wheel[seat]["hp"] = 0
	stuck = await lib.act(func() -> void: await main._on_owner_defeated(seat), 60.0)
	_check("i: animated return finishes headless", stuck == "" and _in_hand(uid) == 1 and _copies(uid) == 1, stuck)
	main.wheel_view.set_meta("qa_instant", true)
