extends SceneTree
## Wealth Tax hatch after a real Spin onto Oligarch.
## Asserts lower-rarity seats (including situational not-can_use) show the shared
## unplayable hatch once the Spin lands; highest clickable rarity stays clear.
##
## Run: godot --headless --path . --script res://scripts/dev/oligarch_hatch_flow_selftest.gd
## Real OpenGL frames (xvfb + opengl3): scripts/dev/oligarch_hatch_flow_shots.gd

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "OLIGARCH_HATCH_FLOW_OK"
const FAIL_MARK := "OLIGARCH_HATCH_FLOW_FAIL"

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> void:
	fails.append(what)
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _initialize() -> void:
	lib = LIB.new()
	call_deferred("_run")


func _run() -> void:
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	_source_locks()
	await _case_spin_onto_oligarch_shows_hatch()
	if fails.is_empty():
		print(OK_MARK)
		quit(0)
	else:
		print("%s (%d)" % [FAIL_MARK, fails.size()])
		quit(1)


func _source_locks() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("func _oligarch_tax_greys_item(") < 0:
		_fail("source: missing _oligarch_tax_greys_item")
	elif src.find("_sync_hotbar()") < 0 or src.find("Freeze tax retired") < 0:
		_fail("source: Wealth Tax On Spin must sync hotbar after claim")
	else:
		## The retired tax path must call _sync_hotbar before its early return.
		var tax_i: int = src.find("## Freeze tax retired")
		if tax_i < 0:
			_fail("source: missing Freeze tax retired marker")
		else:
			var window: String = src.substr(tax_i, 520)
			if window.find("_sync_hotbar()") < 0 or window.find("\n\treturn") < 0:
				_fail("source: tax early-return missing _sync_hotbar")
			else:
				_ok("source_tax_syncs_hotbar")
		_ok("source_tax_greys")
	var ic: String = FileAccess.get_file_as_string("res://scripts/item_card.gd")
	## Hatch lives under Chrome; Chrome must paint above the title/icon column.
	if ic.find("_chrome.z_index") < 0:
		_fail("source: Chrome must raise z_index so hatch paints above card art")
	else:
		_ok("source_chrome_above_art")
	## #1079 polyline clip emptied every stroke — live hotbar must use draw_line.
	if ic.find("func _draw_hatch_line_clipped(") >= 0:
		_fail("source: broken polyline hatch clip helper must stay gone")
	elif ic.find("drawer.draw_line(Vector2(x, h)") < 0:
		_fail("source: hatch must draw_line diagonals like #1078")
	else:
		_ok("source_hatch_draw_line")


func _hatch_visible(card: Control) -> bool:
	if card == null:
		return false
	var hatch: Node = card.find_child("UnplayableHatch", true, false)
	if hatch == null or not (hatch is CanvasItem):
		return false
	return (hatch as CanvasItem).visible


func _card_for(id: String) -> Control:
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) != id:
			continue
		return main._hotbar_card_by_uid(int(it.get("uid", -1))) as Control
	return null


func _item(id: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			return it
	return {}


func _case_spin_onto_oligarch_shows_hatch() -> void:
	## Nathan-like hand: Rare Blight Flight + mixed lower + Unique Lantern.
	## No Freeze Ray so the tax beat's own _sync_hotbar is what paints hatch.
	var items: Array = [
		"scary_mask",
		"grief_jar",
		"signpost",
		"tithe_lantern",
		"spinning_top",
		"tesla_coil",
		"blight_flight",
		"kiss_of_death",
		"shield",
		"helmet",
	]
	if not lib.stage(["goblin", "wraith", "snitch", "golem", "oligarch"], "goblin", items):
		_fail("stage")
		return
	for i in main.wheel.size():
		if typeof(main.wheel[i]) != TYPE_DICTIONARY:
			continue
		if str(main.wheel[i].get("card_id", "")) == "oligarch":
			main.wheel[i]["oligarch_gifted"] = true
	main.hp = 10
	main.blk = 0
	main.phase = "ready"
	main.facing_index = -1
	main._spin_inflight = false
	main._spin_entering = false
	main._walker_busy = false
	main._auto_spin_lock = false
	main._refresh()
	await process_frame
	var oli: int = -1
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "oligarch":
			oli = i
			break
	if oli < 0:
		_fail("no oligarch seat")
		return
	main.set_meta("qa_spin_idx", oli)
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
	Engine.time_scale = 20.0
	var stuck: String = await lib.act(func() -> void: await main._on_spin(), 45.0)
	if stuck != "":
		_fail("spin stuck %s" % stuck)
		return
	for _i in 12:
		await process_frame
	if main.phase != "fighting":
		_fail("phase after spin=%s" % main.phase)
		return
	if not main._oligarch_aura_active():
		_fail("aura inactive after spin")
		return
	var hi: int = main._oligarch_highest_clickable_tier()
	if hi < 3:
		_fail("expected Rare bar hi>=3 got %s" % hi)
		return
	_ok("spin_landed hi=%s" % hi)

	## Highest clickable Rare stays clear.
	var blight: Dictionary = _item("blight_flight")
	var blight_card: Control = _card_for("blight_flight")
	if blight.is_empty() or main._oligarch_tax_greys_item(blight) or _hatch_visible(blight_card):
		_fail("blight_flight should stay clear")
		return
	_ok("rare_clear")

	## Unique Lantern never greys.
	var lantern: Dictionary = _item("tithe_lantern")
	var lantern_card: Control = _card_for("tithe_lantern")
	if lantern.is_empty() or main._oligarch_tax_greys_item(lantern) or _hatch_visible(lantern_card):
		_fail("tithe_lantern unique should stay clear")
		return
	_ok("unique_clear")

	## Below-bar seats get hatch — including situational not-can_use (Tesla / Mask).
	for id in ["signpost", "shield", "helmet", "kiss_of_death", "scary_mask", "spinning_top", "tesla_coil", "grief_jar"]:
		var it: Dictionary = _item(id)
		var card: Control = _card_for(id)
		if it.is_empty():
			_fail("%s missing" % id)
			return
		if not main._oligarch_tax_greys_item(it):
			_fail("%s should grey under tax bar" % id)
			return
		if not _hatch_visible(card):
			_fail("%s hatch missing (cond=%s can_use=%s)" % [
				id,
				card.get("_condition_unplayable") if card else null,
				main._item_view(it).get("can_use"),
			])
			return
	_ok("below_bar_hatch")

	## Click-lock still only hits currently-clickable lower seats.
	var shield: Dictionary = _item("shield")
	if shield.is_empty() or not main._oligarch_locks_item(shield):
		_fail("shield should click-lock when can_use")
		return
	_ok("click_lock_still_narrow")
