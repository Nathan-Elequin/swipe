extends SceneTree
## Headless checks for the playtester nickname: who is asked, the name rules, old saves,
## and the card. Does not boot main.gd and writes no save.
##
## Run: godot --headless --path . --script res://scripts/dev/playtest_nickname_selftest.gd

const OK_MARK := "PLAYTEST_NICKNAME_OK"
const FAIL_MARK := "PLAYTEST_NICKNAME_FAIL"
const C := preload("res://scripts/playtest_commitment.gd")
const NICK := preload("res://scripts/playtest_nickname.gd")
const CARD := preload("res://scripts/ui/nickname_card.gd")
const MENU := preload("res://scripts/settings_menu.gd")
const COPY := preload("res://scripts/player_copy.gd")

var _saved: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var rows: Array = []
	var failed := false
	COPY.reload()

	## Asked once, only on the playtester track.
	failed = _check(rows, failed, "ask.not_one_run", not NICK.should_ask(C.TIER_QUICK, false), "") or failed
	failed = _check(rows, failed, "ask.not_no_goal", not NICK.should_ask(C.TIER_NONE, false), "") or failed
	failed = _check(rows, failed, "ask.cavern", NICK.should_ask(C.TIER_DEEPER, false), "") or failed
	failed = _check(rows, failed, "ask.abyss", NICK.should_ask(C.TIER_BIG, false), "") or failed
	failed = _check(rows, failed, "ask.once", not NICK.should_ask(C.TIER_BIG, true), "") or failed

	## Settings entry.
	failed = _check(rows, failed, "settings.track", NICK.shows_in_settings(C.TIER_DEEPER, ""), "") or failed
	failed = _check(rows, failed, "settings.hidden_one_run", not NICK.shows_in_settings(C.TIER_QUICK, ""), "") or failed
	failed = _check(rows, failed, "settings.has_name", NICK.shows_in_settings(C.TIER_QUICK, "Pip"), "") or failed

	## Name rules.
	failed = _check(rows, failed, "clean.trim", NICK.clean("  Pip  ") == "Pip", NICK.clean("  Pip  ")) or failed
	failed = _check(rows, failed, "clean.one_line", NICK.clean("Pip\nthe   Brave") == "Pip the Brave", NICK.clean("Pip\nthe   Brave")) or failed
	var long_name := NICK.clean("A".repeat(60))
	failed = _check(rows, failed, "clean.max", long_name.length() == NICK.MAX_LEN, str(long_name.length())) or failed

	## Old saves: no fields means no name and not asked.
	failed = _check(rows, failed, "old_save.name", NICK.from_meta({}) == "", "") or failed
	failed = _check(rows, failed, "old_save.asked", not NICK.asked_in_meta({}), "") or failed
	failed = _check(rows, failed, "meta.round_trip",
		NICK.from_meta({"nickname": "Pip", "nickname_asked": true}) == "Pip"
		and NICK.asked_in_meta({"nickname_asked": true}), "") or failed

	## Settings label.
	failed = _check(rows, failed, "label.none", MENU.nickname_label("") == COPY.text("pause.nickname_none", "x"), MENU.nickname_label("")) or failed
	failed = _check(rows, failed, "label.name", MENU.nickname_label("Pip").find("Pip") >= 0, MENU.nickname_label("Pip")) or failed

	## The card: opens with the current name, Save sends the cleaned name, Skip sends nothing.
	var card = CARD.new()
	get_root().add_child(card)
	card.call("setup")
	card.saved.connect(func(n: String) -> void: _saved.append(n))
	card.call("open_card", "Pip")
	failed = _check(rows, failed, "card.opens", bool(card.visible), "") or failed
	failed = _check(rows, failed, "card.prefill", str(card.call("entered_name")) == "Pip", "") or failed
	(card.get("_edit") as LineEdit).text = "  Nib's  pal "
	card.call("_on_save")
	failed = _check(rows, failed, "card.saves_clean", _saved == ["Nib's pal"], str(_saved)) or failed
	## Every pop-up now shrinks away over a moment, so "closed" is asked at once and "gone" after it.
	failed = _check(rows, failed, "card.closes", not bool(card.call("is_open")), "") or failed
	var t0 := Time.get_ticks_msec()
	while bool(card.visible) and Time.get_ticks_msec() - t0 < 2000:
		await process_frame
	failed = _check(rows, failed, "card.gone", not bool(card.visible), "") or failed
	card.call("open_card", "")
	card.call("close_card")
	failed = _check(rows, failed, "card.skip_saves_nothing", _saved.size() == 1, str(_saved)) or failed
	card.queue_free()

	var passed := 0
	for r in rows:
		if bool(r.get("ok", false)):
			passed += 1
	print("playtest_nickname_selftest: %d/%d passed" % [passed, rows.size()])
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
