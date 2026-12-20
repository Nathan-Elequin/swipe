extends SceneTree
## G14: handed-out lockbox codes (a card early). Pure rules, headless.
## Run through tools/qa/run_tip_smoke.sh (it redirects the save folder).

const OK_MARK := "HANDOUT_CODES_OK"
const FAIL_MARK := "HANDOUT_CODES_FAIL"
const SHELL := preload("res://scripts/campaign_shell.gd")
const CHEAT := preload("res://scripts/cabin/cheat_codes.gd")
const HANDOUT := preload("res://scripts/cabin/handout_codes.gd")
const COPY := preload("res://scripts/player_copy.gd")

## A test-only code. Never put in the shipped list.
const TEST_CODE := "24680"
const TEST_CODE_WAITING := "13579"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	COPY.reload()
	var failed := false
	failed = _shipped_list() or failed
	failed = _wiring() or failed
	failed = _rules() or failed
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _shipped_list() -> bool:
	var failed := false
	failed = _check(failed, "data.exists", FileAccess.file_exists(HANDOUT.DATA_PATH)) or failed
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(HANDOUT.DATA_PATH))
	failed = _check(failed, "data.parses", typeof(parsed) == TYPE_DICTIONARY and typeof(parsed.get("codes")) == TYPE_ARRAY) or failed
	var tester: Dictionary = {}
	for raw in CHEAT.table():
		tester[str(raw.get("sha", ""))] = true
	for raw in HANDOUT.load_rows():
		var sha := str(raw.get("sha", ""))
		failed = _check(failed, "row.%s.no.code" % sha.left(8), not raw.has("code")) or failed
		failed = _check(failed, "row.%s.reward" % sha.left(8), str(raw.get("reward", "")) == HANDOUT.REWARD_CARD) or failed
		failed = _check(failed, "row.%s.not.tester" % sha.left(8), not tester.has(sha)) or failed
	for key in ["cabin.code.handout.card", "cabin.code.handout.already", "cabin.code.handout.not_ready"]:
		failed = _check(failed, "copy.%s" % key, COPY.text(key, "") != "") or failed
	return failed


func _wiring() -> bool:
	var failed := false
	var cabin := FileAccess.get_file_as_string("res://scripts/home_cabin.gd")
	var smoke := FileAccess.get_file_as_string("res://tools/qa/run_tip_smoke.sh")
	failed = _check(failed, "cabin.tries.handout", cabin.find("HANDOUT_CODES.apply(") > cabin.find("CHEAT_CODES.apply(")) or failed
	failed = _check(failed, "tip_smoke.wired", smoke.find("handout_codes_selftest.gd") >= 0) or failed
	failed = _check(failed, "test.codes.not.tester", CHEAT.find_row(TEST_CODE).is_empty() and CHEAT.find_row(TEST_CODE_WAITING).is_empty()) or failed
	return failed


func _rules() -> bool:
	var failed := false
	var rules: Dictionary = SHELL.read_json("res://data/campaign.json")
	var rows: Array = [
		{"sha": TEST_CODE.sha256_text(), "reward": HANDOUT.REWARD_CARD, "card": "test_card", "note": ""},
		{"sha": TEST_CODE_WAITING.sha256_text(), "reward": HANDOUT.REWARD_CARD, "card": "not_built", "note": ""},
	]
	var state: Dictionary = SHELL.fresh_state()
	## Old saves have no list: that reads as none used.
	failed = _check(failed, "old.save.none.used", HANDOUT.used_list(state).is_empty()) or failed
	var ctx := {
		"rules": rules,
		"state": state,
		"entries": [{"id": "test_card", "pool": "b2"}, {"id": "other", "pool": "b1"}],
		"items_by_id": {"test_card": {"name": "Test Card"}},
	}
	var wrong := HANDOUT.apply("11111", ctx, rows)
	failed = _check(failed, "wrong.not.ok", not bool(wrong.get("ok", false)) and not bool(wrong.get("status", false))) or failed
	var short := HANDOUT.apply("2468", ctx, rows)
	failed = _check(failed, "short.not.ok", not bool(short.get("ok", false))) or failed

	var wait := HANDOUT.apply(TEST_CODE_WAITING, ctx, rows)
	failed = _check(failed, "waiting.not.ok", not bool(wait.get("ok", false))) or failed
	failed = _check(failed, "waiting.status", bool(wait.get("status", false)) and str(wait.get("toast_key", "")) == "cabin.code.handout.not_ready") or failed
	failed = _check(failed, "waiting.not.used", HANDOUT.used_list(state).is_empty()) or failed

	var res := HANDOUT.apply(TEST_CODE, ctx, rows)
	failed = _check(failed, "card.ok", bool(res.get("ok", false))) or failed
	failed = _check(failed, "card.banked", str((state.get("banked", {}) as Dictionary).get("test_card", "")) == "b2") or failed
	failed = _check(failed, "card.only.one", (state.get("banked", {}) as Dictionary).size() == 1) or failed
	failed = _check(failed, "card.toast", str(res.get("toast_key", "")) == "cabin.code.handout.card") or failed
	failed = _check(failed, "card.name", str((res.get("toast_vars", {}) as Dictionary).get("name", "")) == "Test Card") or failed
	failed = _check(failed, "card.used", HANDOUT.is_used(state, TEST_CODE.sha256_text())) or failed

	var again := HANDOUT.apply(TEST_CODE, ctx, rows)
	failed = _check(failed, "again.ok", bool(again.get("ok", false))) or failed
	failed = _check(failed, "again.already", str(again.get("toast_key", "")) == "cabin.code.handout.already") or failed
	failed = _check(failed, "again.used.once", HANDOUT.used_list(state).size() == 1) or failed

	## The used list survives the save's own clean-up.
	SHELL.normalize_with_rules(rules, state)
	failed = _check(failed, "used.survives.normalize", HANDOUT.is_used(state, TEST_CODE.sha256_text())) or failed
	return failed


func _check(failed: bool, label: String, ok: bool) -> bool:
	print(("PASS " if ok else "FAIL ") + label)
	return failed or not ok
