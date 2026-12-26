extends SceneTree
## Round 2 Lane B — item FX + safe wheel micro-juice + dungeon beats selftest.
## Asserts helpers/methods exist, Reduce Motion guards, SPIN_DURATION == 1.56,
## and wheel_view position/size/scale stay byte-identical across hook/spin/coin paths.
## Run: godot --headless --path . --script res://scripts/dev/anim_r2_items_selftest.gd


const JUICE := preload("res://scripts/fx/juice_combat.gd")
const JUICE_ITEMS := preload("res://scripts/fx/juice_items.gd")
const BOSS_WHEEL := preload("res://scripts/boss_wheel.gd")
const HOOK_FX := preload("res://scripts/hook_fx.gd")
const PLAYER_STAGE := preload("res://scripts/player_stage.gd")
const SPEECH := preload("res://scripts/speech_bubble.gd")
const ITEM_CARD := preload("res://scripts/item_card.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	failed = _check_helpers() or failed
	failed = _check_methods_exist() or failed
	failed = _check_reduce_motion_guards() or failed
	failed = _check_wheel_spin_untouched() or failed
	failed = (await _check_wheel_layout_stable()) or failed
	failed = _check_no_engine_timescale_writes() or failed
	failed = _check_hook_no_wheel_move() or failed
	if failed:
		print("anim_r2_items_selftest: FAIL")
		quit(1)
		return
	print("anim_r2_items_selftest: OK")
	quit(0)


func _check(failed: bool, name: String, ok: bool) -> bool:
	if ok:
		print("  ok  ", name)
		return failed
	print("  FAIL ", name)
	return true


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func _check_helpers() -> bool:
	var failed := false
	failed = _check(failed, "JuiceItems.coin_flip exists", (JUICE_ITEMS as Script).has_method("coin_flip")) or failed
	failed = _check(failed, "JuiceItems.grief_tear_mote exists", (JUICE_ITEMS as Script).has_method("grief_tear_mote")) or failed
	failed = _check(failed, "JuiceItems.swear_jar_grow_fx exists", (JUICE_ITEMS as Script).has_method("swear_jar_grow_fx")) or failed
	failed = _check(failed, "JuiceItems.bell_shockwaves exists", (JUICE_ITEMS as Script).has_method("bell_shockwaves")) or failed
	failed = _check(failed, "JuiceCombat.bezier2 exists", (JUICE as Script).has_method("bezier2")) or failed
	failed = _check(failed, "JuiceCombat.reduce_motion_on exists", (JUICE as Script).has_method("reduce_motion_on")) or failed
	var mid: Vector2 = JUICE.bezier2(Vector2.ZERO, Vector2(0, -48), Vector2(100, 0), 0.5)
	failed = _check(failed, "bezier2 arc mid is above chord", mid.y < 0.0 and mid.x > 0.0) or failed
	return failed


func _check_methods_exist() -> bool:
	var failed := false
	var checks := {
		"res://scripts/boss_wheel.gd": [
			"var _ptr_kick",
			"var _win_rim_t",
			"func _arm_win_rim(",
			"func _draw_win_rim(",
			"_shroud_wave",
			"shroud_shuffle_wave_f",
			"_draw_move_hint",
		],
		"res://scripts/hook_fx.gd": [
			"_sag = v",
			"hit_feedback",
			"Never move wheel_view",
		],
		"res://scripts/main.gd": [
			"JUICE_ITEMS",
			"arc_sign",
			"spin_turns",
			"coin_flip",
			"play_helm_turn",
			"bell_shockwaves",
			"_play_grief_jar_card_fx",
		],
		"res://scripts/item_card.gd": [
			"func play_helm_turn(",
			"_play_sai_ghosts",
			"Vector2(1.22, 1.22)",
		],
		"res://scripts/player_stage.gd": [
			"var _squash",
			"var _white",
			"var _kick_x",
			"_arm_state_juice",
		],
		"res://scripts/speech_bubble.gd": [
			"_present_tw",
			"_kill_present_tw",
			"TWEEN_PAUSE_PROCESS",
		],
		"res://scripts/fx/juice_items.gd": [
			"class_name JuiceItems",
			"func coin_flip(",
			"func grief_tear_mote(",
			"func swear_jar_grow_fx(",
			"func bell_shockwaves(",
		],
	}
	for path in checks.keys():
		var src: String = _src(path)
		failed = _check(failed, "%s readable" % path.get_file(), src != "") or failed
		for needle in checks[path]:
			failed = _check(failed, "%s has %s" % [path.get_file(), needle], src.find(needle) >= 0) or failed
	# Hook must NOT tween wheel_view.global_position.
	var hook_src: String = _src("res://scripts/hook_fx.gd")
	failed = _check(
		failed,
		"hook_fx never tweens wheel global_position",
		hook_src.find('tween_property(wheel, "global_position"') < 0
		and hook_src.find('tween_property(wheel, "position"') < 0
	) or failed
	return failed


func _check_reduce_motion_guards() -> bool:
	var failed := false
	for path in [
		"res://scripts/boss_wheel.gd",
		"res://scripts/hook_fx.gd",
		"res://scripts/item_card.gd",
		"res://scripts/player_stage.gd",
		"res://scripts/speech_bubble.gd",
		"res://scripts/fx/juice_items.gd",
		"res://scripts/main.gd",
	]:
		var src: String = _src(path)
		failed = _check(
			failed,
			"%s mentions reduce_motion" % path.get_file(),
			src.find("reduce_motion") >= 0
		) or failed
	# Pointer bob RM: bob = 3.0 constant path present.
	var wheel_src: String = _src("res://scripts/boss_wheel.gd")
	failed = _check(
		failed,
		"boss_wheel pointer RM keeps bob at 3.0",
		wheel_src.find("var bob: float = 3.0") >= 0
		and wheel_src.find("reduce_motion_on(self)") >= 0
	) or failed
	return failed


func _check_wheel_spin_untouched() -> bool:
	var failed := false
	var src: String = _src("res://scripts/boss_wheel.gd")
	failed = _check(failed, "SPIN_DURATION is 1.56", src.find("const SPIN_DURATION := 1.56") >= 0) or failed
	failed = _check(
		failed,
		"spin tween still EASE_IN_OUT",
		src.find("_spin_tween.set_ease(Tween.EASE_IN_OUT)") >= 0
	) or failed
	failed = _check(
		failed,
		"spin tween still TRANS_CUBIC",
		src.find("_spin_tween.set_trans(Tween.TRANS_CUBIC)") >= 0
	) or failed
	failed = _check(
		failed,
		"spin tween still set_ignore_time_scale(true)",
		src.find("_spin_tween.set_ignore_time_scale(true)") >= 0
	) or failed
	var wheel = BOSS_WHEEL.new()
	failed = _check(failed, "BOSS_WHEEL.SPIN_DURATION == 1.56", is_equal_approx(float(wheel.SPIN_DURATION), 1.56)) or failed
	wheel.free()
	return failed


class MainStub extends Node:
	var wheel_view = null
	var reduce_motion: bool = true
	var settings_ui = null


func _check_wheel_layout_stable() -> bool:
	## After 2 process frames: wheel position/size/scale identical through hook/spin/coin probes.
	var failed := false
	var root := MainStub.new()
	root.name = "R2BSelftestRoot"
	root.reduce_motion = true
	get_root().add_child(root)
	await process_frame
	await process_frame

	var wheel = BOSS_WHEEL.new()
	wheel.name = "WheelView"
	wheel.size = Vector2(640, 640)
	wheel.position = Vector2(100, 80)
	wheel.scale = Vector2.ONE
	wheel.slices = [
		{"kind": "monster", "card_id": "goblin", "hp": 3, "atk": 1, "pack_tier": 1},
		{"kind": "monster", "card_id": "bandit", "hp": 4, "atk": 2, "pack_tier": 2},
		{"kind": "monster", "card_id": "dragon", "hp": 12, "atk": 5, "pack_tier": 3},
	]
	root.add_child(wheel)
	root.wheel_view = wheel
	await process_frame
	await process_frame

	var before_pos: Vector2 = wheel.position
	var before_size: Vector2 = wheel.size
	var before_scale: Vector2 = wheel.scale
	var before_global: Vector2 = wheel.global_position

	# Spin land path (win rim) must not move layout. Full spin_to is timed; probe land juice only.
	wheel.facing_index = 0
	wheel.spinning = false
	if wheel.has_method("_arm_win_rim"):
		wheel.call("_arm_win_rim")
	wheel.queue_redraw()
	await process_frame
	await process_frame
	failed = _check(failed, "after spin land juice: position identical", wheel.position == before_pos) or failed
	failed = _check(failed, "after spin land juice: size identical", wheel.size == before_size) or failed
	failed = _check(failed, "after spin land juice: scale identical", wheel.scale == before_scale) or failed
	failed = _check(failed, "after spin land juice: global_position identical", wheel.global_position == before_global) or failed
	failed = _check(failed, "SPIN_DURATION still 1.56 after land juice", is_equal_approx(float(wheel.SPIN_DURATION), 1.56)) or failed
	# spin_to must only tween `rot`, never position/size/scale.
	var spin_src: String = _src("res://scripts/boss_wheel.gd")
	var spin_fn: int = spin_src.find("func spin_to(")
	var spin_end: int = spin_src.find("\nfunc ", spin_fn + 1)
	var spin_body: String = spin_src.substr(spin_fn, maxi(0, spin_end - spin_fn))
	failed = _check(failed, "spin_to does not tween position", spin_body.find('tween_property(self, "position"') < 0) or failed
	failed = _check(failed, "spin_to does not tween size", spin_body.find('tween_property(self, "size"') < 0) or failed
	failed = _check(failed, "spin_to does not tween scale", spin_body.find('tween_property(self, "scale"') < 0) or failed
	failed = _check(failed, "spin_to still tweens rot", spin_body.find('tween_property(self, "rot"') >= 0) or failed

	# Hook throw twang must not move wheel.
	var hook = HOOK_FX.new()
	root.add_child(hook)
	hook.setup(root)
	wheel.facing_index = 0
	await hook.throw(Vector2(40, 40), Vector2(200, 200))
	await process_frame
	await process_frame
	failed = _check(failed, "after hook: position identical", wheel.position == before_pos) or failed
	failed = _check(failed, "after hook: size identical", wheel.size == before_size) or failed
	failed = _check(failed, "after hook: scale identical", wheel.scale == before_scale) or failed
	failed = _check(failed, "after hook: global_position identical", wheel.global_position == before_global) or failed

	# Coin flip under Reduce Motion — layout untouched.
	await JUICE_ITEMS.coin_flip(root, Vector2(120, 200), 1, null)
	await process_frame
	await process_frame
	failed = _check(failed, "after coin: position identical", wheel.position == before_pos) or failed
	failed = _check(failed, "after coin: size identical", wheel.size == before_size) or failed
	failed = _check(failed, "after coin: scale identical", wheel.scale == before_scale) or failed

	# Instantiating juice surfaces does not create looping tweens under RM.
	var stage = PLAYER_STAGE.new()
	root.add_child(stage)
	stage.setup(null)
	stage.play("hit")
	await process_frame
	await process_frame
	var speech = SPEECH.new()
	root.add_child(speech)
	speech.setup()
	speech.present(Vector2(300, 200), "Hello")
	await process_frame
	await process_frame
	speech.hide_speech()
	await process_frame

	# Card methods exist without crashing under RM.
	var card = ITEM_CARD.new()
	root.add_child(card)
	failed = _check(failed, "item_card has play_helm_turn", card.has_method("play_helm_turn")) or failed
	failed = _check(failed, "item_card has play_marble", card.has_method("play_marble")) or failed
	failed = _check(failed, "item_card has play_sai", card.has_method("play_sai")) or failed

	hook.queue_free()
	stage.queue_free()
	speech.queue_free()
	card.queue_free()
	wheel.queue_free()
	root.queue_free()
	return failed


func _check_no_engine_timescale_writes() -> bool:
	var failed := false
	for path in [
		"res://scripts/fx/juice_items.gd",
		"res://scripts/fx/juice_combat.gd",
		"res://scripts/hook_fx.gd",
		"res://scripts/player_stage.gd",
		"res://scripts/speech_bubble.gd",
		"res://scripts/boss_wheel.gd",
		"res://scripts/item_card.gd",
	]:
		var src: String = _src(path)
		var assigns := src.find("Engine.time_scale =") >= 0 or src.find("Engine.time_scale=") >= 0
		failed = _check(failed, "%s does not assign Engine.time_scale" % path.get_file(), not assigns) or failed
	var main_src: String = _src("res://scripts/main.gd")
	failed = _check(failed, "main keeps ANIM_TIME_SCALE := 0.675", main_src.find("const ANIM_TIME_SCALE := 0.675") >= 0) or failed
	return failed


func _check_hook_no_wheel_move() -> bool:
	var failed := false
	var src: String = _src("res://scripts/hook_fx.gd")
	failed = _check(failed, "hook throw has rope twang (_sag)", src.find("_sag") >= 0 and src.find("6.0") >= 0) or failed
	failed = _check(
		failed,
		"hook throw comment bans wheel move",
		src.find("Never move wheel_view") >= 0 or src.find("never move wheel") >= 0 or src.find("HARD RULE") >= 0
	) or failed
	return failed
