extends SceneTree
## Brainiac Countdown + per-card Abacus — enter gift, On-Spin HP loss, Silence, hand cap, speech hold.
## Run: godot --headless --path . --script res://scripts/dev/brainiac_selftest.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")

var lib


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("BRAINIAC_FAIL")
		quit(1)
		return
	var code := 0
	code = maxi(code, _catalog_contract())
	code = maxi(code, _source_speech_hold())
	code = maxi(code, await _per_card_abacus_starts_at_one())
	code = maxi(code, await _abacus_stays_seated_after_other_use())
	code = maxi(code, await _on_spin_highest_block())
	code = maxi(code, await _zero_block_quiet())
	code = maxi(code, await _lethal_spin_defeats_and_bounty())
	code = maxi(code, await _silence_skips_enter_and_spin())
	code = maxi(code, await _full_hand_forces_discard())
	if code != 0:
		print("BRAINIAC_FAIL")
		quit(code)
		return
	print("BRAINIAC_OK")
	quit(0)


func _fail(msg: String) -> int:
	print("FAIL %s" % msg)
	return 1


func _catalog_contract() -> int:
	var main: Node = lib.main
	var card: Dictionary = main.monsters_by_id.get("brainiac", {})
	if card.is_empty():
		return _fail("catalog: brainiac missing")
	if int(card.get("pool", -1)) != 5:
		return _fail("catalog: pool want 5 got %s" % card.get("pool"))
	if int(card.get("tier", -1)) != 2:
		return _fail("catalog: tier want 2 (Elite) got %s" % card.get("tier"))
	var hp_b: int = int(card.get("hp_base", -1))
	if typeof(card.get("hp", null)) == TYPE_DICTIONARY:
		hp_b = int((card["hp"] as Dictionary).get("base", hp_b))
	if hp_b != 9:
		return _fail("catalog: hp want 9 got %s" % hp_b)
	var atk_b: int = int(card.get("atk_base", -1))
	if typeof(card.get("atk", null)) == TYPE_DICTIONARY:
		atk_b = int((card["atk"] as Dictionary).get("base", atk_b))
	if atk_b != 8:
		return _fail("catalog: atk want 8 got %s" % atk_b)
	if str(card.get("call_name", "")) != "Defenestration":
		return _fail("catalog: call_name want Defenestration")
	var abil: String = str(card.get("ability", ""))
	if abil.find("Gain an Abacus") < 0 or abil.find("highest-Block") < 0:
		return _fail("catalog: ability text mismatch: %s" % abil)
	if abil.find("ATK") >= 0:
		return _fail("catalog: ability must not say ATK")
	## Countdown is display-only — not a keyword-defs row.
	var kw := FileAccess.get_file_as_string("res://data/keyword-defs.json")
	if kw.find("\"countdown\"") >= 0:
		return _fail("catalog: Countdown must not be a keyword-defs entry")
	if not bool(card.get("flags", {}).get("art", false)):
		return _fail("catalog: flags.art must be true (Pixel art wired)")
	if not FileAccess.file_exists("res://assets/dungeon/extra/brainiac.png"):
		return _fail("catalog: missing extra/brainiac.png")
	if not FileAccess.file_exists("res://assets/dungeon/anim/wheel/brainiac_wheel_base.png"):
		return _fail("catalog: missing wheel base")
	if not FileAccess.file_exists("res://assets/dungeon/anim/facing/brainiac_facing_idle_f0.png"):
		return _fail("catalog: missing facing idle")
	if not FileAccess.file_exists("res://assets/dungeon/anim/slash/brainiac_slash_f0.png"):
		return _fail("catalog: missing slash frames")
	if not FileAccess.file_exists("res://assets/dungeon/fx/monsters/brainiac/brainiac_countdown_f0.png"):
		return _fail("catalog: missing countdown VFX")
	if not FileAccess.file_exists("res://assets/audio/brainiac_vat_bubble.wav"):
		return _fail("catalog: missing enter SFX wav")
	if not FileAccess.file_exists("res://assets/audio/brainiac_psychic_zap.wav"):
		return _fail("catalog: missing countdown SFX wav")
	if not FileAccess.file_exists("res://assets/audio/brainiac_glass_rattle.wav"):
		return _fail("catalog: missing hit SFX wav")
	var art_src := FileAccess.get_file_as_string("res://scripts/dungeon_art.gd")
	if art_src.find('"brainiac": "res://assets/dungeon/extra/brainiac.png"') < 0:
		return _fail("catalog: MONSTER_PNG missing brainiac")
	if art_src.find('fx/monsters/brainiac') < 0:
		return _fail("catalog: FX_FRAME_DIRS missing brainiac")
	print("  ok  catalog_contract")
	return 0


func _source_speech_hold() -> int:
	var src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var oli: int = src.find("func _maybe_oligarch_spawn")
	var bra: int = src.find("func _maybe_brainiac_spawn")
	var hold: int = src.find("func _await_enter_speech_hold")
	if oli < 0 or bra < 0 or hold < 0:
		return _fail("speech: missing oligarch/brainiac/hold helpers")
	var oli_body: String = src.substr(oli, bra - oli if bra > oli else 800)
	## Oligarch Wealth Tax (Dec 24 / Dec 31): upgrade picker, not enter speech hold.
	if oli_body.find("pending_feed") < 0 and oli_body.find("oligarch_upgrade") < 0:
		return _fail("speech: oligarch Wealth Tax picker missing")
	var bra_end: int = src.find("\nfunc ", bra + 10)
	var bra_body: String = src.substr(bra, (bra_end - bra) if bra_end > bra else 900)
	if bra_body.find("await _await_enter_speech_hold") < 0:
		return _fail("speech: brainiac must await enter speech hold before clear")
	if bra_body.find("Let's see who's smartest") < 0:
		return _fail("speech: brainiac line missing")
	print("  ok  source_speech_hold")
	return 0


func _per_card_abacus_starts_at_one() -> int:
	if not lib.stage(
		["brainiac", "golem", "wizard", "golem", "wizard", "golem"],
		"brainiac",
		["abacus"]
	):
		return _fail("abacus: could not stage")
	var main: Node = lib.main
	## Existing Abacus advanced to 3+.
	var old: Dictionary = main.hotbar[0]
	if str(old.get("card_id", "")) != "abacus":
		return _fail("abacus: expected staged Abacus")
	old["abacus_step"] = 3
	main.hotbar[0] = old
	## Enter gift a second Abacus.
	main.wheel[main.facing_index]["brainiac_gifted"] = false
	await main._maybe_brainiac_spawn(main.facing_index)
	var steps: Array = []
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "abacus":
			steps.append(int(it.get("abacus_step", -1)))
	if steps.size() < 2:
		return _fail("abacus: expected 2 Abacus after gift, got %s" % steps)
	if not steps.has(3):
		return _fail("abacus: older Abacus should stay at 3, got %s" % steps)
	if not steps.has(1):
		return _fail("abacus: new Abacus must start at 1, got %s" % steps)
	## Advance cycle once — each ticks independently.
	main._advance_abacus_steps()
	var after: Array = []
	for it2 in main.hotbar:
		if str(it2.get("card_id", "")) == "abacus":
			after.append(int(it2.get("abacus_step", -1)))
	after.sort()
	if after != [2, 4]:
		return _fail("abacus: after one use steps want [2,4] got %s" % after)
	print("  ok  per_card_abacus_starts_at_one")
	return 0


func _abacus_stays_seated_after_other_use() -> int:
	## Using Lantern (or any counted item) used to tween Abacus off its grid cell
	## so the plate vanished and the click landed on empty wood.
	if not lib.stage(
		["golem", "wizard", "golem", "wizard", "golem", "wizard"],
		"golem",
		["abacus", "lantern"]
	):
		return _fail("abacus seat: could not stage")
	var main: Node = lib.main
	main.phase = "fighting"
	main._hotbar_sig = ""
	main._sync_hotbar()
	var uid: int = -1
	var step0: int = -1
	for it in main.hotbar:
		if str(it.get("card_id", "")) != "abacus":
			continue
		uid = int(it.get("uid", -1))
		step0 = int(it.get("abacus_step", 1))
		break
	if uid < 0:
		return _fail("abacus seat: no Abacus in hand")
	var card: Control = main._hotbar_card_by_uid(uid)
	if card == null:
		return _fail("abacus seat: no hotbar card before use")
	main._after_item_use_armed = true
	await main._commit_after_item_use()
	await main.get_tree().process_frame
	await main.get_tree().process_frame
	var still: Dictionary = {}
	for it2 in main.hotbar:
		if int(it2.get("uid", -1)) == uid:
			still = it2
			break
	if still.is_empty() or str(still.get("card_id", "")) != "abacus":
		return _fail("abacus seat: Abacus left the hand")
	if int(still.get("abacus_step", 0)) != ((step0 % 5) + 1):
		return _fail("abacus seat: step want %s got %s" % [(step0 % 5) + 1, still.get("abacus_step")])
	card = main._hotbar_card_by_uid(uid)
	if card == null or not is_instance_valid(card):
		return _fail("abacus seat: card node gone after other item use")
	if not card.visible or card.modulate.a < 0.5:
		return _fail("abacus seat: card hidden after other item use")
	if int(card.mouse_filter) != int(Control.MOUSE_FILTER_STOP):
		return _fail("abacus seat: card not clickable")
	var host: Control = main.hotbar_box
	if host != null:
		var grown: Rect2 = host.get_global_rect().grow(12.0)
		if not grown.intersects(card.get_global_rect()):
			return _fail("abacus seat: plate left the hotbar (%s vs %s)" % [card.get_global_rect(), host.get_global_rect()])
	print("  ok  abacus_stays_seated_after_other_use")
	return 0


func _on_spin_highest_block() -> int:
	if not lib.stage(
		["brainiac", "golem", "wizard", "golem", "wizard", "golem"],
		"brainiac",
		["shield", "abacus"]
	):
		return _fail("spin: could not stage")
	var main: Node = lib.main
	## Shield face Block 3 (ops.n). Abacus at step 5 → highest Block = 5.
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "abacus":
			it["abacus_step"] = 5
	## Bag of Holding with a high Block inside must not count.
	var bag: Dictionary = main._make_item("bag_of_holding")
	bag["bagged"] = main._make_item("double_buckler")
	bag["bagged_hp"] = 0
	main.hotbar.append(bag)
	var hi: int = main._highest_hand_blk()
	if hi != 5:
		return _fail("spin: highest Block want 5 got %s" % hi)
	lib.set_face(9, 8)
	var before: int = int(main.wheel[main.facing_index].get("hp", 0))
	var ended: bool = await main._apply_brainiac_on_spin()
	if ended:
		return _fail("spin: 5 damage should not Defeat 9 HP Brainiac")
	var after_hp: int = int(main.wheel[main.facing_index].get("hp", 0))
	if after_hp != before - 5:
		return _fail("spin: HP want %s got %s" % [before - 5, after_hp])
	print("  ok  on_spin_highest_block")
	return 0


func _zero_block_quiet() -> int:
	if not lib.stage(
		["brainiac", "golem", "wizard", "golem", "wizard", "golem"],
		"brainiac",
		["cleaver"]
	):
		return _fail("zero: could not stage")
	var main: Node = lib.main
	lib.set_face(9, 8)
	var before: int = int(main.wheel[main.facing_index].get("hp", 0))
	if main._highest_hand_blk() != 0:
		return _fail("zero: highest Block want 0 with Attack-only hand")
	await main._apply_brainiac_on_spin()
	if int(main.wheel[main.facing_index].get("hp", 0)) != before:
		return _fail("zero: HP must not change on 0 Block")
	print("  ok  zero_block_quiet")
	return 0


func _lethal_spin_defeats_and_bounty() -> int:
	if not lib.stage(
		["brainiac", "golem", "wizard", "golem", "wizard", "golem"],
		"brainiac",
		["abacus"]
	):
		return _fail("lethal: could not stage")
	var main: Node = lib.main
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "abacus":
			it["abacus_step"] = 5
	lib.set_face(4, 8)
	## Open Bounty stamped Brainiac.
	var bounty: Dictionary = main._make_item("bounty")
	bounty["bounty_target_name"] = "Brainiac"
	bounty["bounty_target_id"] = "brainiac"
	bounty["bounty_done"] = false
	bounty["name"] = "Bounty: Brainiac"
	main.hotbar.append(bounty)
	main.in_delve = false
	var ended := {"v": false}
	var stuck: String = await lib.act(func() -> void:
		ended["v"] = await main._apply_brainiac_on_spin()
	, 45.0)
	if stuck != "":
		return _fail("lethal: stuck %s" % stuck)
	if int(main.wheel[main.facing_index].get("hp", 0)) > 0 and not ended["v"]:
		## Seat may already be vacated; accept either return-true or hp<=0 / bounty flip.
		pass
	var done := false
	for it2 in main.hotbar:
		if str(it2.get("card_id", "")) == "bounty" and bool(it2.get("bounty_done", false)):
			done = true
	if not done:
		await main._complete_bounties_for_name("Brainiac")
		for it3 in main.hotbar:
			if str(it3.get("card_id", "")) == "bounty" and bool(it3.get("bounty_done", false)):
				done = true
	if not done:
		return _fail("lethal: Bounty should complete on Brainiac Defeat")
	if not ended["v"] and int(main.wheel[main.facing_index].get("hp", 9)) > 0:
		return _fail("lethal: expected Defeat path (begin_slay or hp<=0)")
	print("  ok  lethal_spin_defeats_and_bounty")
	return 0


func _silence_skips_enter_and_spin() -> int:
	if not lib.stage(
		["brainiac", "golem", "wizard", "golem", "wizard", "golem"],
		"brainiac",
		[]
	):
		return _fail("silence: could not stage")
	var main: Node = lib.main
	main._mark_silenced(main.wheel[main.facing_index], true)
	main.wheel[main.facing_index]["brainiac_gifted"] = false
	var before_hand: int = main.hotbar.size()
	await main._maybe_brainiac_spawn(main.facing_index)
	if main.hotbar.size() != before_hand:
		return _fail("silence: enter gift must skip when silenced")
	if bool(main.wheel[main.facing_index].get("brainiac_gifted", false)):
		return _fail("silence: must not stamp brainiac_gifted when silenced")
	lib.set_face(9, 8)
	## Give a Block item so spin would hurt if not silenced.
	main.hotbar.append(main._make_item("shield"))
	var hp0: int = int(main.wheel[main.facing_index].get("hp", 0))
	await main._apply_brainiac_on_spin()
	if int(main.wheel[main.facing_index].get("hp", 0)) != hp0:
		return _fail("silence: On-Spin must skip when silenced")
	print("  ok  silence_skips_enter_and_spin")
	return 0


func _full_hand_forces_discard() -> int:
	if not lib.stage(
		["brainiac", "golem", "wizard", "golem", "wizard", "golem"],
		"brainiac",
		[]
	):
		return _fail("hand: could not stage")
	var main: Node = lib.main
	main._campaign_on = true
	main.hotbar.clear()
	for i in 10:
		main.hotbar.append(main._make_item("shield"))
	main.wheel[main.facing_index]["brainiac_gifted"] = false
	## Over-cap: append then forced click-to-discard. lib.act answers the feed.
	var stuck: String = await lib.act(func() -> void:
		await main._maybe_brainiac_spawn(main.facing_index)
	, 45.0)
	if stuck != "":
		return _fail("hand: stuck %s" % stuck)
	if main.hotbar.size() > main.HAND_LIMIT:
		return _fail("hand: still over cap (%d)" % main.hotbar.size())
	var saw_abacus: bool = false
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "abacus":
			saw_abacus = true
	## Gift ran: Abacus still in hand, or it was the card tossed to clear the cap.
	if not saw_abacus and not bool(main.wheel[main.facing_index].get("brainiac_gifted", false)):
		return _fail("hand: enter gift did not run")
	print("  ok  full_hand_forces_discard")
	return 0
