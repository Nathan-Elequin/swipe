extends SceneTree
## Headless checks for the feedback card (first-run questions, email box,
## Keep playing / I'm done send typed answers first). Does not boot main.gd.
##
## Run: godot --headless --path . --script res://scripts/dev/playtest_feedback_card_selftest.gd

const OK_MARK := "PLAYTEST_FEEDBACK_CARD_OK"
const FAIL_MARK := "PLAYTEST_FEEDBACK_CARD_FAIL"
const C := preload("res://scripts/playtest_commitment.gd")
const OFFRAMP := preload("res://scripts/playtest_offramp.gd")
const VICTORY := preload("res://scripts/playtest_victory.gd")
const COPY := preload("res://scripts/player_copy.gd")

var _sent: Array = []
var _acts: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var rows: Array = []
	var failed := false
	COPY.reload()

	var card = OFFRAMP.new()
	get_root().add_child(card)
	card.call("setup")
	card.send_wanted.connect(func(p: Dictionary) -> void: _sent.append(p))
	card.action_wanted.connect(func(a: String) -> void: _acts.append(a))

	## First-run card asks the extra questions; the Cavern card does not.
	card.call("open_offramp", C.M_QUICK, {"tier": C.TIER_QUICK, "anon_id": "t"})
	failed = _check(rows, failed, "extra.on_first_run", bool(card.get("_extra_box").visible), "") or failed
	failed = _check(rows, failed, "copy.pick_over",
		COPY.text("playtest.offramp.pick_over", "") != "", "") or failed
	failed = _check(rows, failed, "copy.buy.20",
		COPY.text("playtest.offramp.buy.20+", "") == "$20 or more", "") or failed

	## Nothing typed: Keep playing goes straight on, nothing is sent.
	card.set("_arm", 0.0)
	card.call("_emit_action", "keep")
	failed = _check(rows, failed, "empty.keep_goes_on", _acts == ["keep"] and _sent.is_empty(),
		"acts=%s sent=%d" % [str(_acts), _sent.size()]) or failed
	_acts.clear()

	## Price + friend taps and the new boxes ride in the payload.
	card.call("_on_price", "10")
	card.call("_on_friend", "yes")
	(card.get("_pick_edit") as TextEdit).text = "the wheel"
	(card.get("_email_edit") as LineEdit).text = "me@example.com"
	var p: Dictionary = card.call("build_payload")
	failed = _check(rows, failed, "payload.shape", OFFRAMP.payload_shape_ok(p), str(p.keys())) or failed
	failed = _check(rows, failed, "payload.buy", str(p.get("buy_price", "")) == "10", str(p.get("buy_price"))) or failed
	failed = _check(rows, failed, "payload.friend", str(p.get("tell_friend", "")) == "yes", "") or failed
	failed = _check(rows, failed, "payload.pick", str(p.get("why_this_over_others", "")) == "the wheel", "") or failed
	failed = _check(rows, failed, "payload.email", str(p.get("email", "")) == "me@example.com", "") or failed
	failed = _check(rows, failed, "payload.note_has_buy", str(p.get("note", "")).find("buy_price: 10") >= 0, "") or failed
	## Second tap on the same price clears it.
	card.call("_on_price", "10")
	failed = _check(rows, failed, "buy.retap_clears", str(card.get("_price")) == "", "") or failed
	card.call("_on_price", "20+")

	## Typed answers: Keep playing sends first and waits.
	card.call("_emit_action", "keep")
	failed = _check(rows, failed, "typed.keep_sends_first", _sent.size() == 1 and _acts.is_empty(),
		"sent=%d acts=%s" % [_sent.size(), str(_acts)]) or failed
	## The send comes back fine: now it goes on.
	card.call("show_result", true, "Sent.")
	failed = _check(rows, failed, "typed.keep_after_ok", _acts == ["keep"], str(_acts)) or failed
	_acts.clear()
	## Already sent: a second Keep does not send again.
	card.call("_emit_action", "keep")
	failed = _check(rows, failed, "sent.no_resend", _sent.size() == 1 and _acts == ["keep"], "") or failed
	_acts.clear()

	## Failed send: stays open, second press goes on.
	card.call("close_panel")
	card.call("open_offramp", C.M_DEEPER, {"tier": C.TIER_DEEPER, "anon_id": "t"})
	failed = _check(rows, failed, "extra.off_on_cavern", not bool(card.get("_extra_box").visible), "") or failed
	_sent.clear()
	(card.get("_else_edit") as TextEdit).text = "more monsters"
	card.call("_emit_action", "done")
	card.call("show_result", false, "Could not send.")
	failed = _check(rows, failed, "fail.stays", _acts.is_empty() and bool(card.visible), str(_acts)) or failed
	card.call("_emit_action", "done")
	failed = _check(rows, failed, "fail.second_press_goes_on", _acts == ["done"] and _sent.size() == 1, str(_acts)) or failed
	_acts.clear()

	## Goodbye asks for an email when none went out.
	card.call("show_thanks")
	failed = _check(rows, failed, "thanks.email_row", bool(card.get("_thanks_email_row").visible), "") or failed
	(card.get("_thanks_email_edit") as LineEdit).text = "late@example.com"
	_sent.clear()
	card.call("_on_thanks_email_send")
	failed = _check(rows, failed, "thanks.email_sends",
		_sent.size() == 1 and str((_sent[0] as Dictionary).get("email", "")) == "late@example.com", "") or failed
	card.call("show_result", true, "Sent.")
	failed = _check(rows, failed, "thanks.email_sent_once", bool(card.get("_thanks_email_send").disabled), "") or failed
	card.call("close_panel")
	card.queue_free()

	## The Abyss screen keeps typed answers the same way.
	var vic = VICTORY.new()
	get_root().add_child(vic)
	vic.call("setup")
	_sent.clear()
	_acts.clear()
	vic.send_wanted.connect(func(pv: Dictionary) -> void: _sent.append(pv))
	vic.action_wanted.connect(func(a: String) -> void: _acts.append(a))
	vic.call("open_victory", "ABYSS-0000-0000", {"anon_id": "t"})
	vic.set("_arm", 0.0)
	(vic.get("_else_edit") as TextEdit).text = "loved it"
	vic.call("_emit_action", "keep")
	failed = _check(rows, failed, "victory.keep_sends_first", _sent.size() == 1 and _acts.is_empty(), "") or failed
	vic.call("show_result", true, "Sent.")
	failed = _check(rows, failed, "victory.keep_after_ok", _acts == ["keep"], str(_acts)) or failed
	vic.call("close_panel")
	vic.queue_free()

	var passed := 0
	for r in rows:
		if bool(r.get("ok", false)):
			passed += 1
	print("playtest_feedback_card_selftest: %d/%d passed" % [passed, rows.size()])
	if failed:
		print(FAIL_MARK)
		quit(1)
	else:
		print(OK_MARK)
		quit(0)


func _check(rows: Array, failed: bool, name: String, ok: bool, detail: String) -> bool:
	rows.append({"name": name, "ok": ok, "detail": detail})
	if not ok:
		print("FAIL %s %s" % [name, detail])
	return (not ok) or failed
