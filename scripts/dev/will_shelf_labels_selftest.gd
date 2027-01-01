extends SceneTree
## Homecoming trophy shelf Will: animate ⇔ new to shelf ⇔ pts > 0.
## Using an item never changes Will points. Used finds never animate / never pay.
## Run: godot --headless --path . --script res://scripts/dev/will_shelf_labels_selftest.gd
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


func _assert_invariant(label: String, card_id: String) -> void:
	var pts: int = int(main._will_shelf_pts.get(card_id, 0))
	var animate: bool = bool(main._will_shelf_should_animate(card_id))
	var is_new: bool = bool(main._will_shelf_is_new(card_id))
	## When Will is on: animate ⇔ pts > 0. New-to-shelf is required for pts > 0.
	_check("%s animate==(pts>0) (pts=%d animate=%s)" % [label, pts, animate], animate == (pts > 0))
	if pts > 0:
		_check("%s pts>0 implies new-to-shelf" % label, is_new)


func _copy_keys() -> void:
	_check("copy will.shelf.first", COPY.has_key("will.shelf.first"))
	_check("no already stamp key", not COPY.has_key("will.shelf.already"))
	_check("no dungeon stamp key", not COPY.has_key("will.shelf.dungeon"))
	var first: String = COPY.fill("will.shelf.first", {"n": 12}, "")
	_check("first line uses real points", first == "+12 First time home!")
	var t: String = COPY.text("will.shelf.first", "")
	_check("no Tier/ATK in will.shelf.first", t.find("Tier") < 0 and t.to_lower().find("atk") < 0)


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
	## Shelf line uses parchment + ink (Will strip title contrast), not dim gold-on-dark.
	var ink: Color = lab.get_theme_color("font_color")
	_check("float first-time ink contrast", ink.r + ink.g + ink.b < 1.2)
	_check("float first-time parchment wrap", lab.has_meta("will_float_wrap") and lab.get_meta("will_float_wrap") is PanelContainer)
	var plain: Label = strip.spawn_float_plus(8, Vector2(900, 400), false)
	_check("plain +N still works", plain != null and plain.text == "+8")
	_check("plain +N has no parchment wrap", not plain.has_meta("will_float_wrap"))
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

	## --- Using an item never changes Will points. ---
	await _set_out()
	var before_use: int = int(main._outing["will"]["points"])
	WILL_RULES.use(main._campaign.rules, main._outing["will"], "shield")
	_check("WILL_RULES.use earns 0", int(main._outing["will"]["points"]) == before_use)
	main._will_used("shield")
	_check("_will_used earns 0", int(main._outing["will"]["points"]) == before_use)
	WILL_RULES.use_and_clear(main._campaign.rules, main._outing["will"], "net", 1)
	_check("use_and_clear earns 0", int(main._outing["will"]["points"]) == before_use)

	## --- First-time unused haul → kind first + points. ---
	await _set_out()
	main.hotbar = [
		main._make_item("sledgehammer"), ## Rare → +16
		main._make_item("shield"), ## Common → +8
	]
	main.home_cabin.swiped.erase("sledgehammer")
	main.home_cabin.swiped.erase("shield")
	main.home_cabin.bank_pending = []
	main._will_seen = int(main._outing["will"]["points"])
	main._will_visual_hold = 0
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_close(true)
	_check("first kind sledge", str(main._will_shelf_kind.get("sledgehammer", "")) == "first")
	_check("first pts sledge 16", int(main._will_shelf_pts.get("sledgehammer", -1)) == 16)
	_check("first kind shield", str(main._will_shelf_kind.get("shield", "")) == "first")
	_assert_invariant("unused sledge", "sledgehammer")
	_assert_invariant("unused shield", "shield")
	Engine.time_scale = 1.0
	if "reduce_motion" in main:
		main.reduce_motion = true
	if main.home_cabin != null and "reduce_motion" in main.home_cabin:
		main.home_cabin.reduce_motion = true
	await main._will_shelf_prepare()
	var want_first: String = COPY.fill("will.shelf.first", {"n": 8}, "+{n} First time home!")
	var strip = main._will_scroll()
	var primed: Label = strip.spawn_float_plus(8, Vector2(840, 520), true, want_first)
	_check("first float primed", primed != null and is_instance_valid(primed) and primed.text == want_first)
	await main._will_shelf_burst("shield")
	_check("first burst spent shield pts", int(main._will_shelf_pts.get("shield", -1)) == 0)

	## --- Already-on-shelf → no kind, no pts, no animate. ---
	await _set_out()
	(main._outing["will"]["homed"] as Dictionary)["da_boot"] = "full"
	main._campaign.state["will"] = (main._outing["will"] as Dictionary).duplicate(true)
	main.hotbar = [main._make_item("da_boot")]
	main.home_cabin.swiped["da_boot"] = true
	main.home_cabin.bank_pending.clear()
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_visual_hold = 0
	var pts_before: int = int(main._outing["will"]["points"])
	main._will_close(true)
	_check("repeat has no kind", str(main._will_shelf_kind.get("da_boot", "")) == "")
	_check("repeat paid nothing", int(main._outing["will"]["points"]) == pts_before)
	_assert_invariant("already-on-shelf", "da_boot")
	await main._will_shelf_burst("da_boot")

	## --- Used item (even new to shelf) → no pts, must not animate. ---
	await _set_out()
	main.hotbar = [main._make_item("net")]
	var net_uid: String = str(int(main.hotbar[0].uid))
	(main._outing["used"] as Dictionary)[net_uid] = true
	main.home_cabin.bank_pending = ["net"]
	main.home_cabin.swiped.erase("net")
	pts_before = int(main._outing["will"]["points"])
	main._will_shelf_pts.clear()
	main._will_shelf_kind.clear()
	main._will_visual_hold = 0
	main._will_close(true)
	_check("used has no kind", str(main._will_shelf_kind.get("net", "")) == "")
	_check("used shelf pts 0", int(main._will_shelf_pts.get("net", 0)) == 0)
	_check("used paid nothing", int(main._outing["will"]["points"]) == pts_before)
	_assert_invariant("used new-to-shelf", "net")
	_check("used must not animate even if pending", not main._will_shelf_should_animate("net"))

	## Forced 0 still silent.
	main._will_shelf_pts["marble"] = 0
	main._will_shelf_kind.erase("marble")
	var hold: int = main._will_visual_hold
	await main._will_shelf_burst("marble")
	_check("unknown 0-pt still silent", main._will_visual_hold == hold)
	_assert_invariant("forced 0 marble", "marble")

	await main._will_shelf_finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://will_shelf_labels_selftest.json"))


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
