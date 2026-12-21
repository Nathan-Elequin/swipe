extends SceneTree
## Combat log cap: the fight log keeps at most COMBAT_LOG.MAX_LINES rows.
## Oldest rows drop first, the newest stays, an open capsule is never cut,
## clear_all resets the count, and node count stays flat over a long run.
## Run: godot --headless --path . --script res://scripts/dev/combat_log_cap_selftest.gd
## Expect COMBAT_LOG_CAP_OK and exit 0.

const COMBAT_LOG := preload("res://scripts/combat_log.gd")

var failed := false


func _initialize() -> void:
	var lg: ScrollContainer = COMBAT_LOG.new()
	lg.size = Vector2(460, 600)
	root.add_child(lg)
	lg.setup()
	await process_frame
	var cap: int = COMBAT_LOG.MAX_LINES
	_check("cap.is_200", cap == 200)

	# 1) Flat lines: oldest drop, newest stays.
	for i in cap + 150:
		lg.push_line("on_resolve", "line %d" % i)
	_check("flat.count", lg.line_count() == cap)
	_check("flat.rows", lg._col.get_child_count() == cap)
	_check("flat.recount", _recount(lg) == cap)
	_check("flat.newest", _row_text(lg._col.get_child(lg._col.get_child_count() - 1)).to_lower().find("line %d" % (cap + 149)) >= 0)
	_check("flat.oldest", _row_text(lg._col.get_child(0)).to_lower().find("line 150") >= 0)
	_check("flat.plain_untouched", lg.dump_plain().split("\n").size() == cap + 150)

	# 2) clear_all resets.
	lg.clear_all()
	_check("clear.count", lg.line_count() == 0)
	_check("clear.rows", lg._col.get_child_count() == 0)

	# 3) Capsules with nested rows count every row and drop whole capsules.
	for c in 120:
		lg.begin_proc({"title": "Cap %d" % c, "kind": "monster"})
		lg.push_line("on_resolve", "hit %d" % c)
		lg.push_line("hp", "-1")
		lg.end_proc()
	_check("caps.count_le_cap", lg.line_count() <= cap)
	_check("caps.count_near_cap", lg.line_count() > cap - 3)
	_check("caps.recount", _recount(lg) == lg.line_count())
	_check("caps.whole", lg._col.get_child_count() * 3 == lg.line_count())

	# 4) The open capsule is never cut, even past the cap.
	lg.clear_all()
	lg.push_line("on_click", "before")
	lg.begin_proc({"title": "Big", "kind": "monster"})
	for i in cap + 50:
		lg.push_line("on_resolve", "x %d" % i)
	_check("open.kept", lg._col.get_child_count() == 1)
	_check("open.count", lg.line_count() == cap + 51)
	lg.end_proc()
	lg.push_line("on_click", "after")
	_check("closed.dropped", lg._col.get_child_count() == 1 and lg.line_count() == 1)

	# 5) Node count stays flat over a long run (the bug: it grew forever).
	lg.clear_all()
	_fill_mixed(lg, 400)
	await process_frame
	await process_frame
	var n0 := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_fill_mixed(lg, 1000)
	await process_frame
	await process_frame
	var n1 := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_check("nodes.flat (%d -> %d)" % [n0, n1], n1 - n0 < 60)
	_check("nodes.count", lg.line_count() <= cap)

	if failed:
		print("COMBAT_LOG_CAP_FAIL")
		quit(1)
		return
	print("COMBAT_LOG_CAP_OK")
	quit(0)


## Same shape as a fight: a capsule, nine knock-on rows, close.
func _fill_mixed(lg: Node, lines: int) -> void:
	for i in lines:
		if i % 10 == 0:
			lg.begin_proc({"title": "Proc %d" % i, "kind": "monster"})
		lg.push_line("on_resolve", "more %d" % i)
		if i % 10 == 9:
			lg.end_proc()


func _recount(lg: Node) -> int:
	var c := 0
	for ch in lg._col.get_children():
		c += _rows_in(ch)
	return c


func _rows_in(n: Node) -> int:
	if not n.has_meta("kids"):
		return 1
	var c := 1
	for ch in (n.get_meta("kids") as Node).get_children():
		c += _rows_in(ch)
	return c


func _row_text(row: Node) -> String:
	if row.has_meta("kw_body"):
		return str((row.get_meta("kw_body") as RichTextLabel).text)
	return ""


func _check(name: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("COMBAT_LOG_CAP check failed: ", name)
