extends SceneTree
## Ouroboros Band discards itself whenever the hand reaches 10, however the item arrived.
## Run: godot --headless --path . --script res://scripts/dev/ouroboros_full_hand_selftest.gd
## Expect: OURO_FULL_HAND_OK
const LIB := preload("res://scripts/dev/every_card_lib.gd")
var lib
var bad := false
const NINE := ["ouroboros_band", "cleaver", "grimoire", "spiked_shield", "bola", "sai", "longbow", "tesla_coil", "polymorph"]

func _count(id: String) -> int:
	var n := 0
	for it in lib.main.hotbar:
		if str(it.get("card_id", "")) == id:
			n += 1
	return n

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _expect(tag: String, ok: bool) -> void:
	print("  ok   " if ok else "  FAIL ", tag, " hand=", lib.main.hotbar.size(), " band=", _count("ouroboros_band"))
	if not ok:
		bad = true

func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("OURO_FULL_HAND_FAIL")
		quit(1)
		return
	var main: Node = lib.main
	lib.stage(["goblin", "golem", "wizard", "golem", "wizard", "golem"], "goblin", NINE)
	var band_uid: int = lib.uid_of("ouroboros_band")
	for it in main.hotbar:
		if str(it.get("card_id", "")) == "cleaver":
			it["infinite"] = true
			it["infinite_band_uid"] = band_uid
	await lib.act(func() -> void: await main._try_gain_item("hex"))
	await _frames(10)
	var inf := 0
	for it in main.hotbar:
		if bool(it.get("infinite", false)):
			inf += 1
	_expect("normal gain to 10 discards Band", _count("ouroboros_band") == 0 and _count("hex") == 1)
	_expect("Infinite marks cleared", inf == 0)

	lib.stage(["goblin", "golem", "wizard", "golem", "wizard", "golem"], "goblin", NINE)
	await lib.act(func() -> void: await main._delve_commit_item(main._make_item("hex"), false), 40.0)
	await _frames(10)
	_expect("defeat loot to 10 discards Band", _count("ouroboros_band") == 0 and _count("hex") == 1)

	lib.stage(["goblin", "golem", "wizard", "golem", "wizard", "golem"], "goblin", NINE)
	await lib.act(func() -> void: await main._try_gain_prepared_item(main._make_item("hex")))
	await _frames(10)
	_expect("prepared gain to 10 discards Band", _count("ouroboros_band") == 0)

	lib.stage(["gelatinous_cube", "golem", "wizard", "golem", "wizard", "golem"], "golem", NINE)
	var seat: int = lib.seat_of("gelatinous_cube")
	main.wheel[seat]["cube_entered"] = false
	await lib.act(func() -> void: await main._maybe_cube_enter_become_item(seat), 40.0)
	await _frames(10)
	_expect("Cube entering to 10 discards Band", _count("ouroboros_band") == 0 and _count("gelatinous_cube_curse") == 1)

	lib.stage(["goblin", "golem", "wizard", "golem", "wizard", "golem"], "goblin", NINE.slice(0, 8))
	await lib.act(func() -> void: await main._try_gain_item("hex"))
	await _frames(10)
	_expect("gain to 9 keeps Band", _count("ouroboros_band") == 1 and main.hotbar.size() == 9)
	print("OURO_FULL_HAND_FAIL" if bad else "OURO_FULL_HAND_OK")
	quit(1 if bad else 0)
