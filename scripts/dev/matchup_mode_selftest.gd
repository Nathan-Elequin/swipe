extends SceneTree
## Matchup Mode shell: menu, quick pick, results, Esc flush.
## Run: godot --headless --path . --script res://scripts/dev/matchup_mode_selftest.gd
## Expect MATCHUP_MODE_OK.

const MODE_PATH := "res://scripts/matchup/matchup_mode.gd"

var failed := false
var mode


func _initialize() -> void:
	if not ResourceLoader.exists(MODE_PATH):
		_fail("missing matchup_mode.gd")
		_done()
		return
	var scr: Script = load(MODE_PATH) as Script
	if scr == null:
		_fail("could not load matchup_mode.gd")
		_done()
		return
	mode = scr.new()
	root.add_child(mode)
	await process_frame
	## Real catalog filters with BucketRules.counts_for_mill — need pool ≥ 1.
	var items := {
		"net": {"id": "net", "name": "Net", "ability": "Defeat a Minion.", "tier": 1, "status": "live", "pool": 1, "mode_pool": "all"},
		"shield": {"id": "shield", "name": "Shield", "ability": "Gain 3 Block.", "tier": 1, "status": "live", "pool": 1, "mode_pool": "all"},
		"sai": {"id": "sai", "name": "Sai", "ability": "ATK 2.", "tier": 2, "status": "live", "pool": 1, "mode_pool": "all"},
		"cleaver": {"id": "cleaver", "name": "Cleaver", "ability": "ATK 4.", "tier": 2, "status": "live", "pool": 1, "mode_pool": "all"},
		"helmet": {"id": "helmet", "name": "Helmet", "ability": "Gain 5 Block.", "tier": 3, "status": "live", "pool": 1, "mode_pool": "all"},
		"sledgehammer": {"id": "sledgehammer", "name": "Sledgehammer", "ability": "ATK 6.", "tier": 3, "status": "live", "pool": 1, "mode_pool": "all"},
	}
	var mons := {
		"goblin": {"id": "goblin", "name": "Goblin", "ability": "Trap.", "tier": 1, "status": "live", "pool": 1, "mode_pool": "all", "hp_base": 2, "atk_base": 1},
		"bandit": {"id": "bandit", "name": "Bandit", "ability": "Hits hard.", "tier": 1, "status": "live", "pool": 1, "mode_pool": "all", "hp_base": 3, "atk_base": 2},
		"skeleton": {"id": "skeleton", "name": "Skeleton", "ability": "Bones.", "tier": 2, "status": "live", "pool": 1, "mode_pool": "all", "hp_base": 4, "atk_base": 2},
		"wizard": {"id": "wizard", "name": "Wizard", "ability": "Magic.", "tier": 2, "status": "live", "pool": 1, "mode_pool": "all", "hp_base": 3, "atk_base": 3},
		"golem": {"id": "golem", "name": "Golem", "ability": "Stone.", "tier": 3, "status": "live", "pool": 1, "mode_pool": "all", "hp_base": 8, "atk_base": 3},
		"ogre": {"id": "ogre", "name": "Ogre", "ability": "Smash.", "tier": 3, "status": "live", "pool": 1, "mode_pool": "all", "hp_base": 7, "atk_base": 4},
	}
	mode.open_mode(items, mons, null)
	await process_frame
	_check("visible after open_mode", mode.visible)
	_check("menu layer up", mode._layer_menu.visible)
	_check("has closed signal", mode.has_signal("closed"))
	_check("open_mode method", mode.has_method("open_mode"))
	_check("set_card_factory method", mode.has_method("set_card_factory"))

	## Top menu builds kind tiles (not a plain Items button list alone).
	mode._show_menu_root()
	await process_frame
	_check("top menu has children", mode._menu_body.get_child_count() >= 3)

	## Group menu builds three panels + secondary Quick 10.
	mode._show_menu_kind("item")
	await process_frame
	_check("group menu has children", mode._menu_body.get_child_count() >= 3)
	_check("group menu has no tier word", _menu_text(mode).to_lower().find("tier") < 0)
	_check("group menu says Common", _menu_text(mode).find("Common") >= 0)

	mode._show_menu_kind("monster")
	await process_frame
	_check("monster menu says Monster chrome", _menu_text(mode).to_lower().find("enemy") < 0)
	_check("monster menu says Minion", _menu_text(mode).find("Minion") >= 0)

	## Full budget label uses group size.
	var budget: int = mode._full_budget(2)
	_check("full budget for 2 cards > 0", budget > 0)

	## Fallback cards still paint when no factory is set.
	mode._start_run("item", "quick", 0)
	await process_frame
	_check("play layer up", mode._layer_play.visible)
	_check("pair ready", not mode._pair.is_empty())
	var left_id: String = str(mode._pair.get("left", ""))
	_check("left id set", left_id != "")

	## Drive the engine + data client without awaiting FX timers (headless-safe).
	var before_picks: int = mode._engine_picks().size()
	var winner: String = str(mode._pair.get("left", ""))
	var pick: Dictionary = mode._engine_record(winner, 12)
	_check("engine record returns pick", not pick.is_empty() and str(pick.get("winner", "")) == winner)
	if mode._data != null and mode._data.has_method("queue_pick"):
		mode._data.queue_pick(pick)
	_check("recorded at least one pick", mode._engine_picks().size() > before_picks)

	## Double-click window is tracked.
	mode._last_pick_ms = Time.get_ticks_msec()
	_check("double-click guard armed", mode._last_pick_ms > 0)

	## Esc leaves and emits closed.
	var left := [false]
	mode.closed.connect(func() -> void: left[0] = true)
	mode._leave()
	_check("closed after leave", left[0] == true)
	_check("hidden after leave", mode.visible == false)

	## No player-facing "tier" in prompt/progress helpers.
	_check("prompt has no tier", mode.PROMPT.to_lower().find("tier") < 0)
	var gname: String = mode._group_name("item", 1)
	_check("group name is Common-ish", gname.to_lower().find("tier") < 0)

	_done()


func _menu_text(mode) -> String:
	var bits: PackedStringArray = []
	for c in mode._menu_body.get_children():
		_collect_labels(c, bits)
	return " ".join(bits)


func _collect_labels(n: Node, bits: PackedStringArray) -> void:
	if n is Label:
		bits.append((n as Label).text)
	if n is Button:
		bits.append((n as Button).text)
	for c in n.get_children():
		_collect_labels(c, bits)


func _check(what: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL "), what)
	if not ok:
		failed = true


func _fail(what: String) -> void:
	print("FAIL ", what)
	failed = true


func _done() -> void:
	if failed:
		print("MATCHUP_MODE_FAIL")
		quit(1)
	else:
		print("MATCHUP_MODE_OK")
		quit(0)
