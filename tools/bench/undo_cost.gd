extends SceneTree
## Times one Undo snapshot and each of its parts. Not a test; prints numbers.
## Run with the save redirected (see AGENTS.md):
##   godot --headless --path . --script res://tools/bench/undo_cost.gd
const LIB := preload("res://scripts/dev/every_card_lib.gd")
func _init() -> void:
	call_deferred("_run")
func _t(label: String, f: Callable, n: int = 200) -> void:
	var t0 := Time.get_ticks_usec()
	for i in n:
		f.call()
	print("%-14s %.3f ms each" % [label, float(Time.get_ticks_usec() - t0) / 1000.0 / n])
func _run() -> void:
	var lib = LIB.new()
	if not await lib.boot(self):
		quit(1); return
	var m: Node = lib.main
	m._playtest_middle()
	for i in 60:
		await process_frame
	await lib.stage(["dragon", "goblin", "ogre", "wizard", "dire_wolf", "bandit"], "dragon", ["shield", "double_axe", "medallion", "arrow_head", "da_boot", "throwing_knife", "helmet", "cleaver", "blood_pact", "grimoire"])
	print("sizes: wheel=%d hotbar=%d item_pool=%d monster_pool=%d delve_deck=%d outing_keys=%d" % [m.wheel.size(), m.hotbar.size(), m.item_pool.size(), m.monster_pool.size(), m.delve_deck.size(), m._outing.size()])
	print("bytes: item_pool=%d monster_pool=%d wheel=%d hotbar=%d outing=%d deck=%d" % [var_to_bytes(m.item_pool).size(), var_to_bytes(m.monster_pool).size(), var_to_bytes(m.wheel).size(), var_to_bytes(m.hotbar).size(), var_to_bytes(m._outing).size(), var_to_bytes(m.delve_deck).size()])
	_t("capture_run", func(): m._capture_run())
	_t("wheel", func(): m.wheel.duplicate(true))
	_t("hotbar", func(): m.hotbar.duplicate(true))
	_t("item_pool", func(): m.item_pool.duplicate(true))
	_t("monster_pool", func(): m.monster_pool.duplicate(true))
	_t("delve_deck", func(): m.delve_deck.duplicate(true))
	_t("outing", func(): m._outing.duplicate(true))
	var a = m.item_pool.duplicate(true)
	_t("pool == copy", func(): return a == m.item_pool)
	_t("pool hash", func(): return m.item_pool.hash())
	print("UNDO_COST_DONE")
	quit(0)
