extends SceneTree
## Headless checks for the 4-page offramp wizard (rating, text grid, buy/friend,
## email + Send / Go deeper). Does not boot main.gd.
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

	## Wizard opens on page 1; buy/friend live on page 3 for every milestone.
	card.call("open_offramp", C.M_QUICK, {"tier": C.TIER_QUICK, "anon_id": "t"})
	failed = _check(rows, failed, "wizard.page1", int(card.get("_page")) == 1, str(card.get("_page"))) or failed
	failed = _check(rows, failed, "wizard.rate_10", (card.get("_rate_btns") as Array).size() == 10, "") or failed
	failed = _check(rows, failed, "copy.buy",
		COPY.text("playtest.offramp.buy", "") != "", "") or failed
	failed = _check(rows, failed, "copy.buy.20",
		COPY.text("playtest.offramp.buy.20+", "") == "$20 or more", "") or failed
	failed = _check(rows, failed, "copy.grid.most_fun",
		COPY.text("playtest.offramp.grid.most_fun", "") != "", "") or failed

	## Nothing typed: Go deeper goes straight on, nothing is sent.
	card.set("_arm", 0.0)
	card.call("_emit_action", "deeper")
	failed = _check(rows, failed, "empty.deeper_goes_on", _acts == ["deeper"] and _sent.is_empty(),
		"acts=%s sent=%d" % [str(_acts), _sent.size()]) or failed
	_acts.clear()

	## Keep still works for thanks dismiss / send-first wiring (button hidden on form).
	card.call("_emit_action", "keep")
	failed = _check(rows, failed, "empty.keep_goes_on", _acts == ["keep"] and _sent.is_empty(),
		"acts=%s sent=%d" % [str(_acts), _sent.size()]) or failed
	_acts.clear()

	## Price + friend taps and the grid boxes ride in the payload.
	card.call("_on_price", "10")
	card.call("_on_friend", "yes")
	(card.get("_q_edits")[0] as TextEdit).text = "the spin"
	(card.get("_else_edit") as TextEdit).text = "more juice"
	(card.get("_email_edit") as LineEdit).text = "me@example.com"
	var p: Dictionary = card.call("build_payload")
	failed = _check(rows, failed, "payload.shape", OFFRAMP.payload_shape_ok(p), str(p.keys())) or failed
	failed = _check(rows, failed, "payload.buy", str(p.get("buy_price", "")) == "10", str(p.get("buy_price"))) or failed
	failed = _check(rows, failed, "payload.friend", str(p.get("tell_friend", "")) == "yes", "") or failed
	failed = _check(rows, failed, "payload.most_fun", str((p.get("answers", {}) as Dictionary).get("most_fun", "")) == "the spin", "") or failed
	failed = _check(rows, failed, "payload.else", str(p.get("else", "")) == "more juice", "") or failed
	failed = _check(rows, failed, "payload.no_pick_over", str(p.get("why_this_over_others", "")) == "", "") or failed
	failed = _check(rows, failed, "payload.email", str(p.get("email", "")) == "me@example.com", "") or failed
	failed = _check(rows, failed, "payload.note_has_buy", str(p.get("note", "")).find("buy_price: 10") >= 0, "") or failed
	## Second tap on the same price clears it.
	card.call("_on_price", "10")
	failed = _check(rows, failed, "buy.retap_clears", str(card.get("_price")) == "", "") or failed
	card.call("_on_price", "20+")

	## Typed answers: Go deeper sends first and waits.
	card.call("_emit_action", "deeper")
	failed = _check(rows, failed, "typed.deeper_sends_first", _sent.size() == 1 and _acts.is_empty(),
		"sent=%d acts=%s" % [_sent.size(), str(_acts)]) or failed
	card.call("show_result", true, "Sent.")
	failed = _check(rows, failed, "typed.deeper_after_ok", _acts == ["deeper"], str(_acts)) or failed
	_acts.clear()
	## Already sent: a second Go deeper does not send again.
	card.call("_emit_action", "deeper")
	failed = _check(rows, failed, "sent.no_resend", _sent.size() == 1 and _acts == ["deeper"], "") or failed
	_acts.clear()

	## Cavern card also has buy/friend (page 3); failed send then second press.
	card.call("close_panel")
	card.call("open_offramp", C.M_DEEPER, {"tier": C.TIER_DEEPER, "anon_id": "t"})
	failed = _check(rows, failed, "extra.on_cavern", OFFRAMP.asks_extra(C.M_DEEPER), "") or failed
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
