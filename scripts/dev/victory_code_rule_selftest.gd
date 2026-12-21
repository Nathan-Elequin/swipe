extends SceneTree
## What earns the victory code (Nathan, 2026-12-20): clearing the Shadow Abyss in a
## run. Entering it, or dying on the first Spin there, earns nothing.
## Pure: PlaytestCommitment only; puts any real playtest_meta back at the end. Does not boot main.gd.
##
## Run: godot --headless --path . --script res://scripts/dev/victory_code_rule_selftest.gd

const OK_MARK := "VICTORY_CODE_RULE_OK"
const FAIL_MARK := "VICTORY_CODE_RULE_FAIL"
const C := preload("res://scripts/playtest_commitment.gd")
const COPY := preload("res://scripts/player_copy.gd")
const META := "user://playtest_meta.json"


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var rows: Array = []
	var failed := false
	## Keep a real save safe even on a bare run: put playtest_meta back at the end.
	var meta_had := FileAccess.file_exists(META)
	var meta_raw := FileAccess.get_file_as_string(META) if meta_had else ""

	failed = _check(rows, failed, "rule.clear_earns", C.earns_big(true), "") or failed
	failed = _check(rows, failed, "rule.no_clear_no_code", not C.earns_big(false), "") or failed

	var c: PlaytestCommitment = C.new()
	c.debug_reset()
	c.choose(C.TIER_BIG)

	## Walk into the Abyss and die on the first Spin: no code.
	c.note_run_start(false, 0)
	for b in range(5):
		c.note_biome(b)
	c.note_run_end("dead")
	var died: Array = c.note_homecoming_settled("loss")
	failed = _check(rows, failed, "abyss.died_no_code", not died.has(C.M_BIG) and not c.reached_big, str(died)) or failed

	## Leave the Abyss by the rope before clearing it: no code.
	c.note_run_start(false, 4)
	c.note_run_end("leave")
	var left: Array = c.note_homecoming_settled("win")
	failed = _check(rows, failed, "abyss.left_early_no_code", not left.has(C.M_BIG) and not c.reached_big, str(left)) or failed

	## A clear only counts while a run is going.
	c.note_abyss_cleared()
	c.note_run_start(false, 4)
	c.note_run_end("leave")
	var stale: Array = c.note_homecoming_settled("win")
	failed = _check(rows, failed, "abyss.clear_outside_run_ignored", not stale.has(C.M_BIG), str(stale)) or failed

	## Clear the Abyss, then die deeper (Endless): the clear still earns it.
	c.note_run_start(false, 0)
	for b2 in range(5):
		c.note_biome(b2)
	c.note_abyss_cleared()
	c.note_biome(5)
	c.note_run_end("dead")
	var cleared: Array = c.note_homecoming_settled("loss")
	failed = _check(rows, failed, "abyss.cleared_earns", cleared.has(C.M_BIG) and c.reached_big, str(cleared)) or failed
	failed = _check(rows, failed, "abyss.code_offered", c.should_offramp(C.M_BIG), "") or failed

	## The words say "clear", not "reach".
	COPY.reload()
	for key in ["playtest.victory.title", "playtest.goal.big", "playtest.goal.done_big", "playtest.tier.carrot"]:
		var t: String = COPY.text(str(key), "")
		failed = _check(rows, failed, "copy.clear.%s" % key,
			t.findn("clear") >= 0 and t.findn("reach") < 0, t) or failed

	c.debug_reset()
	if meta_had:
		var f := FileAccess.open(META, FileAccess.WRITE)
		if f:
			f.store_string(meta_raw)
			f.close()
	elif FileAccess.file_exists(META):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(META))
	var passed := 0
	for r in rows:
		if bool(r.get("ok", false)):
			passed += 1
	print("victory_code_rule_selftest: %d/%d passed" % [passed, rows.size()])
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
