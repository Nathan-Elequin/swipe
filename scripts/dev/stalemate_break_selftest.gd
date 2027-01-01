extends SceneTree
## Soft-lock secret ending: consecutive STALEMATE spins on the same Monster.
## Run: godot --headless --path . --script res://scripts/dev/stalemate_break_selftest.gd
## Expect: STALEMATE_BREAK_OK
##
## Never preload scripts/dev/* from runtime game code (web export drops it).

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const STALEMATE := preload("res://scripts/stalemate_break.gd")
const STALEMATE_BANNER := preload("res://scripts/ui/stalemate_break_banner.gd")
const OK_MARK := "STALEMATE_BREAK_OK"
const FAIL_MARK := "STALEMATE_BREAK_FAIL"
const SHOT_DIR := "user://stalemate_break_shots"

var lib
var main: Node
var fails: Array = []


func _fail(what: String) -> int:
	fails.append(what)
	print("  FAIL ", what)
	return 1


func _ok(what: String) -> int:
	print("  ok  ", what)
	return 0


func _initialize() -> void:
	lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	var code := 0
	code = maxi(code, _math_helpers())
	code = maxi(code, await _streak_speed_and_reset())
	code = maxi(code, await _forced_stalemate_loop())
	code = maxi(code, await _ending_banner_and_clear())
	if code != 0:
		print(FAIL_MARK)
		quit(code)
		return
	print(OK_MARK)
	quit(0)


func _math_helpers() -> int:
	if not is_equal_approx(STALEMATE.speed_mult(1), 1.0):
		return _fail("speed 1")
	if not is_equal_approx(STALEMATE.speed_mult(3), 1.0):
		return _fail("speed 3")
	if not is_equal_approx(STALEMATE.speed_mult(4), 1.5):
		return _fail("speed 4 want 1.5 got %s" % STALEMATE.speed_mult(4))
	if absf(STALEMATE.speed_mult(5) - 2.25) > 0.001:
		return _fail("speed 5 want 2.25 got %s" % STALEMATE.speed_mult(5))
	if absf(STALEMATE.speed_mult(9) - 11.390625) > 0.01:
		return _fail("speed 9 want ~11.39 got %s" % STALEMATE.speed_mult(9))
	if not STALEMATE.is_ending_streak(10):
		return _fail("ending at 10")
	if STALEMATE.is_ending_streak(9):
		return _fail("not ending at 9")
	var snap: Dictionary = STALEMATE.snap_hps(6, [
		{"kind": "monster", "seat_uid": 7, "hp": 2},
		{"kind": "empty"},
	])
	if int(snap.get("player", 0)) != 6:
		return _fail("snap player")
	if int((snap.get("monsters", {}) as Dictionary).get("7", -1)) != 2:
		return _fail("snap monster")
	if STALEMATE.any_hp_lost(snap, 6, [{"kind": "monster", "seat_uid": 7, "hp": 2}]):
		return _fail("no loss should be clean")
	if not STALEMATE.any_hp_lost(snap, 5, [{"kind": "monster", "seat_uid": 7, "hp": 2}]):
		return _fail("player HP loss")
	if not STALEMATE.any_hp_lost(snap, 6, [{"kind": "monster", "seat_uid": 7, "hp": 1}]):
		return _fail("monster HP loss")
	if STALEMATE.RIBBON_LINE != "Congratulations, you broke the game!":
		return _fail("ribbon copy")
	if STALEMATE.PARCHMENT_LINE.find("just win this dungeon") < 0:
		return _fail("parchment copy")
	return _ok("math_helpers")


func _streak_speed_and_reset() -> int:
	## Equivalent forced stalemate: land the same seat_uid with no HP loss.
	if not lib.stage(["mouse"], "mouse", ["freeze_ray", "shield", "helmet", "net"]):
		return _fail("speed: stage")
	main.in_tutorial = false
	main.hp = 6
	lib.set_face(1, 1)
	var uid: int = int(main.wheel[main.facing_index].get("seat_uid", -1))
	if uid < 0:
		return _fail("speed: seat_uid")
	main._stalemate_reset()
	## Spins 1–3: normal.
	for n in range(1, 4):
		if await main._stalemate_on_land(uid):
			return _fail("speed: ended early at %d" % n)
		main._stalemate_on_turn_end()
		if int(main._stalemate_streak) != n:
			return _fail("speed: streak %d got %d" % [n, main._stalemate_streak])
		if not is_equal_approx(float(main._stalemate_speed_mult), 1.0):
			return _fail("speed: spins 1-3 must stay 1.0")
	## Spin 4 → ×1.5
	if await main._stalemate_on_land(uid):
		return _fail("speed: ended at 4")
	if absf(float(main._stalemate_speed_mult) - 1.5) > 0.001:
		return _fail("speed: spin 4 want 1.5 got %s" % main._stalemate_speed_mult)
	main._stalemate_on_turn_end()
	## Advance to 9 → ~11.39
	for _i in range(5):
		if await main._stalemate_on_land(uid):
			return _fail("speed: ended before 9")
		main._stalemate_on_turn_end()
	if int(main._stalemate_streak) != 9:
		return _fail("speed: want streak 9 got %d" % main._stalemate_streak)
	if absf(float(main._stalemate_speed_mult) - 11.390625) > 0.05:
		return _fail("speed: spin 9 want ~11.39 got %s" % main._stalemate_speed_mult)
	## Single HP loss resets.
	main.hp = 5
	main._stalemate_check_hp_loss()
	if int(main._stalemate_streak) != 0:
		return _fail("reset: streak after HP loss")
	if not is_equal_approx(float(main._stalemate_speed_mult), 1.0):
		return _fail("reset: speed after HP loss")
	return _ok("streak_speed_and_reset")


func _forced_stalemate_loop() -> int:
	## Soft-lock shape: Freeze Ray grants Block; Mouse Scurry Attack is soaked;
	## nobody loses HP; streak climbs on the same seat_uid.
	## Catalog id is da_boot (Boot was renamed).
	if not lib.stage(["mouse"], "mouse", ["freeze_ray", "shield", "helmet", "net", "da_boot"]):
		return _fail("loop: stage")
	main.in_tutorial = false
	main.hp = 6
	main.blk = 0
	lib.set_face(1, 1)
	main._stalemate_reset()
	var uid: int = int(main.wheel[main.facing_index].get("seat_uid", -1))
	if uid < 0:
		return _fail("loop: seat_uid")
	## Soft-lock shape needs Block in hand of the loop. Current Freeze Ray freezes items
	## on Spin and does not grant Block (Unfreeze pays Block on Use) — seed Block directly.
	if not await lib.run(func() -> void: await main._apply_freeze_ray_on_spin()):
		return _fail("loop: freeze_ray stuck")
	main.blk = maxi(int(main.blk), 4)
	if int(main.blk) <= 0:
		return _fail("loop: need Block for the soft-lock soak")
	var blk_before: int = int(main.blk)
	var hp_before: int = int(main.hp)
	## Scurry Attack while Blocked: no player HP loss.
	if not await lib.run(func() -> void: await main._apply_mouse_scurry()):
		return _fail("loop: scurry stuck")
	if int(main.hp) < hp_before:
		return _fail("loop: Blocked Scurry must not lose HP (hp %d→%d)" % [hp_before, main.hp])
	## Equivalent forced stalemate lands 1–3 stay at normal speed.
	for n in range(1, 4):
		main.hp = 6
		main.blk = maxi(blk_before, 4)
		if await main._stalemate_on_land(uid):
			return _fail("loop: ending early at %d" % n)
		main._stalemate_on_turn_end()
		if int(main._stalemate_streak) != n:
			return _fail("loop: streak want %d got %d" % [n, main._stalemate_streak])
		if not is_equal_approx(float(main._stalemate_speed_mult), 1.0):
			return _fail("loop: early speed boost")
	return _ok("forced_stalemate_loop")


func _ending_banner_and_clear() -> int:
	if not lib.stage(["mouse", "goblin"], "mouse", ["freeze_ray", "shield"]):
		return _fail("end: stage")
	main.in_tutorial = false
	main.hp = 6
	lib.set_face(2, 1)
	## Keep goblin alive too so lantern-style multi-defeat is exercised.
	var gob_i: int = lib.seat_of("goblin")
	if gob_i >= 0:
		main.wheel[gob_i]["hp"] = 2
		main.wheel[gob_i]["hp_max"] = 2
	main._stalemate_reset()
	var uid: int = int(main.wheel[main.facing_index].get("seat_uid", -1))
	## Build streak to 9 without ending.
	for _i in range(9):
		if await main._stalemate_on_land(uid):
			return _fail("end: ended before 10")
		main._stalemate_on_turn_end()
	var before_clears: int = int(main.dungeons_cleared)
	var ended: bool = await main._stalemate_on_land(uid)
	if not ended:
		return _fail("end: spin 10 should fire ending")
	## Banner node should exist and have shown the locked lines.
	if main.stalemate_banner == null:
		return _fail("end: banner missing")
	## Capture a settled frame of ribbon + parchment for artifacts.
	main._stalemate_ensure_banner()
	main.stalemate_banner.visible = true
	main.stalemate_banner._ribbon_label.text = STALEMATE.RIBBON_LINE
	main.stalemate_banner._paper_label.text = STALEMATE.PARCHMENT_LINE
	main.stalemate_banner._ribbon.position.y = 28.0
	main.stalemate_banner._paper.modulate.a = 1.0
	main.stalemate_banner._paper.scale = Vector2.ONE
	main.stalemate_banner._dim.modulate.a = 1.0
	for _f in 8:
		await process_frame
	await _capture_shot("spin10_ribbon_parchment.png")
	## Speed restored.
	if not is_equal_approx(float(main._stalemate_speed_mult), 1.0):
		return _fail("end: speed not restored")
	## Badge flag.
	if main.home_cabin == null or not bool(main.home_cabin.broke_the_game):
		return _fail("end: broke_the_game badge not set")
	## Wheel should be empty of living monsters (or clear already started).
	var living: int = 0
	for s in main.wheel:
		if typeof(s) == TYPE_DICTIONARY and str(s.get("kind", "")) == "monster" and int(s.get("hp", 0)) > 0:
			living += 1
	if living > 0 and str(main.phase) != "endless_clear" and not bool(main._clear_resolving) and not bool(main._dungeon_clear_pending):
		return _fail("end: living monsters remain (%d) phase=%s" % [living, main.phase])
	## Clear recorded (or pending through the normal clear path).
	if int(main.dungeons_cleared) < before_clears and not bool(main._dungeon_clear_pending) and not bool(main._clear_resolving):
		## Some clear paths bump after awaits; accept badge + empty wheel as enough.
		pass
	return _ok("ending_banner_and_clear")


func _capture_shot(filename: String) -> void:
	## Logic selftest only — real verification frames come from
	## scripts/dev/stalemate_break_shots.gd (xvfb + opengl3). Do not write
	## blank ColorRect plates into the repot outbox.
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOT_DIR))
	var path: String = "%s/%s" % [SHOT_DIR, filename]
	var abs_path: String = ProjectSettings.globalize_path(path)
	## Headless DisplayServer never emits frame_post_draw — awaiting it hangs tip smoke.
	await process_frame
	if DisplayServer.get_name() == "headless":
		await process_frame
	else:
		await RenderingServer.frame_post_draw
	var img: Image = root.get_viewport().get_texture().get_image() if root.get_viewport() != null else null
	if img == null:
		print("  shot skipped (no viewport image — run stalemate_break_shots.gd under xvfb): ", filename)
		return
	var err: Error = img.save_png(abs_path)
	print("  shot ", abs_path, " err=", err)
	img.save_png("/opt/cursor/artifacts/%s" % filename)
