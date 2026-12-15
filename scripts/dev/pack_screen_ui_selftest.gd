extends SceneTree
## Headless checks for the pip-purse pack flow (rules only; no Main / no UI tree).
## Covers: room bag every pending room; reminder until opened; Delve locks only
## when the bag costs more pips than the purse; reminder "Go as is" carries the
## default load; copy keys present.
##
## Run: godot --headless --path . --script res://scripts/dev/pack_screen_ui_selftest.gd

const OK_MARK := "PACK_SCREEN_UI_OK"
const FAIL_MARK := "PACK_SCREEN_UI_FAIL"
const P := preload("res://scripts/carry_purse.gd")
const R := preload("res://scripts/pack_screen_rules.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var rows: Array = []

	## Room bag shows whenever a commit is pending (any hand size).
	failed = _check(rows, failed, "bag.pending", R.should_show_room_bag(true), "")
	failed = _check(rows, failed, "bag.not_pending", not R.should_show_room_bag(false), "")
	failed = _check(rows, failed, "portal.no_pending_proceeds", R.portal_action(false, false, true) == "proceed", "")

	## Toggle in and out; overspending allowed while packing.
	var sel: Array = []
	sel = R.toggle_uid(sel, 10)
	sel = R.toggle_uid(sel, 12)
	failed = _check(rows, failed, "toggle.add_2", sel == [10, 12], str(sel))
	sel = R.toggle_uid(sel, 10)
	failed = _check(rows, failed, "toggle.remove", sel == [12], str(sel))

	## Reminder until the bag is opened.
	failed = _check(rows, failed, "portal.reminder", R.portal_action(true, false, true) == "reminder", "")
	failed = _check(rows, failed, "reminder.should_show", R.should_show_reminder(true, false), "")
	failed = _check(rows, failed, "reminder.after_open_false", not R.should_show_reminder(true, true), "")
	failed = _check(rows, failed, "portal.after_open_commit", R.portal_action(true, true, true) == "commit", "")

	## Delve locks only when overspent.
	var hand: Array = [_it(1, 3), _it(2, 2), _it(3, 1)]
	var over: Array = [1, 2]
	var ok_sel: Array = [1, 3]
	failed = _check(rows, failed, "delve.locked_overspent", R.delve_locked(P.can_afford(8, hand, over)), "6+4 > 8")
	failed = _check(rows, failed, "portal.blocked_overspent", R.portal_action(true, true, P.can_afford(8, hand, over)) == "blocked", "")
	failed = _check(rows, failed, "delve.ready_fits", R.delve_ready(P.can_afford(8, hand, ok_sel)), "6+2 = 8")
	failed = _check(rows, failed, "delve.ready_empty", R.delve_ready(P.can_afford(8, hand, [])), "")

	## "Go as is" carries the default load (best rank first that fits).
	var dflt: Array = P.default_pack(8, hand)
	failed = _check(rows, failed, "goasis.default", dflt == [1, 3], str(dflt))
	var res: Dictionary = P.resolve_portal(8, hand, dflt)
	failed = _check(rows, failed, "goasis.ok", bool(res.ok), "")
	failed = _check(rows, failed, "goasis.saved_leave_pay", int(res.saved) == 2, str(res.saved))

	## Copy keys present and no longer promise "up to 3".
	var f := FileAccess.open("res://data/player-copy.json", FileAccess.READ)
	failed = _check(rows, failed, "copy.file", f != null, "")
	if f:
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		f.close()
		var by_key: Dictionary = {}
		if typeof(parsed) == TYPE_DICTIONARY:
			for row in (parsed as Dictionary).get("rows", []):
				if typeof(row) == TYPE_DICTIONARY:
					by_key[str(row.get("key", ""))] = str(row.get("text", ""))
		for k in [
			"carry3.overlay.title", "carry3.overlay.hint", "carry3.overlay.keeping",
			"carry3.overlay.delve", "carry3.overlay.ready", "carry3.overlay.locked",
			"carry3.reminder.title", "carry3.reminder.body", "carry3.reminder.okay",
			"carry3.reminder.continue", "carry.lasttrip.tip", "nib.lesson.carry_pips",
			"nib.lesson.carry_expire", "rope.bag", "rope.bag.sub", "rope.map", "rope.map.sub",
		]:
			var t: String = by_key.get(k, "")
			failed = _check(rows, failed, "copy.%s" % k, t != "" and t.find("up to 3") < 0 and t.find("of 3") < 0, t)

	for r in rows:
		print(r)
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)


func _it(uid: int, tier: int) -> Dictionary:
	return {"uid": uid, "card_id": "item_%d" % uid, "name": "Item %d" % uid, "pack_tier": tier}


func _check(rows: Array, failed: bool, name: String, ok: bool, detail: String) -> bool:
	rows.append("%s %s %s" % ["PASS" if ok else "FAIL", name, detail])
	return failed or not ok
