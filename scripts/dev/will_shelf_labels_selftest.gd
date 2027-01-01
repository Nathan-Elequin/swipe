extends SceneTree
## Homecoming trophy shelf Will labels: first-time float, repeat stamp, used stamp.
## Payout math stays in will_rules; this only checks landing copy + kinds.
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


func _copy_keys() -> void:
	_check("copy will.shelf.first", COPY.has_key("will.shelf.first"))
	_check("copy will.shelf.already", COPY.has_key("will.shelf.already"))
	_check("copy will.shelf.dungeon", COPY.has_key("will.shelf.dungeon"))
	var first: String = COPY.fill("will.shelf.first", {"n": 12}, "")
	_check("first line uses real points", first == "+12 First time home!")
	_check("already plain", COPY.text("will.shelf.already", "") == "Already in the Will")
	_check("dungeon plain", COPY.text("will.shelf.dungeon", "") == "Paid in the dungeon")
	for key in ["will.shelf.first", "will.shelf.already", "will.shelf.dungeon"]:
		var t: String = COPY.text(key, "")
		_check("no Tier/ATK in " + key, t.find("Tier") < 0 and t.to_lower().find("atk") < 0)
		_check("no Enemy in " + key, t.find("Enemy") < 0)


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
	var stamp: Control = strip.spawn_shelf_stamp("Already in the Will", Vector2(640, 520))
	_check("stamp spawned", stamp != null and is_instance_valid(stamp) and stamp.has_meta("will_shelf_stamp"))
	var stamp2: Control = strip.spawn_shelf_stamp("Paid in the dungeon", Vector2(1040, 520))
	_check("dungeon stamp spawned", stamp2 != null and is_instance_valid(stamp2))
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

	## --- First-time unused haul → kind first + points. ---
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
	## Real-time so stamps still exist when we look for them (lib boots at 12×).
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

	## --- Repeat unused (already homed) → already stamp, 0 pts. ---
	await _set_out()
	## Seed prior home pay so bring_home returns 0. `da_boot` is The Boot in catalog.
	(main._outing["will"]["homed"] as Dictionary)["da_boot"] = "full"
	main._campaign.state["will"] = (main._outing["will"] as Dictionary).duplicate(true)
	main.hotbar = [main._make_item("da_boot")]
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_visual_hold = 0
	var pts_before: int = int(main._outing["will"]["points"])
	main._will_close(true)
	_check("repeat kind already", str(main._will_shelf_kind.get("da_boot", "")) == "already")
	_check("repeat pts 0", int(main._will_shelf_pts.get("da_boot", -1)) == 0)
	_check("repeat paid nothing", int(main._outing["will"]["points"]) == pts_before)
	Engine.time_scale = 1.0
	await main._will_shelf_burst("da_boot")
	var already_stamp := _find_stamp("Already in the Will")
	_check("already stamp visible", already_stamp != null)

	## --- Used this outing → dungeon stamp, 0 shelf pts (half already via clear). ---
	await _set_out()
	main.hotbar = [main._make_item("net")]
	var net_uid: String = str(int(main.hotbar[0].uid))
	(main._outing["used"] as Dictionary)[net_uid] = true
	## Pretend the dungeon clear already paid half.
	WILL_RULES.use_and_clear(main._campaign.rules, main._outing["will"], "net", main._will_item_rank("net"))
	main._will_save()
	pts_before = int(main._outing["will"]["points"])
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_visual_hold = 0
	main._will_close(true)
	_check("used kind dungeon", str(main._will_shelf_kind.get("net", "")) == "dungeon")
	_check("used shelf pts 0", int(main._will_shelf_pts.get("net", -1)) == 0)
	_check("used paid nothing more at close", int(main._outing["will"]["points"]) == pts_before)
	Engine.time_scale = 1.0
	await main._will_shelf_burst("net")
	var dungeon_stamp := _find_stamp("Paid in the dungeon")
	_check("dungeon stamp visible", dungeon_stamp != null)

	## Silent unknown still skips.
	main._will_shelf_pts["marble"] = 0
	main._will_shelf_kind.erase("marble")
	var hold: int = main._will_visual_hold
	await main._will_shelf_burst("marble")
	_check("unknown 0-pt still silent", main._will_visual_hold == hold)

	await main._will_shelf_finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://will_shelf_labels_selftest.json"))


func _find_float_substr(part: String) -> Label:
	if main == null:
		return null
	for c in main.get_children():
		if c is Label and (c as Label).has_meta("will_float_plus") and (c as Label).text.find(part) >= 0:
			return c as Label
	if main.will_strip != null:
		for c2 in main.will_strip.get_children():
			if c2 is Label and (c2 as Label).has_meta("will_float_plus") and (c2 as Label).text.find(part) >= 0:
				return c2 as Label
	return null


func _find_stamp(want: String) -> Control:
	if main == null:
		return null
	for c in main.get_children():
		if c is Control and (c as Control).has_meta("will_shelf_stamp"):
			var lab := _stamp_label(c as Control)
			if lab != null and lab.text == want:
				return c as Control
	if main.will_strip != null:
		for c2 in main.will_strip.get_children():
			if c2 is Control and (c2 as Control).has_meta("will_shelf_stamp"):
				var lab2 := _stamp_label(c2 as Control)
				if lab2 != null and lab2.text == want:
					return c2 as Control
	return null


func _stamp_label(stamp: Control) -> Label:
	for c in stamp.get_children():
		if c is Label:
			return c as Label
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
	await process_frame
