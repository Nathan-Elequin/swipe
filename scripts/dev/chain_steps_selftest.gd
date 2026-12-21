extends SceneTree
## Readable chains: each step says what it did, repeats fold into one line, and the strip
## only counts when several things fired.
## Run: godot --headless --path . --script res://scripts/dev/chain_steps_selftest.gd
## Expect CHAIN_STEPS_OK.

const STEPS := preload("res://scripts/chain_steps.gd")
const SLASH := preload("res://scripts/ability_slash.gd")

var failed := false


func _init() -> void:
	var c = STEPS.new()
	c.step("Riot")
	_check("nothing recorded before begin", c.rows().is_empty())
	c.begin()
	c.note("hp", "take -3  now 2")
	_check("a line before any step is ignored", c.rows().is_empty())
	c.step("Riot")
	_check("one step is not worth a strip", not c.worth_showing())
	c.note("var", "enemy ATK 5   HP 6")
	c.note("hp", "take -3  now 2")
	_same("says what it did", c.rows()[0], "Riot: You lose 3 HP. 2 left.")
	c.note("blk", "+2  \u2192  5")
	_same("first result wins", c.rows()[0], "Riot: You lose 3 HP. 2 left.")
	c.step("Riot")
	c.note("hp", "take -1  now 1")
	_check("two fired is worth a strip", c.worth_showing())
	_check("a repeat folds into one row", c.rows().size() == 1)
	_same("repeat says count and latest", c.rows()[0], "Riot, 2 times: You lose 1 HP. 1 left.")
	c.step("Frog Hop")
	_same("a step with no line keeps its name", c.rows()[1], "Frog Hop.")
	c.note("var", "buckets reset")
	_same("bookkeeping never shows", c.rows()[1], "Frog Hop.")
	c.note("var", "BLK 0")
	_same("a status line is better than nothing", c.rows()[1], "Frog Hop: Your Block is 0.")
	c.note("atk", "4  \u2192  enemy HP 2")
	_same("a result beats a status line", c.rows()[1], "Frog Hop: You hit for 4. The enemy has 2 HP left.")
	for i in 8:
		c.step("Step %d" % i)
	_check("rows are capped", c.rows().size() == STEPS.MAX_ROWS)
	_same("newest is last", c.rows()[-1], "Step 7.")
	c.finish()
	c.step("Late")
	_check("nothing added after finish", c.rows()[-1] == "Step 7.")
	_same("tags are stripped", STEPS.strip_tags("You [b]Spin[/b]."), "You Spin.")
	## Copy rows exist and keep their words.
	for k in ["chain.step", "chain.step_bare", "chain.step_repeat", "chain.step_repeat_bare"]:
		_check("copy row %s" % k, STEPS.PLAYER_COPY.has_key(k))
	## Reading floor: a cut-in hold never drops under the floor in real time, and test
	## speeds (4x and up) are left alone.
	_check("floor lifts a short hold at 3x", is_equal_approx(SLASH.read_hold(0.04, false, 3.0), SLASH.READ_FLOOR_S * 3.0))
	_check("floor keeps a long hold", is_equal_approx(SLASH.read_hold(5.0, false, 3.0), 5.0))
	_check("repeats get the shorter floor", is_equal_approx(SLASH.read_hold(0.01, true, 1.0), SLASH.READ_FLOOR_REPEAT_S))
	_check("test speed is untouched", is_equal_approx(SLASH.read_hold(0.04, false, 8.0), 0.04))
	if failed:
		print("CHAIN_STEPS_FAIL")
		quit(1)
		return
	print("CHAIN_STEPS_OK")
	quit(0)


func _same(label: String, got: String, want: String) -> void:
	if got != want:
		failed = true
		print("FAIL %s: got [%s] want [%s]" % [label, got, want])


func _check(label: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL %s" % label)
