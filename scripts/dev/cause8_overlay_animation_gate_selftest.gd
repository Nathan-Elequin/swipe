extends SceneTree
## Cause 8 — Nib / tutorial overlays wait for combat animations, and dismiss
## immediately when the player takes the requested action.
## 1) While overlay_anim_busy (elite/boss callout, resolve, slay), the next spoken
##    Nib prompt stays held (not drawn on top of the slash / mid-flight card).
## 2) dismiss_action_prompt clears the action line before flight / SLAIN play.
## 3) Main wires item advance before _apply_ops so lethal kills still clear Nib.
## Run: godot --headless --path . --script res://scripts/dev/cause8_overlay_animation_gate_selftest.gd
## Expect: CAUSE8_OVERLAY_ANIMATION_GATE_OK

const OK_MARK := "CAUSE8_OVERLAY_ANIMATION_GATE_OK"
const FAIL_MARK := "CAUSE8_OVERLAY_ANIMATION_GATE_FAIL"
const GUIDE := preload("res://scripts/tutorial_guide.gd")
const VIEW := Vector2(1680.0, 1040.0)


class FakeSlash extends Node:
	var visible: bool = false
	var _busy: bool = false
	var _draining: bool = false

	func is_busy() -> bool:
		return _busy

	func is_draining() -> bool:
		return _draining


class FakeMain extends Node:
	var ability_slash: FakeSlash = null
	var _walker_busy: bool = false
	var _spin_inflight: bool = false
	var _slay_busy: bool = false
	var _item_resolve_depth: int = 0
	var _item_hold: bool = false
	var _fly_card: Control = null
	var wheel_view = null
	var deck_draw_fx = null
	var moment_callout = null
	var force_busy: bool = false

	func overlay_anim_busy() -> bool:
		if force_busy:
			return true
		if _slay_busy or _item_resolve_depth > 0 or _item_hold:
			return true
		if _walker_busy or _spin_inflight:
			return true
		## Settled / read-preview `_fly_card` is NOT an active animation.
		if ability_slash != null and is_instance_valid(ability_slash):
			if ability_slash.visible:
				return true
			if ability_slash.is_busy() or ability_slash.is_draining():
				return true
		return false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(int(VIEW.x), int(VIEW.y)))
	await process_frame
	var failed := false
	var rows: Array = []

	failed = _check_source(rows, failed) or failed
	failed = await _check_hold_and_dismiss(rows, failed) or failed
	failed = await _check_slash_visible_busy(rows, failed) or failed
	failed = await _check_settled_fly_card_not_busy(rows, failed) or failed

	for r in rows:
		print(r)
	if failed:
		print("%s: see rows above" % FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _check(rows: Array, failed: bool, name: String, ok: bool, detail: String = "") -> bool:
	rows.append("%s %s%s" % [
		"PASS" if ok else "FAIL",
		name,
		(": " + detail) if (not ok and detail != "") else "",
	])
	return failed or not ok


func _check_source(rows: Array, failed: bool) -> bool:
	var main_src := FileAccess.get_file_as_string("res://scripts/main.gd")
	var tut_src := FileAccess.get_file_as_string("res://scripts/tutorial_guide.gd")
	var bot_src := FileAccess.get_file_as_string("res://scripts/dev/key_play_tutorial_bot.gd")

	failed = _check(rows, failed, "src.main_overlay_anim_busy",
		main_src.find("func overlay_anim_busy") >= 0) or failed
	failed = _check(rows, failed, "src.main_slash_visible_in_busy",
		main_src.find("ability_slash.visible") >= 0
		and main_src.find("func overlay_anim_busy") >= 0) or failed
	## Settled `_fly_card` (Breastplate after B17 read) must not hold Nib forever.
	var busy_fn: String = ""
	var busy_at: int = main_src.find("func overlay_anim_busy")
	if busy_at >= 0:
		var next_fn: int = main_src.find("\nfunc ", busy_at + 1)
		busy_fn = main_src.substr(busy_at, (next_fn if next_fn >= 0 else main_src.length()) - busy_at)
	failed = _check(rows, failed, "src.busy_skips_settled_fly_card",
		busy_fn != ""
		and busy_fn.find("is_instance_valid(_fly_card)") < 0
		and busy_fn.find("_fly_card != null") < 0,
		"overlay_anim_busy must not treat a settled _fly_card as busy") or failed
	failed = _check(rows, failed, "src.tut_dismiss_action_prompt",
		tut_src.find("func dismiss_action_prompt") >= 0) or failed
	failed = _check(rows, failed, "src.tut_prompt_held",
		tut_src.find("func prompt_held") >= 0
		and tut_src.find("_prompt_held") >= 0) or failed
	failed = _check(rows, failed, "src.tut_hold_on_busy",
		tut_src.find("_host_overlay_anim_busy") >= 0
		and tut_src.find("_release_held_prompt") >= 0) or failed
	## Item rails advance/dismiss before resolve ops (not only after bleed_end).
	var used_at: int = main_src.find("_tutorial_item_used(str(it.get(\"card_id\", \"\")))")
	var apply_at: int = main_src.find("await _apply_ops(it, ops, {})")
	failed = _check(rows, failed, "src.item_used_before_apply_ops",
		used_at >= 0 and apply_at >= 0 and used_at < apply_at,
		"used_at=%s apply_at=%s" % [used_at, apply_at]) or failed
	failed = _check(rows, failed, "src.dismiss_on_spin",
		main_src.find("dismiss_action_prompt") >= 0
		and main_src.find("tut.wait == \"spin\"") >= 0) or failed
	failed = _check(rows, failed, "src.dismiss_on_take",
		main_src.find("tut.wait == \"done\" or tut.wait == \"choice\"") >= 0) or failed
	## Bot shots already wait on armed(); held prompts keep armed() false.
	failed = _check(rows, failed, "src.bot_waits_armed",
		bot_src.find("tut.armed()") >= 0
		and bot_src.find("await _shot(shot_tag)") >= 0) or failed
	## Shot still happens before the item keypress (not after mid-flight).
	var shot_at: int = bot_src.find("await _shot(shot_tag)")
	var item_at: int = bot_src.find("await item(t.key)")
	failed = _check(rows, failed, "src.bot_shots_before_item_click",
		shot_at >= 0 and item_at >= 0 and shot_at < item_at,
		"shot_at=%s item_at=%s" % [shot_at, item_at]) or failed
	return failed


func _mk_guide(host: FakeMain) -> Node:
	if host.get_parent() == null:
		root.add_child(host)
	var tut = GUIDE.new()
	root.add_child(tut)
	tut.setup(null)
	tut.visible = true
	return tut


func _check_hold_and_dismiss(rows: Array, failed: bool) -> bool:
	var host := FakeMain.new()
	host.name = "Main"
	host.force_busy = true
	var tut = _mk_guide(host)
	await process_frame

	tut.call("_apply_beat", {
		"text": "By my math, this Shield is enough to Defend against her Attacks. Let's use it.",
		"hint": "(click the Shield)",
		"wait": "item:shield",
		"focus": "item:shield",
		"beat": "B42",
		"line": 1,
		"go": "Next",
	})
	await process_frame

	failed = _check(rows, failed, "hold.prompt_held",
		bool(tut.prompt_held())) or failed
	failed = _check(rows, failed, "hold.not_armed",
		not bool(tut.armed())) or failed
	failed = _check(rows, failed, "hold.talk_off",
		not bool(tut.get("_talk_on"))) or failed
	var talk: Control = tut.get("_talk") as Control
	failed = _check(rows, failed, "hold.talk_hidden",
		talk != null and not talk.visible) or failed
	var hint_lab = tut.get("_hint")
	failed = _check(rows, failed, "hold.hint_blank",
		hint_lab != null and str(hint_lab.text) == "") or failed
	failed = _check(rows, failed, "hold.wait_still_item",
		str(tut.wait) == "item:shield") or failed

	## Anim settles → prompt appears.
	host.force_busy = false
	tut.call("_release_held_prompt")
	await process_frame
	failed = _check(rows, failed, "release.not_held",
		not bool(tut.prompt_held())) or failed
	failed = _check(rows, failed, "release.talk_on",
		bool(tut.get("_talk_on"))) or failed
	failed = _check(rows, failed, "release.talk_visible",
		talk != null and talk.visible) or failed
	failed = _check(rows, failed, "release.hint_restored",
		hint_lab != null and str(hint_lab.text).find("Shield") >= 0,
		str(hint_lab.text) if hint_lab else "") or failed
	failed = _check(rows, failed, "release.typing_or_ready",
		bool(tut.is_typing()) or bool(tut.armed())) or failed

	## Click the requested action → prompt gone before flight/SLAIN.
	tut.call("dismiss_action_prompt")
	await process_frame
	failed = _check(rows, failed, "dismiss.talk_off",
		not bool(tut.get("_talk_on"))) or failed
	failed = _check(rows, failed, "dismiss.talk_hidden",
		talk != null and not talk.visible) or failed
	failed = _check(rows, failed, "dismiss.hint_blank",
		hint_lab != null and str(hint_lab.text) == "") or failed
	failed = _check(rows, failed, "dismiss.not_held",
		not bool(tut.prompt_held())) or failed
	## Wait stays armed for Main until advance replaces it.
	failed = _check(rows, failed, "dismiss.wait_preserved",
		str(tut.wait) == "item:shield") or failed

	tut.queue_free()
	host.queue_free()
	await process_frame
	return failed


func _check_slash_visible_busy(rows: Array, failed: bool) -> bool:
	## release_early can clear is_busy while the Impatient banner is still up.
	var host := FakeMain.new()
	host.name = "Main"
	var slash := FakeSlash.new()
	slash.visible = true
	slash._busy = false
	slash._draining = false
	host.ability_slash = slash
	root.add_child(host)
	failed = _check(rows, failed, "busy.slash_visible_counts",
		bool(host.overlay_anim_busy())) or failed
	slash.visible = false
	failed = _check(rows, failed, "busy.slash_gone_clear",
		not bool(host.overlay_anim_busy())) or failed
	host._slay_busy = true
	failed = _check(rows, failed, "busy.slay_counts",
		bool(host.overlay_anim_busy())) or failed
	host._slay_busy = false
	host._item_resolve_depth = 1
	failed = _check(rows, failed, "busy.item_resolve_counts",
		bool(host.overlay_anim_busy())) or failed
	host.queue_free()
	await process_frame
	return failed


func _check_settled_fly_card_not_busy(rows: Array, failed: bool) -> bool:
	## Cherry B17a.1 deadlock: after B17_read, `_fly_card` still pointed at a
	## motionless Breastplate in the hand. Treating that as busy held Nib forever.
	var host := FakeMain.new()
	host.name = "Main"
	var breastplate := Control.new()
	breastplate.name = "BreastplateCard"
	breastplate.set("card_id", "breastplate")
	host.add_child(breastplate)
	root.add_child(host)
	host._fly_card = breastplate
	host._item_hold = false
	host._item_resolve_depth = 0
	host._slay_busy = false
	host._walker_busy = false
	host._spin_inflight = false
	failed = _check(rows, failed, "busy.settled_fly_card_clear",
		not bool(host.overlay_anim_busy()),
		"settled Breastplate _fly_card must not hold TutorialGuide") or failed
	## Genuine in-flight resolve still holds (item_hold / resolve depth).
	host._item_hold = true
	failed = _check(rows, failed, "busy.item_hold_with_fly_card",
		bool(host.overlay_anim_busy())) or failed
	host._item_hold = false
	host._item_resolve_depth = 1
	failed = _check(rows, failed, "busy.resolve_depth_with_fly_card",
		bool(host.overlay_anim_busy())) or failed
	host.queue_free()
	await process_frame
	return failed
