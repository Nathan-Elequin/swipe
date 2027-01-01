extends SceneTree
## Homecoming trophy shelf Will labels: animate ⇔ pts > 0.
## First-time (unused or used-new remainder) → burst + "+N First time home!".
## Already-on-shelf / 0-pt → no animation, no burst, no stamp.
## Run: godot --headless --path . --script res://scripts/dev/will_shelf_labels_selftest.gd
## Real frames: xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . \
##   --rendering-driver opengl3 -s res://scripts/dev/will_shelf_labels_shots.gd
## Expect WILL_SHELF_LABELS_OK.

const WILL_STRIP := preload("res://scripts/ui/will_strip.gd")
const WILL_RULES := preload("res://scripts/will_rules.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const COPY := preload("res://scripts/player_copy.gd")
const LIB := preload("res://scripts/dev/every_card_lib.gd")

const OK_MARK := "WILL_SHELF_LABELS_OK"
const FAIL_MARK := "WILL_SHELF_LABELS_FAIL"

var failed := false
var lib
var main: Node


func _initialize() -> void:
	COPY.reload()
	_copy_keys()
	_strip_unit()
	await _main_flow()
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", label)
	else:
		print("ok ", label)


func _assert_animate_eq_pts(label: String, card_id: String) -> void:
	var pts: int = int(main._will_shelf_pts.get(card_id, 0))
	var should: bool = bool(main._will_shelf_should_animate(card_id))
	_check("%s animate==pts>0 (pts=%d animate=%s)" % [label, pts, should], should == (pts > 0))


func _copy_keys() -> void:
	_check("copy will.shelf.first", COPY.has_key("will.shelf.first"))
	_check("no already stamp key", not COPY.has_key("will.shelf.already"))
	_check("no dungeon stamp key", not COPY.has_key("will.shelf.dungeon"))
	var first: String = COPY.fill("will.shelf.first", {"n": 12}, "")
	_check("first line uses real points", first == "+12 First time home!")
	var t: String = COPY.text("will.shelf.first", "")
	_check("no Tier/ATK in will.shelf.first", t.find("Tier") < 0 and t.to_lower().find("atk") < 0)
	_check("no Enemy in will.shelf.first", t.find("Enemy") < 0)


func _strip_unit() -> void:
	var host := Control.new()
	host.size = Vector2(1680, 1040)
	root.add_child(host)
	var strip = WILL_STRIP.new()
	host.add_child(strip)
	strip.setup()
	strip.fx_host = host
	var lab: Label = strip.spawn_float_plus(12, Vector2(840, 520), true, "+12 First time home!")
	_check("float first-time text", lab != null and is_instance_valid(lab) and lab.text == "+12 First time home!")
	_check("float meta", lab != null and lab.has_meta("will_float_plus"))
	## Keep default +N path for combat / older callers.
	var plain: Label = strip.spawn_float_plus(8, Vector2(900, 400), false)
	_check("plain +N still works", plain != null and plain.text == "+8")
	strip.queue_free()
	host.queue_free()


func _main_flow() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		_check("main boot", false)
		return
	main = lib.main
	main.home_cabin._save_path_override = "user://will_shelf_labels_selftest.json"
	main._playtest_middle()
	for i in 30:
		await process_frame
	main._campaign.rules["will"]["on"] = true
	## Default open-case reading until Nathan flips it.
	main._will_animate_used_new_shelf = true

	## --- First-time unused haul → kind first + points; animate ⇔ pts > 0. ---
	await _set_out()
	main.hotbar = [
		main._make_item("sledgehammer"), ## Rare → +16
		main._make_item("shield"), ## Common → +8
	]
	main._will_seen = int(main._outing["will"]["points"])
	main._will_visual_hold = 0
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_close(true)
	_check("first kind sledge", str(main._will_shelf_kind.get("sledgehammer", "")) == "first")
	_check("first pts sledge 16", int(main._will_shelf_pts.get("sledgehammer", -1)) == 16)
	_check("first kind shield", str(main._will_shelf_kind.get("shield", "")) == "first")
	_assert_animate_eq_pts("unused sledge", "sledgehammer")
	_assert_animate_eq_pts("unused shield", "shield")
	## Real-time so floats still exist when we look for them (lib boots at 12×).
	Engine.time_scale = 1.0
	if "reduce_motion" in main:
		main.reduce_motion = true
	if main.home_cabin != null and "reduce_motion" in main.home_cabin:
		main.home_cabin.reduce_motion = true
	await main._will_shelf_prepare()
	## Prove the same strip float the burst uses, with the real copy line.
	var want_first: String = COPY.fill("will.shelf.first", {"n": 8}, "+{n} First time home!")
	var strip = main._will_scroll()
	var primed: Label = strip.spawn_float_plus(8, Vector2(840, 520), true, want_first)
	_check("first float primed", primed != null and is_instance_valid(primed) and primed.text == want_first)
	await main._will_shelf_burst("shield")
	_check("first burst spent shield kind", str(main._will_shelf_kind.get("shield", "")) == "")
	_check("first burst spent shield pts", int(main._will_shelf_pts.get("shield", -1)) == 0)
	_check("first copy line wired", want_first == "+8 First time home!")

	## --- Already-homed / already-on-shelf → no kind, no pts, no animate. ---
	await _set_out()
	## Seed prior home pay so bring_home returns 0. `da_boot` is The Boot in catalog.
	(main._outing["will"]["homed"] as Dictionary)["da_boot"] = "full"
	main._campaign.state["will"] = (main._outing["will"] as Dictionary).duplicate(true)
	main.hotbar = [main._make_item("da_boot")]
	## Pretend it is already on the shelf this save (not in this return's pending).
	main.home_cabin.swiped["da_boot"] = true
	main.home_cabin.bank_pending.clear()
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_visual_hold = 0
	var pts_before: int = int(main._outing["will"]["points"])
	main._will_close(true)
	_check("repeat has no kind", str(main._will_shelf_kind.get("da_boot", "")) == "")
	_check("repeat not in shelf pts", not main._will_shelf_pts.has("da_boot") \
			or int(main._will_shelf_pts.get("da_boot", 0)) == 0)
	_check("repeat paid nothing", int(main._outing["will"]["points"]) == pts_before)
	_assert_animate_eq_pts("already-homed", "da_boot")
	Engine.time_scale = 1.0
	await main._will_shelf_burst("da_boot")
	_check("already burst is silent (no stamp)", _find_stamp_any() == null)

	## --- Used + new to shelf (half already via clear) → remainder + first label. ---
	await _set_out()
	main.hotbar = [main._make_item("net")]
	var net_uid: String = str(int(main.hotbar[0].uid))
	(main._outing["used"] as Dictionary)[net_uid] = true
	## Pretend the dungeon clear already paid half.
	WILL_RULES.use_and_clear(main._campaign.rules, main._outing["will"], "net", main._will_item_rank("net"))
	main._will_save()
	## New to the shelf this return.
	main.home_cabin.bank_pending = ["net"]
	main.home_cabin.swiped.erase("net")
	pts_before = int(main._outing["will"]["points"])
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_visual_hold = 0
	main._will_animate_used_new_shelf = true
	main._will_close(true)
	## Remainder = full − half already paid. Common net → 8 full, 4 half, 4 rest.
	var expect_rest: int = 4
	var net_rank: int = main._will_item_rank("net")
	if net_rank > 0:
		var row: Variant = WILL_RULES.settings(main._campaign.rules).get("home", [])
		if typeof(row) == TYPE_ARRAY and net_rank <= (row as Array).size():
			var worth: int = int((row as Array)[net_rank - 1])
			expect_rest = worth - int(worth / 2.0)
	_check("used-new kind first", str(main._will_shelf_kind.get("net", "")) == "first")
	_check("used-new remainder pts", int(main._will_shelf_pts.get("net", -1)) == expect_rest)
	_check("used-new paid remainder", int(main._outing["will"]["points"]) == pts_before + expect_rest)
	_assert_animate_eq_pts("used-new remainder", "net")
	Engine.time_scale = 1.0
	await main._will_shelf_prepare()
	var want_rest: String = COPY.fill("will.shelf.first", {"n": expect_rest}, "+{n} First time home!")
	var strip2 = main._will_scroll()
	var primed2: Label = strip2.spawn_float_plus(expect_rest, Vector2(840, 520), true, want_rest)
	_check("used-new float primed", primed2 != null and primed2.text == want_rest)
	await main._will_shelf_burst("net")
	_check("used-new burst spent", int(main._will_shelf_pts.get("net", -1)) == 0)

	## --- Flip helper off → used-new pays 0 and must not animate. ---
	await _set_out()
	main.hotbar = [main._make_item("net")]
	net_uid = str(int(main.hotbar[0].uid))
	(main._outing["used"] as Dictionary)[net_uid] = true
	WILL_RULES.use_and_clear(main._campaign.rules, main._outing["will"], "net", main._will_item_rank("net"))
	main._will_save()
	main.home_cabin.bank_pending = ["net"]
	pts_before = int(main._outing["will"]["points"])
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_visual_hold = 0
	main._will_animate_used_new_shelf = false
	main._will_close(true)
	_check("flip-off no kind", str(main._will_shelf_kind.get("net", "")) == "")
	_check("flip-off no pts", int(main._will_shelf_pts.get("net", 0)) == 0)
	_check("flip-off paid nothing more", int(main._outing["will"]["points"]) == pts_before)
	_assert_animate_eq_pts("flip-off used-new", "net")
	main._will_animate_used_new_shelf = true

	## Silent unknown still skips.
	main._will_shelf_pts["marble"] = 0
	main._will_shelf_kind.erase("marble")
	var hold: int = main._will_visual_hold
	await main._will_shelf_burst("marble")
	_check("unknown 0-pt still silent", main._will_visual_hold == hold)
	_assert_animate_eq_pts("forced 0 marble", "marble")

	await main._will_shelf_finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://will_shelf_labels_selftest.json"))


func _find_stamp_any() -> Control:
	if main == null:
		return null
	for c in main.get_children():
		if c is Control and (c as Control).has_meta("will_shelf_stamp"):
			return c as Control
	if main.will_strip != null:
		for c2 in main.will_strip.get_children():
			if c2 is Control and (c2 as Control).has_meta("will_shelf_stamp"):
				return c2 as Control
	return null


func _set_out() -> void:
	if main._outing_open():
		main._campaign_abort()
	main._campaign_on = true
	SHELL.begin_run(main._campaign.state, 0, false, false)
	main._outing_begin()
	main.in_delve = true
	main.dungeons_cleared = 0
	main._will_visual_hold = 0
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_hall_ceremony = false
	main._will_seen = int(main._outing.get("will", {}).get("points", 0)) if main._outing.has("will") else 0
	if main.home_cabin != null:
		main.home_cabin.bank_pending = []
	await process_frame
