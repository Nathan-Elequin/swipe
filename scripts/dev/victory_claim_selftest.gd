extends SceneTree
## Headless checks for "Where can I reach you?" on the victory code screen.
## Does not boot main.gd.
##
## Run: godot --headless --path . --script res://scripts/dev/victory_claim_selftest.gd

const OK_MARK := "VICTORY_CLAIM_OK"
const FAIL_MARK := "VICTORY_CLAIM_FAIL"
const VICTORY := preload("res://scripts/playtest_victory.gd")
const COPY := preload("res://scripts/player_copy.gd")

var _claims: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var rows: Array = []
	var failed := false
	COPY.reload()
	var vic = VICTORY.new()
	get_root().add_child(vic)
	vic.call("setup")
	vic.claim_wanted.connect(func(p: Dictionary) -> void: _claims.append(p))

	vic.call("open_victory", "ABYSS-0000-0000", {"anon_id": "t"})
	var edit: LineEdit = vic.get("_claim_edit")
	failed = _check(rows, failed, "full.has_box", edit != null and edit.is_visible_in_tree(), "") or failed
	## Empty box sends nothing.
	vic.call("_on_claim_send", edit)
	failed = _check(rows, failed, "empty.no_send", _claims.is_empty(), "") or failed
	edit.text = "me@example.com"
	vic.call("_on_claim_send", edit)
	failed = _check(rows, failed, "claim.sends", _claims.size() == 1, "") or failed
	var p: Dictionary = _claims[0] if not _claims.is_empty() else {}
	failed = _check(rows, failed, "claim.code", str(p.get("victory_code", "")) == "ABYSS-0000-0000", str(p)) or failed
	failed = _check(rows, failed, "claim.contact", str(p.get("contact", "")) == "me@example.com", "") or failed
	failed = _check(rows, failed, "claim.note", str(p.get("note", "")).find("me@example.com") >= 0, "") or failed
	## A second press while sending does nothing.
	vic.call("_on_claim_send", edit)
	failed = _check(rows, failed, "claim.one_at_a_time", _claims.size() == 1, "") or failed
	vic.call("show_claim_result", true, "Sent.")
	var st: Label = vic.get("_claim_status")
	failed = _check(rows, failed, "claim.thanks_line", st.text == COPY.text("playtest.victory.reach_sent", "x"), st.text) or failed
	## The main Send carries the answer too.
	var full: Dictionary = vic.call("build_payload")
	failed = _check(rows, failed, "form.carries_contact", str(full.get("contact", "")) == "me@example.com", "") or failed
	## The code card (pause menu) has the box as well, filled with what was sent.
	vic.call("close_panel")
	vic.call("open_code_card", "ABYSS-0000-0000", {"anon_id": "t"})
	var edit_c: LineEdit = vic.get("_claim_edit_compact")
	failed = _check(rows, failed, "card.has_box", edit_c != null and edit_c.is_visible_in_tree(), "") or failed
	failed = _check(rows, failed, "card.remembers", edit_c.text == "me@example.com", edit_c.text) or failed
	## No Discord promise left in the instructions.
	failed = _check(rows, failed, "copy.no_discord",
		COPY.text("playtest.victory.instructions", "").findn("discord") < 0, "") or failed
	vic.call("close_panel")
	vic.queue_free()

	var passed := 0
	for r in rows:
		if bool(r.get("ok", false)):
			passed += 1
	print("victory_claim_selftest: %d/%d passed" % [passed, rows.size()])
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
