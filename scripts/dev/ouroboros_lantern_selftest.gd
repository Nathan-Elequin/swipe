extends SceneTree
## Grandpa's Lantern can never become Infinite, and Ouroboros Band never targets it.
## Run: godot --headless --path . --script res://scripts/dev/ouroboros_lantern_selftest.gd
## Expect: OURO_LANTERN_OK
const LIB := preload("res://scripts/dev/every_card_lib.gd")
var lib
var bad := false

func _find(id: String) -> Dictionary:
	for it in lib.main.hotbar:
		if str(it.get("card_id", "")) == id:
			return it
	return {}

func _expect(tag: String, ok: bool) -> void:
	print("  ok   " if ok else "  FAIL ", tag)
	if not ok:
		bad = true

func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("OURO_LANTERN_FAIL")
		quit(1)
		return
	var main: Node = lib.main
	# Lantern is the only other item
	lib.stage(["goblin", "golem", "wizard", "golem", "wizard", "golem"], "goblin", ["ouroboros_band", "tithe_lantern"])
	var band: Dictionary = _find("ouroboros_band")
	var pool: Array = main._ouroboros_eligible_uids(int(band.get("uid", -1)), "")
	_expect("Lantern alone is not eligible", pool.is_empty())
	await lib.act(func() -> void: await main._apply_ouroboros_on_spin())
	var lan: Dictionary = _find("tithe_lantern")
	_expect("Band spin leaves Lantern not Infinite", not lan.is_empty() and not bool(lan.get("infinite", false)))
	# Lantern plus another item: other item gets Infinite
	var hits := 0
	for k in 6:
		lib.stage(["goblin", "golem", "wizard", "golem", "wizard", "golem"], "goblin", ["ouroboros_band", "tithe_lantern", "cleaver"])
		await lib.act(func() -> void: await main._apply_ouroboros_on_spin())
		lan = _find("tithe_lantern")
		if bool(lan.get("infinite", false)):
			hits += 1
	_expect("Lantern never chosen over 6 spins (hits=%d)" % hits, hits == 0)
	_expect("Cleaver got Infinite", bool(_find("cleaver").get("infinite", false)))
	# Saved mark cleared
	lib.stage(["goblin", "golem", "wizard", "golem", "wizard", "golem"], "goblin", ["tithe_lantern", "cleaver"])
	lan = _find("tithe_lantern")
	lan["infinite"] = true
	lan["infinite_band_uid"] = 4242
	_expect("marked Lantern does not count as Infinite", not main._item_is_infinite(lan))
	for i in 5:
		await process_frame
	lan = _find("tithe_lantern")
	_expect("saved Infinite mark cleared from Lantern", not bool(lan.get("infinite", false)) and int(lan.get("infinite_band_uid", -1)) < 0)
	# Copy path
	var before: int = main.hotbar.size()
	var src: Dictionary = lan.duplicate(true)
	src["infinite"] = true
	src["infinite_band_uid"] = 4242
	main._ouroboros_mint_infinite_copy(src)
	_expect("no Infinite Lantern copy minted", main.hotbar.size() == before)
	print("OURO_LANTERN_FAIL" if bad else "OURO_LANTERN_OK")
	quit(1 if bad else 0)
