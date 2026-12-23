extends SceneTree
## B20: the ranking maker is offered to playtesters at the Crystal Cavern, not to every
## visitor at the start. Does not boot main.gd and writes no save.
##
## Run: godot --headless --path . --script res://scripts/dev/tier_list_offer_selftest.gd

const OK_MARK := "TIER_LIST_OFFER_OK"
const FAIL_MARK := "TIER_LIST_OFFER_FAIL"
const C := preload("res://scripts/playtest_commitment.gd")
const FEEDBACK := preload("res://scripts/playtest_feedback.gd")
const OFFRAMP := preload("res://scripts/playtest_offramp.gd")

var _acts: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var rows: Array = []
	var failed := false

	failed = _check(rows, failed, "rule.new_visitor", not FEEDBACK.tier_list_open(C.TIER_NONE, false), "") or failed
	failed = _check(rows, failed, "rule.one_run_player", not FEEDBACK.tier_list_open(C.TIER_QUICK, true), "") or failed
	failed = _check(rows, failed, "rule.track_before_cavern", not FEEDBACK.tier_list_open(C.TIER_BIG, false), "") or failed
	failed = _check(rows, failed, "rule.track_at_cavern", FEEDBACK.tier_list_open(C.TIER_DEEPER, true), "") or failed

	var box = FEEDBACK.new()
	get_root().add_child(box)
	box.call("setup")
	var btn: Button = box.get("_tier")
	failed = _check(rows, failed, "box.hidden_at_start", btn != null and not btn.visible, "") or failed
	box.call("set_tier_list_offered", true)
	failed = _check(rows, failed, "box.shown_when_offered", btn.visible, "") or failed
	box.queue_free()

	var card = OFFRAMP.new()
	get_root().add_child(card)
	card.call("setup")
	card.action_wanted.connect(func(a: String) -> void: _acts.append(a))
	card.call("open_offramp", C.M_QUICK, {"tier": C.TIER_DEEPER})
	## Rank lives on wizard page 4 with Send / Go deeper.
	card.call("_show_page", 4)
	failed = _check(rows, failed, "card.not_on_first_run", not (card.get("_btn_tier") as Button).visible, "") or failed
	card.call("close_panel")
	card.call("open_offramp", C.M_DEEPER, {"tier": C.TIER_DEEPER})
	card.call("_show_page", 4)
	var tb: Button = card.get("_btn_tier")
	failed = _check(rows, failed, "card.on_cavern", tb.visible, "") or failed
	tb.emit_signal("pressed")
	failed = _check(rows, failed, "card.asks_for_list", _acts.has("tier"), str(_acts)) or failed
	card.queue_free()

	var passed := 0
	for r in rows:
		if bool(r.get("ok", false)):
			passed += 1
	print("tier_list_offer_selftest: %d/%d passed" % [passed, rows.size()])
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
