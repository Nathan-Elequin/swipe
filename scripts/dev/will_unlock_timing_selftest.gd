extends SceneTree
## Grandpa's Will unlock timing: an earned but unshown notch must not enter the current
## dungeon's locked deck, will_rig, or rows_for_biome. Watching opens it for the silently
## prepared *next* dungeon. Also repairs older saves that wrote unshown cards into
## revealed/fresh too early (Nathan, Dec 24 2026 — Quicksand Crab in Verdant Hollow).
## Run: godot --headless --path . --script res://scripts/dev/will_unlock_timing_selftest.gd
## Expect WILL_UNLOCK_TIMING_OK.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const WILL := preload("res://scripts/will_rules.gd")
const BUCKETS := preload("res://scripts/bucket_rules.gd")

const CRAB := "quicksand_crab"

var main: Node
var failed := false


func _initialize() -> void:
	var lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("WILL_UNLOCK_TIMING_FAIL")
		quit(1)
		return
	main = lib.main
	main.home_cabin._save_path_override = "user://will_unlock_timing_selftest.json"
	main._playtest_middle()
	for i in 30:
		await process_frame

	main._campaign.rules["will"]["on"] = true
	var plan: Array = main._will_plan()
	var crab_i: int = _notch_index(plan, CRAB)
	_check("quicksand_crab is on the Will plan", crab_i >= 0)
	if crab_i < 0:
		_done()
		return

	## --- 1. Earned, not shown: shut everywhere. ---
	_set_out(0, false)
	var will: Dictionary = main._outing["will"]
	will["points"] = int(plan[crab_i]["at"])
	WILL.reveal_due(will, plan)
	will["shown"] = crab_i ## watch everything before the crab notch; leave crab unshown
	for i in crab_i:
		WILL.open_notch(will, plan[i])
	WILL.catch_up(will, plan)
	main._campaign.state["will"] = will.duplicate(true)
	_check("notch earned, crab unshown", int(will["notches"]) > crab_i and int(will["shown"]) == crab_i)
	_check("card_open is false for unshown crab", not WILL.card_open(main._campaign.rules, will, CRAB, "b2"))
	_check("campaign card_open agrees", not SHELL.card_open(main._campaign.rules, main._campaign.state, CRAB, "b2"))
	var verdant_rows: Array = SHELL.rows_for_biome(
		main._campaign.rules, main._campaign.state, main._campaign_rows(false), "b1"
	)
	_check("rows_for_biome excludes unshown crab", not _ids(verdant_rows).has(CRAB))
	var deal: Dictionary = main._campaign_roll_deal()
	_check("Verdant Hollow deal excludes unshown crab", not (deal.get("ids", []) as Array).has(CRAB))
	var rigged: Dictionary = SHELL.will_rig(main._campaign.rules, main._campaign.state, verdant_rows, {
		"ids": ["skeleton", "bandit", "hollow", "wizard"],
		"telegraph": [],
	})
	_check("will_rig does not inject unshown crab", not (rigged.get("ids", []) as Array).has(CRAB))

	## --- 2. Older save leaked crab into revealed while shown lags: strip it. ---
	var leak: Dictionary = will.duplicate(true)
	leak["shown"] = crab_i
	if not (leak["revealed"] as Array).has(CRAB):
		(leak["revealed"] as Array).append(CRAB)
	if not (leak["fresh"] as Array).has(CRAB):
		(leak["fresh"] as Array).append(CRAB)
	_check("catch_up strips premature crab", WILL.catch_up(leak, plan) and not WILL.card_open(main._campaign.rules, leak, CRAB, "b2") and not (leak["fresh"] as Array).has(CRAB))

	## --- 3. After watching, crab is open and eligible for the next dungeon. ---
	WILL.open_notch(will, plan[crab_i])
	will["shown"] = crab_i + 1
	main._outing["will"] = will
	main._campaign.state["will"] = will.duplicate(true)
	_check("card_open is true after watching", WILL.card_open(main._campaign.rules, will, CRAB, "b2"))
	_check("fresh marks crab New", (will["fresh"] as Array).has(CRAB))
	## Rest room: force-deal Crystal Cavern ahead with the newly shown unlock.
	main.phase = "rest"
	## Ensure Crystal Cavern is reachable for ahead (gold seal may be earlier than crab).
	var gold_i: int = -1
	for i in plan.size():
		if str(plan[i].get("opens", "")) == "b2":
			gold_i = i
			break
	if gold_i >= 0 and int(will["shown"]) <= gold_i:
		## Watch through the gold seal so can_push allows Crystal ahead.
		while int(will["shown"]) <= gold_i:
			var si: int = int(will["shown"])
			WILL.open_notch(will, plan[si])
			will["shown"] = si + 1
		main._outing["will"] = will
		main._campaign.state["will"] = will.duplicate(true)
	## Standing in Verdant (index 0): deal ahead is Crystal (b2).
	(main._campaign.state["run"] as Dictionary)["biome_index"] = 0
	main._will_after_notches_shown()
	var ahead: Array = SHELL.ahead_left(SHELL.ahead_ready(main._campaign.state))
	_check("Crystal Cavern ahead can include shown crab", ahead.is_empty() or _only_open(ahead) )
	## Fresh Minion must be riggable into a Crystal deal once shown.
	var crystal_rows: Array = SHELL.rows_for_biome(
		main._campaign.rules, main._campaign.state, main._campaign_rows(false), "b2"
	)
	_check("rows_for_biome includes shown crab", _ids(crystal_rows).has(CRAB))
	var crab_tier: int = int(main.monsters_by_id.get(CRAB, {}).get("tier", 0))
	var crystal_deal: Dictionary = {
		"ids": _sample_tier_ids(crystal_rows, crab_tier, 4),
		"telegraph": [],
	}
	if crystal_deal["ids"].is_empty():
		_check("crystal rows have same-tier seats to rig", false)
	elif crab_tier >= 1 and crab_tier <= 2:
		## Isolate crab as the only New of its rank so will_rig has a free seat for it.
		will["fresh"] = [CRAB]
		main._outing["will"] = will
		main._campaign.state["will"] = will.duplicate(true)
		## The deal waiting ahead may already hold the crab. Put it back first: a new
		## monster takes a seat once per outing (Wave 3 Batch 2), so this deal must be
		## the first to meet it.
		SHELL.ahead_drop(main._campaign.state)
		((main._campaign.state["run"] as Dictionary).get("will_dealt", []) as Array).erase(CRAB)
		var got: Dictionary = SHELL.will_rig(main._campaign.rules, main._campaign.state, crystal_rows, crystal_deal)
		_check("will_rig injects shown crab into next dungeon", (got.get("ids", []) as Array).has(CRAB))
		## Dealt once, it is not forced into the dungeon after that as well.
		var later: Dictionary = SHELL.will_rig(main._campaign.rules, main._campaign.state, crystal_rows, {
			"ids": (crystal_deal["ids"] as Array).duplicate(),
			"telegraph": [],
		})
		_check("a crab already dealt is not forced into the next deal too", not (later.get("ids", []) as Array).has(CRAB))
	else:
		_check("crab is open for Crystal even if Boss-tier (no rig)", WILL.card_open(main._campaign.rules, will, CRAB, "b2"))

	## --- Seeding Verdant next_run still excludes an unshown later notch. ---
	var later: Dictionary = WILL.blank()
	later["points"] = int(plan[mini(crab_i + 2, plan.size() - 1)]["at"])
	WILL.reveal_due(later, plan)
	later["shown"] = crab_i + 1
	for i in later["shown"]:
		WILL.open_notch(later, plan[i])
	WILL.catch_up(later, plan)
	main._outing["will"] = later
	main._campaign.state["will"] = later.duplicate(true)
	var next_id: String = ""
	if crab_i + 1 < plan.size() and not (plan[crab_i + 1]["monsters"] as Array).is_empty():
		next_id = str(plan[crab_i + 1]["monsters"][0])
	if next_id != "":
		_check("later unshown monster stays shut while seeding", not SHELL.card_open(main._campaign.rules, main._campaign.state, next_id, str(plan[crab_i + 1]["pool"])))
		main._campaign_seed_next_run_if_needed(true)
		var seeded: Dictionary = main._campaign.state.get("next_run", {})
		var verdant_seed: Array = []
		if typeof(seeded) == TYPE_DICTIONARY:
			var deals: Variant = seeded.get("deals", {})
			if typeof(deals) == TYPE_DICTIONARY and typeof(deals.get("b1", null)) == TYPE_DICTIONARY:
				verdant_seed = deals["b1"].get("ids", [])
		_check("seeded Verdant deck excludes later unshown monster", not verdant_seed.has(next_id))

	_done()


func _done() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://will_unlock_timing_selftest.json"))
	print("WILL_UNLOCK_TIMING_FAIL" if failed else "WILL_UNLOCK_TIMING_OK")
	quit(1 if failed else 0)


func _notch_index(plan: Array, id: String) -> int:
	for i in plan.size():
		if (plan[i].get("monsters", []) as Array).has(id) or (plan[i].get("items", []) as Array).has(id):
			return i
	return -1


func _set_out(index: int, endless: bool) -> void:
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, index, false, endless)
	main._outing_begin()
	main.in_delve = true
	main.dungeons_cleared = 0
	main.phase = "ready"


func _ids(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		out.append(str(r.get("id", "")))
	return out


func _only_open(ids: Array) -> bool:
	for id in ids:
		if not main._campaign_card_ok(main.monsters_by_id.get(str(id), {})):
			print("  shut in ahead: ", id)
			return false
	return true


func _sample_tier_ids(rows: Array, tier: int, n: int) -> Array:
	var out: Array = []
	for r in rows:
		if int(r.get("tier", 0)) == tier and str(r.get("id", "")) != CRAB:
			out.append(str(r.get("id", "")))
		if out.size() >= n:
			break
	return out


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
