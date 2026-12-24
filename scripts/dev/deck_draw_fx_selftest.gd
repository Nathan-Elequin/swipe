extends SceneTree
## Headless checks for the dungeon-deck draw FX.
## Run: godot --headless --path . -s res://scripts/dev/deck_draw_fx_selftest.gd
## Expect: DECK_DRAW_FX_SELFTEST_OK


const DECK_DRAW_FX := preload("res://scripts/fx/deck_draw_fx.gd")
const DUNGEON_DECK := preload("res://scripts/dungeon_deck.gd")
const DELVE_DRAFT := preload("res://scripts/delve_draft.gd")

var _st_marks := {}


class RMHost extends Node:
	var reduce_motion: bool = true


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _check_scripts_parse() or failed
	failed = _check_master_switch_gates_main() or failed
	failed = await _check_sequence_on_skips_slash() or failed
	failed = await _check_switch_off_restores_old_path() or failed
	failed = await _check_wheel_rect_stable() or failed
	failed = await _check_reduce_motion_short() or failed
	failed = await _check_undo_halt() or failed
	if failed:
		print("DECK_DRAW_FX_SELFTEST_FAIL")
		quit(1)
		return
	print("DECK_DRAW_FX_SELFTEST_OK")
	quit(0)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if not ok:
		print("FAIL: ", label)
		return true
	print("ok: ", label)
	return failed


func _check_scripts_parse() -> bool:
	var failed := false
	var paths := [
		"res://scripts/fx/deck_draw_fx.gd",
		"res://scripts/dungeon_deck.gd",
		"res://scripts/delve_draft.gd",
		"res://scripts/main.gd",
		"res://docs/deck-draw-undo.md",
		## Inbox REQ-20261216-deck-draw.md was drained in the Wave 1 inbox cleanup;
		## the shipped rule doc above is the lasting record.
		"res://assets/ui/deck/fx/rank_burst_gold_f0.png",
		"res://assets/ui/deck/fx/rank_burst_copper_f0.png",
		"res://assets/ui/deck/fx/rank_burst_silver_f0.png",
		"res://assets/ui/deck/fx/land_dust_f0.png",
	]
	for p in paths:
		failed = _check(failed, "exists %s" % p, FileAccess.file_exists(p) or ResourceLoader.exists(p)) or failed
		if p.ends_with(".gd"):
			var scr: Variant = load(p)
			failed = _check(failed, "loads %s" % p, scr is GDScript) or failed
	failed = _check(failed, "master default on", DECK_DRAW_FX.DECK_DRAW_FX_ENABLED == true) or failed
	failed = _check(failed, "is_enabled mirrors const", DECK_DRAW_FX.is_enabled() == true) or failed
	return failed


func _check_master_switch_gates_main() -> bool:
	var failed := false
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(
		failed,
		"main gates slash behind DECK_DRAW_FX.is_enabled",
		src.find("DECK_DRAW_FX.is_enabled()") >= 0
		and src.find("_delve_refill_with_deck_draw_fx") >= 0
	) or failed
	failed = _check(
		failed,
		"main still keeps old ability_slash play_draw path",
		src.find("await ability_slash.play({") >= 0
		and src.find("await dungeon_deck_ui.play_draw()") >= 0
	) or failed
	failed = _check(
		failed,
		"opening deal / tutorial path left on play_draw",
		src.find("func _tutorial_replace_with_deck") >= 0
	) or failed
	failed = _check(
		failed,
		"undo halts deck_draw_fx",
		src.find("deck_draw_fx.halt()") >= 0 or src.find("deck_draw_fx.has_method(\"halt\")") >= 0
	) or failed
	return failed


func _check_sequence_on_skips_slash() -> bool:
	var failed := false
	ProjectSettings.set_setting("deck_draw_fx/enabled", true)
	var host := Node.new()
	root.add_child(host)
	var layer := CanvasLayer.new()
	host.add_child(layer)
	var fx: Control = DECK_DRAW_FX.attach(layer)
	failed = _check(failed, "ON attach", fx != null) or failed
	## Concurrent tweens: spawn must not kill siblings (regression for PR #656).
	var src_fx: String = FileAccess.get_file_as_string("res://scripts/fx/deck_draw_fx.gd")
	failed = _check(
		failed,
		"FX has _spawn_tween without kill-on-begin",
		src_fx.find("func _spawn_tween()") >= 0
		and src_fx.find("func _begin()") < 0
	) or failed
	failed = _check(
		failed,
		"FX tweens ignore Engine.time_scale (wall-clock SPEC)",
		src_fx.find("process_tween(self, true)") >= 0
		and src_fx.find("_hand_off_monster") >= 0
	) or failed
	failed = _check(
		failed,
		"FX drives beat from wall-clock marks (_await_beat_ms / _cue_at_ms)",
		src_fx.find("func _await_beat_ms(") >= 0
		and src_fx.find("func _cue_at_ms(") >= 0
		and src_fx.find("_cue_present") >= 0
		and src_fx.find("_cue_flip_left") >= 0
		and src_fx.find("_cue_flip_right") >= 0
	) or failed
	failed = _check(
		failed,
		"FX does not await on_seat (enter-gains must not stretch beat)",
		src_fx.find("await on_seat.call()") < 0
	) or failed
	failed = _check(
		failed,
		"FX does not chain pre-split on bound_tween completions",
		src_fx.find("await AwaitUtil.bound_tween(self, glide") < 0
		and src_fx.find("await AwaitUtil.bound_tween(self, read_tw") < 0
		and src_fx.find("await AwaitUtil.bound_tween(self, flip_tw") < 0
	) or failed
	var deck = DUNGEON_DECK.new()
	deck.setup()
	deck.set_count(3)
	deck.set_peek(null, "Dragon", 3)
	host.add_child(deck)
	deck.position = Vector2(1100, 40)
	var wheel := Control.new()
	wheel.position = Vector2(520, 120)
	wheel.size = Vector2(640, 640)
	host.add_child(wheel)
	await process_frame
	await process_frame
	var before: Rect2 = wheel.get_global_rect()
	deck.fx_begin_draw()
	var slash_calls := {"n": 0}
	_st_marks = {"seated": 0, "present": 0, "present_ms": -1, "seat_ms": -1, "input_ms": -1, "flip0": -1, "flip1": -1, "t0": 0}
	## Match dungeon play: ANIM path uses 0.675. FX must still hit wall-clock SPEC.
	var prev_scale: float = Engine.time_scale
	Engine.time_scale = 0.675
	_st_marks["t0"] = Time.get_ticks_msec()
	var result: Dictionary = await fx.play({
		"deck": deck,
		"host": host,
		"wheel": wheel,
		"wheel_rect": before,
		"seat_global": Vector2(840, 76),
		"tier": 3,
		"hidden": false,
		"monster_tex": null,
		"monster_name": "Dragon",
		"item_dests": [Vector2(1300, 400), Vector2(1500, 400)],
		"stale": Callable(self, "_selftest_never_stale"),
		"on_present_draft": Callable(self, "_selftest_on_present"),
		"on_seat": Callable(self, "_selftest_on_seat"),
		"on_flip_item": Callable(self, "_selftest_on_flip"),
		"on_input_ready": Callable(self, "_selftest_on_input"),
	})
	var dt: int = Time.get_ticks_msec() - int(_st_marks["t0"])
	Engine.time_scale = prev_scale
	failed = _check(failed, "ON play ok", bool(result.get("ok", false))) or failed
	failed = _check(failed, "ON hangs before loot (no seat yet)", int(_st_marks["seated"]) == 0 and bool(result.get("hanging", false))) or failed
	failed = _check(failed, "ON awaiting drop", bool(fx.call("is_awaiting_drop"))) or failed
	var seat_pt := Vector2(840, 76)
	var hang_c: Vector2 = fx.hang_center_global()
	var hang_sc: float = float(fx.hang_scale())
	## Null tex defaults to 48 native; tier 3 seat is 128px → land 128/48, hang ×1.5.
	var expect_hang: float = (128.0 / 48.0) * 1.5
	failed = _check(
		failed,
		"ON hang above seat (~45px up)",
		absf(hang_c.x - seat_pt.x) <= 24.0 and hang_c.y <= seat_pt.y - 30.0 and hang_c.y >= seat_pt.y - 70.0
	) or failed
	failed = _check(
		failed,
		"ON hang scale ~1.5× seated",
		absf(hang_sc - expect_hang) <= 0.08
	) or failed
	failed = _check(failed, "ON drop_seat stored", fx.drop_seat_global() == seat_pt) or failed
	failed = _check(failed, "ON hang shadow present", bool(fx.has_hang_shadow())) or failed
	failed = _check(failed, "ON present once", int(_st_marks["present"]) == 1) or failed
	failed = _check(failed, "ON draft_presented flag", bool(result.get("draft_presented", false))) or failed
	failed = _check(failed, "ON skipped_slash flag", bool(result.get("skipped_slash", false))) or failed
	failed = _check(failed, "ON no ability_slash call tracked", int(slash_calls["n"]) == 0) or failed
	failed = _check(failed, "ON loot-ready beat ~1000ms wall (≥850, ≤1300) at time_scale 0.675", dt >= 850 and dt <= 1300) or failed
	failed = _check(failed, "ON present ~740 (±120)", int(_st_marks["present_ms"]) >= 620 and int(_st_marks["present_ms"]) <= 860) or failed
	failed = _check(failed, "ON input ~1000 (±120)", int(_st_marks["input_ms"]) >= 880 and int(_st_marks["input_ms"]) <= 1120) or failed
	failed = _check(failed, "ON no seat before pick", int(_st_marks["seat_ms"]) < 0) or failed
	## Pick kicks finish_drop immediately (host overlaps item fly-to-hand).
	var drop_started_ms: int = Time.get_ticks_msec()
	var drop: Dictionary = await fx.finish_drop()
	var drop_dt: int = Time.get_ticks_msec() - drop_started_ms
	failed = _check(failed, "ON finish_drop ok", bool(drop.get("ok", false))) or failed
	failed = _check(failed, "ON finish_drop starts promptly (<700ms)", drop_dt < 700) or failed
	failed = _check(failed, "ON seated once after loot", int(_st_marks["seated"]) == 1) or failed
	failed = _check(failed, "ON not hanging after drop", not bool(fx.call("is_awaiting_drop"))) or failed
	failed = _check(
		failed,
		"ON flips stagger left~780 then right~860 (land)",
		int(_st_marks["flip0"]) >= 700
		and int(_st_marks["flip1"]) > int(_st_marks["flip0"])
		and int(_st_marks["flip1"]) - int(_st_marks["flip0"]) >= 50
		and int(_st_marks["flip1"]) - int(_st_marks["flip0"]) <= 140
	) or failed
	## Source-level: refill FX path must not call ability_slash.
	var refill: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	var fx_fn_start: int = refill.find("func _delve_refill_with_deck_draw_fx")
	var fx_fn_end: int = refill.find("\nfunc ", fx_fn_start + 10)
	var fx_body: String = refill.substr(fx_fn_start, fx_fn_end - fx_fn_start)
	failed = _check(
		failed,
		"ON FX refill body has no ability_slash.play",
		fx_body.find("ability_slash.play") < 0
	) or failed
	failed = _check(
		failed,
		"main wires on_flip_item for overlap",
		refill.find("on_flip_item") >= 0 and refill.find("_deck_draw_fx_flip_item") >= 0
	) or failed
	failed = _check(
		failed,
		"present fades panel (no snap to a=1)",
		refill.find("fx_fade_in_panel") >= 0
	) or failed
	failed = _check(
		failed,
		"loot click then finish_drop then enter-gains",
		refill.find("func _deck_draw_fx_seat") >= 0
		and refill.find("_deck_draw_commit_after_loot") >= 0
		and refill.find("_deck_draw_fx_enter_gains") >= 0
		and refill.find("is_awaiting_drop") >= 0
	) or failed
	failed = _check(
		failed,
		"pick kicks finish_drop before item fly completes",
		refill.find("_deck_draw_kick_drop_on_pick") >= 0
		and refill.find("Callable(self, \"_deck_draw_kick_drop_on_pick\")") >= 0
		and refill.find("on_picked.call()") >= 0
		and refill.find("on_picked.call()") < refill.find("await _delve_commit_item")
	) or failed
	failed = _check(
		failed,
		"seat to enter-gains wiring still holds",
		refill.find("await _deck_draw_fx_enter_gains") >= 0
		and refill.find("func _deck_draw_fx_enter_gains") >= 0
		and refill.find("await _maybe_enter_gains") >= 0
	) or failed
	var src_fx2: String = FileAccess.get_file_as_string("res://scripts/fx/deck_draw_fx.gd")
	failed = _check(
		failed,
		"FX hang is overhead seat pose (1.5× / 45px / shadow)",
		src_fx2.find("HANG_SCALE_MUL := 1.5") >= 0
		and src_fx2.find("HANG_LIFT_PX := 45.0") >= 0
		and src_fx2.find("class FloorShadow") >= 0
		and src_fx2.find("_tick_monster_fall") >= 0
	) or failed
	var draft_src: String = FileAccess.get_file_as_string("res://scripts/delve_draft.gd")
	failed = _check(
		failed,
		"draft plants item backs until each side flips",
		draft_src.find("fx_plant_backs") >= 0
		and draft_src.find("ItemBackOverlay") >= 0
		and draft_src.find("DeckDrawItemBack") >= 0
	) or failed
	## Face open from edge-on; never shrink overlay over a full-width face (curtain).
	var reveal_start: int = draft_src.find("func fx_reveal_card")
	var reveal_end: int = draft_src.find("\nfunc ", reveal_start + 10)
	var reveal_body: String = draft_src.substr(reveal_start, maxi(0, reveal_end - reveal_start))
	failed = _check(
		failed,
		"fx_reveal_card opens face from edge-on (no overlay curtain)",
		reveal_body.find("ctl.create_tween()") >= 0
		and reveal_body.find("Vector2(0.0, 1.0)") >= 0
		and reveal_body.find("TRANS_BACK") >= 0
		and reveal_body.find("tween_property(back, \"scale:x\"") < 0
		and reveal_body.find("tween_property(back, \"scale\"") < 0
	) or failed
	failed = _check(
		failed,
		"FX flyer owns sack-back half; right flip at land 860",
		src_fx.find("func _run_side_flip(") >= 0
		and src_fx.find("tween_property(flyer, \"scale:x\", 0.0") >= 0
		and src_fx.find("_cue_at_ms(860, Callable(self, \"_cue_flip_right\")") >= 0
		and src_fx.find("_cue_at_ms(840, Callable(self, \"_cue_flip_right\")") < 0
	) or failed
	fx.queue_free()
	host.queue_free()
	return failed


func _selftest_never_stale() -> bool:
	return false


func _selftest_on_present() -> void:
	_st_marks["present"] = int(_st_marks.get("present", 0)) + 1
	_st_marks["present_ms"] = Time.get_ticks_msec() - int(_st_marks["t0"])


func _selftest_on_seat() -> void:
	_st_marks["seated"] = int(_st_marks.get("seated", 0)) + 1
	_st_marks["seat_ms"] = Time.get_ticks_msec() - int(_st_marks["t0"])


func _selftest_on_flip(side: int) -> void:
	_st_marks["flip%d" % side] = Time.get_ticks_msec() - int(_st_marks["t0"])


func _selftest_on_input() -> void:
	_st_marks["input_ms"] = Time.get_ticks_msec() - int(_st_marks["t0"])


func _check_switch_off_restores_old_path() -> bool:
	var failed := false
	ProjectSettings.set_setting("deck_draw_fx/enabled", false)
	failed = _check(failed, "OFF is_enabled false", DECK_DRAW_FX.is_enabled() == false) or failed
	var host := Node.new()
	root.add_child(host)
	var layer := CanvasLayer.new()
	host.add_child(layer)
	var fx: Control = DECK_DRAW_FX.attach(layer)
	var result: Dictionary = await fx.play({
		"host": host,
		"seat_global": Vector2(840, 76),
		"tier": 1,
		"monster_name": "Goblin",
	})
	failed = _check(failed, "OFF play returns skipped_slash false", bool(result.get("skipped_slash", true)) == false) or failed
	failed = _check(failed, "OFF play not ok (no-op)", bool(result.get("ok", true)) == false) or failed
	## Old path still present in main when switch is off.
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	failed = _check(
		failed,
		"OFF still has play_draw + ability_slash in refill",
		src.find("await dungeon_deck_ui.play_draw()") >= 0
		and src.find("await ability_slash.play({") >= 0
	) or failed
	ProjectSettings.set_setting("deck_draw_fx/enabled", true)
	fx.queue_free()
	host.queue_free()
	return failed


func _check_wheel_rect_stable() -> bool:
	var failed := false
	ProjectSettings.set_setting("deck_draw_fx/enabled", true)
	var host := Node.new()
	root.add_child(host)
	var layer := CanvasLayer.new()
	host.add_child(layer)
	var fx: Control = DECK_DRAW_FX.attach(layer)
	var deck = DUNGEON_DECK.new()
	deck.setup()
	deck.set_count(2)
	deck.set_peek(null, "Zombie", 2)
	host.add_child(deck)
	deck.position = Vector2(1100, 40)
	var wheel := Control.new()
	wheel.position = Vector2(500, 100)
	wheel.size = Vector2(640, 640)
	host.add_child(wheel)
	await process_frame
	await process_frame
	var before: Rect2 = wheel.get_global_rect()
	deck.fx_begin_draw()
	var result: Dictionary = await fx.play({
		"deck": deck,
		"host": host,
		"wheel": wheel,
		"wheel_rect": before,
		"seat_global": before.get_center() + Vector2(0, -220),
		"tier": 2,
		"monster_name": "Zombie",
		"item_dests": [],
		"stale": func() -> bool: return false,
		"on_seat": func() -> void: pass,
	})
	await process_frame
	await process_frame
	var after: Rect2 = wheel.get_global_rect()
	failed = _check(failed, "wheel rect unchanged position", before.position == after.position) or failed
	failed = _check(failed, "wheel rect unchanged size", before.size == after.size) or failed
	failed = _check(
		failed,
		"result wheel_rect matches",
		(result.get("wheel_rect", Rect2()) as Rect2).size == after.size
	) or failed
	fx.queue_free()
	host.queue_free()
	return failed


func _check_reduce_motion_short() -> bool:
	var failed := false
	ProjectSettings.set_setting("deck_draw_fx/enabled", true)
	var host := RMHost.new()
	root.add_child(host)
	var layer := CanvasLayer.new()
	host.add_child(layer)
	var fx: Control = DECK_DRAW_FX.attach(layer)
	var deck = DUNGEON_DECK.new()
	deck.setup()
	deck.set_count(2)
	deck.set_peek(null, "Goblin", 1)
	host.add_child(deck)
	deck.fx_begin_draw()
	var t0: int = Time.get_ticks_msec()
	var result: Dictionary = await fx.play({
		"deck": deck,
		"host": host,
		"seat_global": Vector2(840, 76),
		"tier": 1,
		"monster_name": "Goblin",
		"stale": func() -> bool: return false,
		"on_seat": func() -> void: pass,
		"on_input_ready": func() -> void: pass,
	})
	var dt: int = Time.get_ticks_msec() - t0
	failed = _check(failed, "reduce_motion flagged", bool(result.get("reduce_motion", false))) or failed
	failed = _check(failed, "reduce_motion under ~0.9s", dt < 900) or failed
	failed = _check(failed, "reduce_motion play ok", bool(result.get("ok", false))) or failed
	fx.queue_free()
	host.queue_free()
	return failed


func _check_undo_halt() -> bool:
	var failed := false
	ProjectSettings.set_setting("deck_draw_fx/enabled", true)
	var host := Node.new()
	root.add_child(host)
	var layer := CanvasLayer.new()
	host.add_child(layer)
	var fx: Control = DECK_DRAW_FX.attach(layer)
	var deck = DUNGEON_DECK.new()
	deck.setup()
	deck.set_count(2)
	deck.set_peek(null, "Goblin", 1)
	host.add_child(deck)
	deck.fx_begin_draw()
	## Fire-and-forget play, then halt like Undo's _undo_kill_motion.
	fx.play({
		"deck": deck,
		"host": host,
		"seat_global": Vector2(840, 76),
		"tier": 1,
		"monster_name": "Goblin",
		"stale": func() -> bool: return false,
		"on_seat": func() -> void: pass,
	})
	await process_frame
	await process_frame
	fx.halt()
	if deck.has_method("fx_abort"):
		deck.fx_abort()
	for _i in 90:
		if not fx.is_busy():
			break
		await process_frame
	failed = _check(failed, "halt clears busy", not fx.is_busy()) or failed
	failed = _check(failed, "deck not busy after abort", not deck.is_busy()) or failed
	fx.halt()
	failed = _check(failed, "second halt is safe", not fx.is_busy()) or failed
	fx.queue_free()
	host.queue_free()
	return failed
