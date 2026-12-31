extends SceneTree
## Real-renderer proof of Wealth Tax hatch on the dungeon combat hotbar.
## (a) mixed-rarity hand before Spin  (b) hatch after Spin lands on Oligarch
## (c) hatch cleared after Oligarch is silenced.
##
## Run (must be real GL, not dummy):
##   xvfb-run -a -s "-screen 0 1680x1040x24" godot --path . --rendering-driver opengl3 \
##     -s res://scripts/dev/oligarch_hatch_flow_shots.gd
##
## Why Blight Flight stays FREE: it is Rare (tier 3), the highest clickable rarity
## in this hand. Kiss of Death (Uncommon 2) / Spinning Top / Tesla Coil sit under that bar.

const ARTIFACTS := "/opt/cursor/artifacts"
const DESIGN_SHOTS := "res://design/visual/oligarch-hatch-flow-2026-12-31"
const VIEW := Vector2i(1680, 1040)
const MAIN_SCENE := "res://scenes/main.tscn"

## Nathan-like mixed hand: Rare Blight Flight tops the tax bar; Unique Lantern exempt.
const HAND := [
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

var main: Node
var fails: Array = []


func _fail(msg: String) -> void:
	fails.append(msg)
	push_error(msg)
	print("  FAIL ", msg)


func _ok(msg: String) -> void:
	print("  ok  ", msg)


func _initialize() -> void:
	DisplayServer.window_set_size(VIEW)
	call_deferred("_run")


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ARTIFACTS)
	var design_abs: String = ProjectSettings.globalize_path(DESIGN_SHOTS)
	DirAccess.make_dir_recursive_absolute(design_abs)

	change_scene_to_file(MAIN_SCENE)
	for _i in 900:
		await process_frame
		var m: Node = root.get_node_or_null("Main")
		if m != null and is_instance_valid(m) and ("_campaign" in m) and m._campaign != null:
			main = m
			break
	if main == null:
		push_error("main boot failed")
		quit(1)
		return
	for _w in 30:
		await process_frame
	paused = false
	Engine.time_scale = 1.5
	Engine.max_fps = 60

	var staged: String = str(main.qa_staging_fight(
		["goblin", "wraith", "snitch", "golem", "oligarch"],
		"goblin",
		HAND,
		false
	))
	if not str(staged).begins_with("ok"):
		push_error("staging failed: " + staged)
		quit(1)
		return

	main.in_tutorial = false
	main.in_delve = true
	## Oligarch Enter upgrade feed already done — gift flag set so Spin tax can fire.
	for i in main.wheel.size():
		if typeof(main.wheel[i]) != TYPE_DICTIONARY:
			continue
		if str(main.wheel[i].get("card_id", "")) == "oligarch":
			main.wheel[i]["oligarch_gifted"] = true
			main.wheel[i]["silenced"] = false
	main.hp = 10
	main.blk = 0
	## Pre-Spin: ready, no face — hatch must be off.
	main.phase = "ready"
	main.facing_index = -1
	main._spin_inflight = false
	main._spin_entering = false
	main._walker_busy = false
	main._auto_spin_lock = false
	main._item_resolve_depth = 0
	main._item_hold = false
	if main.logic_qa != null:
		main.logic_qa.busy = false
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", false)
		main.wheel_view.busy = false
	_hide_playtest_chrome()
	main._refresh()
	for _f in 16:
		await process_frame

	print("EXPECT 01-before: mixed hotbar, no Wealth Tax hatch (phase ready)")
	_assert_no_tax_hatch("before")
	await _capture("oligarch-hatch-01-before-spin", design_abs)

	var oli: int = -1
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "oligarch":
			oli = i
			break
	if oli < 0:
		_fail("no oligarch seat")
		print("OLIGARCH_HATCH_FLOW_SHOTS_FAIL")
		quit(1)
		return
	main.set_meta("qa_spin_idx", oli)
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)

	Engine.time_scale = 8.0
	var spin_done := false
	var spin := func() -> void:
		await main._on_spin()
		spin_done = true
	spin.call()
	var t0: float = Time.get_ticks_msec() / 1000.0
	while not spin_done and (Time.get_ticks_msec() / 1000.0) - t0 < 60.0:
		if paused:
			paused = false
		await process_frame
	Engine.time_scale = 1.5
	for _s in 20:
		await process_frame
	_hide_playtest_chrome()
	main._refresh()
	for _s2 in 12:
		await process_frame

	print("EXPECT 02-after: Oligarch facing; Rare + Unique clear; below-bar seats hatched")
	print(
		"phase=", main.phase,
		" aura=", main._oligarch_aura_active(),
		" hi=", main._oligarch_highest_clickable_tier(),
		" face=", str(main.wheel[main.facing_index].get("card_id", "")) if main.facing_index >= 0 else "?"
	)
	if main.phase != "fighting":
		_fail("phase after spin=%s" % main.phase)
	if not main._oligarch_aura_active():
		_fail("aura inactive after spin")
	var hi: int = main._oligarch_highest_clickable_tier()
	if hi < 3:
		_fail("expected Rare bar hi>=3 got %s" % hi)
	else:
		_ok("tax_bar hi=%s (Rare / Blight Flight)" % hi)
	await _assert_card_hatch("blight_flight", false, "rare top of bar")
	await _assert_card_hatch("tithe_lantern", false, "unique exempt")
	for id in ["kiss_of_death", "spinning_top", "tesla_coil", "scary_mask", "grief_jar", "signpost", "shield", "helmet"]:
		await _assert_card_hatch(id, true, "below Rare bar")
	## Pixel-level: hatch-on vs hatch-off delta on locked plates; free Rare delta ~0.
	await process_frame
	RenderingServer.force_draw()
	await process_frame
	var frame_on: Image = get_root().get_viewport().get_texture().get_image()
	if frame_on == null:
		_fail("no frame for stroke count")
	else:
		await _capture_card_crop_3x(frame_on, "signpost", design_abs)
		await _capture_card_crop_3x(frame_on, "kiss_of_death", design_abs)
		await _capture("oligarch-hatch-02-after-spin", design_abs)
		## Force hatch off on locked seats, keep Rare untouched, then diff stroke ink.
		for id in ["signpost", "kiss_of_death"]:
			var c: Control = _card_for(id)
			if c != null and c.has_method("set_condition_unplayable"):
				c.set_condition_unplayable(false)
		for _f in 8:
			await process_frame
		RenderingServer.force_draw()
		await process_frame
		var frame_off: Image = get_root().get_viewport().get_texture().get_image()
		var rare_delta: int = _count_hatch_ink_delta(frame_on, frame_off, _card_for("blight_flight"))
		var sign_delta: int = _count_hatch_ink_delta(frame_on, frame_off, _card_for("signpost"))
		var kiss_delta: int = _count_hatch_ink_delta(frame_on, frame_off, _card_for("kiss_of_death"))
		print("stroke_delta rare=", rare_delta, " signpost=", sign_delta, " kiss=", kiss_delta)
		if rare_delta > 40:
			_fail("blight_flight free Rare hatch delta should be ~0 got %d" % rare_delta)
		else:
			_ok("rare_stroke_delta=%d" % rare_delta)
		if sign_delta < 120:
			_fail("signpost locked hatch delta needs strokes (>=120) got %d" % sign_delta)
		else:
			_ok("signpost_stroke_delta=%d" % sign_delta)
		if kiss_delta < 120:
			_fail("kiss_of_death locked hatch delta needs strokes (>=120) got %d" % kiss_delta)
		else:
			_ok("kiss_stroke_delta=%d" % kiss_delta)
		## Restore hatch for the cleared-phase shots below.
		main._sync_hotbar()
		main._refresh()
		for _r in 8:
			await process_frame

	## Clear: silence Oligarch (same as Defeat for aura — hatch must lift).
	for i in main.wheel.size():
		if typeof(main.wheel[i]) != TYPE_DICTIONARY:
			continue
		if str(main.wheel[i].get("card_id", "")) == "oligarch":
			main.wheel[i]["silenced"] = true
	main._sync_hotbar()
	main._refresh()
	for _c in 16:
		await process_frame
	_hide_playtest_chrome()

	print("EXPECT 03-cleared: Oligarch silenced; hatch gone from below-bar seats")
	if main._oligarch_aura_active():
		_fail("aura still active after silence")
	else:
		_ok("aura_cleared")
	for id in ["kiss_of_death", "spinning_top", "tesla_coil", "scary_mask", "signpost", "shield", "helmet", "blight_flight", "tithe_lantern"]:
		## Scary Mask may still hatch from its own off-lethal condition — check tax grey only.
		var it: Dictionary = _item(id)
		if it.is_empty():
			_fail("%s missing after silence" % id)
			continue
		if main._oligarch_tax_greys_item(it):
			_fail("%s still tax-grey after silence" % id)
	## Hatch from tax must be gone on seats that only had tax grey (not Mask/Tesla situational).
	for id in ["kiss_of_death", "spinning_top", "signpost", "shield", "helmet", "grief_jar"]:
		await _assert_card_hatch(id, false, "tax lifted")
	await _capture("oligarch-hatch-03-cleared", design_abs)

	Engine.time_scale = 1.0
	if fails.is_empty():
		print("OLIGARCH_HATCH_FLOW_SHOTS_OK")
		quit(0)
	else:
		print("OLIGARCH_HATCH_FLOW_SHOTS_FAIL count=", fails.size())
		quit(1)


func _item(id: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			return it
	return {}


func _card_for(id: String) -> Control:
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) != id:
			continue
		return main._hotbar_card_by_uid(int(it.get("uid", -1))) as Control
	return null


func _hatch_visible(card: Control) -> bool:
	if card == null:
		return false
	var hatch: Node = card.find_child("UnplayableHatch", true, false)
	if hatch == null or not (hatch is CanvasItem):
		return false
	return (hatch as CanvasItem).visible


func _hatch_layer_ok(card: Control) -> bool:
	## Catches the Chrome-under-art miss: hatch must be live, sized, and under a
	## Chrome that paints above the title/icon column.
	if card == null or not _hatch_visible(card):
		return false
	var hatch: Control = card.find_child("UnplayableHatch", true, false) as Control
	if hatch == null or hatch.size.x < 2.0 or hatch.size.y < 2.0:
		return false
	var chrome: Control = card.find_child("Chrome", true, false) as Control
	if chrome == null or chrome.z_index < 10:
		return false
	if hatch.get_parent() != chrome:
		return false
	return true


func _count_hatch_ink_delta(on_img: Image, off_img: Image, card: Control) -> int:
	## Pixels that got darker when hatch was on — isolates stroke+wash from plate art.
	if on_img == null or off_img == null or card == null:
		return 0
	var r: Rect2 = card.get_global_rect()
	if r.size.x < 8.0 or r.size.y < 8.0:
		return 0
	var hits := 0
	var y: int = int(r.position.y + 4.0)
	var y1: int = int(r.position.y + r.size.y - 4.0)
	var x0: int = int(r.position.x + 4.0)
	var x1: int = int(r.position.x + r.size.x - 4.0)
	while y <= y1:
		var x: int = x0
		while x <= x1:
			if (
				x >= 0 and y >= 0
				and x < on_img.get_width() and y < on_img.get_height()
				and x < off_img.get_width() and y < off_img.get_height()
			):
				var a: Color = on_img.get_pixel(x, y)
				var b: Color = off_img.get_pixel(x, y)
				## Hatch ink/wash darkens; require a real drop, not noise.
				if b.v - a.v >= 0.045 and a.v < 0.55:
					hits += 1
			x += 1
		y += 1
	return hits


func _capture_card_crop_3x(img: Image, id: String, design_abs: String) -> void:
	var card: Control = _card_for(id)
	if img == null or card == null:
		_fail("crop missing card %s" % id)
		return
	var r: Rect2 = card.get_global_rect()
	var x0: int = maxi(0, int(r.position.x) - 2)
	var y0: int = maxi(0, int(r.position.y) - 2)
	var ww: int = mini(img.get_width() - x0, int(r.size.x) + 4)
	var hh: int = mini(img.get_height() - y0, int(r.size.y) + 4)
	if ww < 8 or hh < 8:
		_fail("crop too small for %s" % id)
		return
	var crop: Image = img.get_region(Rect2i(x0, y0, ww, hh))
	crop.resize(ww * 3, hh * 3, Image.INTERPOLATE_NEAREST)
	var stem := "oligarch-hatch-02-%s-3x" % id
	var art := "%s/%s.png" % [ARTIFACTS, stem]
	var des := "%s/%s.png" % [design_abs, stem]
	crop.save_png(art)
	crop.save_png(des)
	print("WROTE ", art)
	print("WROTE ", des)


func _assert_card_hatch(id: String, want: bool, why: String) -> void:
	var it: Dictionary = _item(id)
	var card: Control = _card_for(id)
	if it.is_empty() or card == null:
		_fail("%s missing (%s)" % [id, why])
		return
	var on: bool = _hatch_visible(card)
	var greys: bool = main._oligarch_tax_greys_item(it)
	if want and not on:
		_fail("%s hatch missing (%s greys=%s cond=%s)" % [id, why, greys, card.get("_condition_unplayable")])
		return
	if want and on:
		if not _hatch_layer_ok(card):
			_fail("%s hatch flag on but layering wrong (%s chrome_z / size)" % [id, why])
			return
	if not want and on and greys:
		_fail("%s hatch still on from tax (%s)" % [id, why])
		return
	if not want and on and not greys:
		## Situational locks (Scary Mask off-lethal) may still hatch — OK if tax is off.
		_ok("%s hatch from non-tax lock (%s) — tax greys=false" % [id, why])
		return
	_ok("%s hatch=%s (%s)" % [id, on, why])


func _assert_no_tax_hatch(label: String) -> void:
	if main._oligarch_aura_active() and main.phase == "ready":
		## Aura can be true while Oligarch lives on the wheel, but greys need fighting + hi bar.
		pass
	for id in HAND:
		var it: Dictionary = _item(id)
		if it.is_empty():
			continue
		if main._oligarch_tax_greys_item(it):
			_fail("%s tax-grey before spin (%s)" % [id, label])
	_ok("no_tax_grey_%s" % label)


func _hide_playtest_chrome() -> void:
	for key in ["playtest_intro", "playtest_feedback", "playtest_tier", "playtest_hub"]:
		var n = main.get(key)
		if n is CanvasItem:
			(n as CanvasItem).visible = false


func _capture(stem: String, design_abs: String) -> void:
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	await process_frame
	var img: Image = get_root().get_viewport().get_texture().get_image()
	if img == null:
		_fail("no image for " + stem)
		return
	## Reject empty / near-black dummy captures.
	var sample: Color = img.get_pixel(img.get_width() / 2, img.get_height() / 2)
	var corner: Color = img.get_pixel(8, 8)
	if sample.v < 0.02 and corner.v < 0.02:
		_fail("capture looks empty/black for " + stem)
	var art := "%s/%s.png" % [ARTIFACTS, stem]
	var des := "%s/%s.png" % [design_abs, stem]
	img.save_png(art)
	img.save_png(des)
	print("WROTE ", art)
	print("WROTE ", des)
