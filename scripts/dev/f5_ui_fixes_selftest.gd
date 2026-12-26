extends SceneTree
## Four live F5 fixes (Nathan, 2026-12-26), each checked AFTER layout in the real game
## at 1680×1040:
##   1. Pick-2 cards are the right way up: rarity ribbon + title + framed art at the top,
##      the full rules text in the middle, Pick at the bottom. Nothing clipped or stacked.
##   2. The item bar is two rows of five again, Block items are still ice-blue, and the
##      wheel does not move or resize through ready / spinning / fighting / between fights.
##   3. Combat log entries start collapsed; an arrow shows only on an entry that has hidden
##      rows to open, and only those entries toggle.
##   4. Rest Area: the "Waiting in ..." cards sit completely clear of the hanging area sign.
## Run: godot --headless --path . --script res://scripts/dev/f5_ui_fixes_selftest.gd
## Expect: F5_UI_FIXES_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const Shell := preload("res://scripts/campaign_shell.gd")
const DELVE_DRAFT := preload("res://scripts/delve_draft.gd")
const COMBAT_LOG := preload("res://scripts/combat_log.gd")
const ROOM := preload("res://scripts/cabin/rope_exit.gd")
const SOUP := preload("res://scripts/cabin/soup_pot.gd")
const PREVIEW := preload("res://scripts/ui/boss_preview.gd")

const VIEW := Vector2(1680.0, 1040.0)
const SCREEN := Rect2(Vector2.ZERO, VIEW)
## The wheel with the two-row item bar under it, as measured in the real game.
const WHEEL_TWO_ROW := Rect2(543.0, 16.0, 594.0, 594.0)
## Phases the hard wheel rule covers ("slaying" is the beat between two fights).
const WHEEL_PHASES := ["ready", "spinning", "fighting", "slaying"]

var lib
var main: Node
var _failed := 0
var _passed := 0

## Wheel watch: filled once per frame while it is switched on.
var _watch_on := false
var _watch_ref := Rect2()
var _watch_worst := 0.0
var _watch_worst_at := ""
var _watch_phases := {}
var _watch_frames := 0


func _initialize() -> void:
	lib = LIB.new()
	call_deferred("_run")


func _run() -> void:
	if not await lib.boot(self):
		print("  FAIL main did not boot")
		print("F5_UI_FIXES_FAIL")
		quit(1)
		return
	main = lib.main
	_check("viewport is 1680×1040", root.get_visible_rect().size.is_equal_approx(VIEW),
		"got %s" % root.get_visible_rect().size)
	process_frame.connect(_watch_wheel)
	print("== 2. two-row item bar, wheel unmoved")
	await _check_hotbar_and_wheel()
	print("== 3. combat log collapse + arrows")
	await _check_combat_log()
	print("== 1. Pick-2 cards right way up")
	await _check_pick2()
	print("== 4. Rest Area: waiting cards clear of the sign")
	await _check_rest_area()
	print("CHECKS passed=%d failed=%d" % [_passed, _failed])
	print("F5_UI_FIXES_FAIL" if _failed > 0 else "F5_UI_FIXES_OK")
	quit(1 if _failed > 0 else 0)


func _check(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		_passed += 1
		print("  ok  ", what)
	else:
		_failed += 1
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


## Like _check, but silent on a pass: for assertions repeated over every card.
func _quiet(what: String, ok: bool, detail: String = "") -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
		print("  FAIL ", what, ((" — " + detail) if detail != "" else ""))


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func _grect(c: Control) -> Rect2:
	return Rect2(c.global_position, c.size)


## ---------------------------------------------------------------- 2. hotbar + wheel

func _wheel_rect() -> Rect2:
	## Layout rect only: a hit-shake or hover scale is not the wheel moving house.
	var w: Control = main.wheel_view
	return Rect2(w.position, w.size)


func _watch_wheel() -> void:
	if not _watch_on or main == null or not is_instance_valid(main) or main.wheel_view == null:
		return
	var ph: String = str(main.phase)
	if not WHEEL_PHASES.has(ph):
		return
	_watch_frames += 1
	_watch_phases[ph] = int(_watch_phases.get(ph, 0)) + 1
	var r: Rect2 = _wheel_rect()
	var d: float = maxf(
		maxf(absf(r.position.x - _watch_ref.position.x), absf(r.position.y - _watch_ref.position.y)),
		maxf(absf(r.size.x - _watch_ref.size.x), absf(r.size.y - _watch_ref.size.y))
	)
	if d > _watch_worst:
		_watch_worst = d
		_watch_worst_at = "%s %s" % [ph, r]


func _check_hotbar_and_wheel() -> void:
	main._dev_session = true
	var ok: bool = await lib.stage(
		["golem", "wizard", "ogre"], "golem",
		["helmet", "medallion", "arrow_head", "double_axe", "shield", "sai", "crossbow", "helmet", "shield", "sai"]
	)
	_check("a fight with a full hand of 10 is staged", ok)
	main._dev_session = true
	main._refresh()
	lib.set_face(30, 1)
	await _frames(40)

	var box: GridContainer = main.hotbar_box
	_check("item bar has 5 columns", box.columns == 5, "columns=%d" % box.columns)
	_check("item bar holds 10 seats", box.get_child_count() == 10, "n=%d" % box.get_child_count())
	var ys := {}
	var rects: Array = []
	var sized := true
	var size_note := ""
	for c in box.get_children():
		var r: Rect2 = _grect(c as Control)
		rects.append(r)
		var key: int = int(round(r.position.y))
		ys[key] = int(ys.get(key, 0)) + 1
		if r.size.x < 171.5 or r.size.x > 178.0 or absf(r.size.y - 148.0) > 2.0:
			sized = false
			size_note = str(r.size)
	var row_keys: Array = ys.keys()
	row_keys.sort()
	_check("item bar is two rows", ys.size() == 2, "row tops=%s" % str(row_keys))
	var five_each := ys.size() == 2
	for k in ys:
		if int(ys[k]) != 5:
			five_each = false
	_check("five seats in each row", five_each, "per row=%s" % str(ys))
	_check("cards are the two-row size (172×148)", sized, "got %s" % size_note)
	var overlap := ""
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			if (rects[i] as Rect2).grow(-0.5).intersects((rects[j] as Rect2).grow(-0.5)):
				overlap = "%d and %d" % [i, j]
		if not SCREEN.encloses(rects[i]):
			overlap = "seat %d off screen %s" % [i, rects[i]]
	_check("no seat overlaps another or leaves the screen", overlap == "", overlap)

	## Block items are still ice-blue; Attack items are not.
	var blue := 0
	var blocks := 0
	var red_blue := 0
	for c in box.get_children():
		var uid: int = main._control_uid(c)
		for it in main.hotbar:
			if int(it.get("uid", -1)) != uid:
				continue
			var fill: Color = c.get("_fill") as Color
			var id: String = str(it.get("card_id", ""))
			if id in ["helmet", "shield", "medallion"]:
				blocks += 1
				if fill.b > fill.r + 0.1 and fill.b > 0.25:
					blue += 1
			elif id in ["arrow_head", "double_axe", "sai"]:
				if fill.b > fill.r:
					red_blue += 1
	_check("Block items are ice-blue (%d of %d)" % [blue, blocks], blocks >= 4 and blue == blocks)
	_check("Attack items are not blue", red_blue == 0, "%d Attack plates read blue" % red_blue)
	var first: Control = box.get_child(0) as Control
	var pips: Variant = first.get("_rank_pips")
	_check("rank pips are back on the cards", pips != null and pips is CanvasItem and (pips as CanvasItem).visible)

	## The wheel: where it is now, and that it stays there.
	var bar: Rect2 = (main.hotbar_panel as Control).get_global_rect()
	var wheel_g: Rect2 = (main.wheel_view as Control).get_global_rect()
	_check("item bar sits clear under the wheel", not bar.intersects(wheel_g) and bar.position.y >= wheel_g.end.y,
		"bar=%s wheel=%s" % [bar, wheel_g])
	_check("item bar is on screen", SCREEN.encloses(bar), "bar=%s" % bar)
	_check("wheel is at its two-row place and size", _near(wheel_g, WHEEL_TWO_ROW, 1.0),
		"wheel=%s want=%s" % [wheel_g, WHEEL_TWO_ROW])

	_watch_ref = _wheel_rect()
	_watch_worst = 0.0
	_watch_phases = {}
	_watch_frames = 0
	_watch_on = true
	## Ready, held for a moment, then a real Spin (the wheel really turns, so the
	## spinning frames are watched too), then fighting.
	for i in main.wheel.size():
		main.wheel[i]["spin_locked"] = false
	main.facing_index = -1
	main.phase = "ready"
	main._refresh()
	await _frames(30)
	main.wheel_view.set_meta("qa_instant", false)
	main.set_meta("qa_spin_idx", lib.seat_of("wizard"))
	main._on_spin()
	for i in 2400:
		await process_frame
		if i > 20 and str(main.phase) == "fighting" and not lib.busy():
			break
	if main.has_meta("qa_spin_idx"):
		main.remove_meta("qa_spin_idx")
	main.wheel_view.set_meta("qa_instant", true)
	var stuck: String = await lib.settle()
	_check("a real Spin ends in a fight", stuck == "" and str(main.phase) == "fighting", "stuck=%s phase=%s" % [stuck, main.phase])
	await _frames(20)
	## Shift held: the equation shows inside the cards, the bar must not grow.
	var bar_before: Vector2 = (main.hotbar_panel as Control).size
	for c in box.get_children():
		if c.has_method("show_formula"):
			c.call("show_formula", true)
	await _frames(6)
	_check("holding Shift does not grow the item bar", (main.hotbar_panel as Control).size.is_equal_approx(bar_before),
		"before=%s after=%s" % [bar_before, (main.hotbar_panel as Control).size])
	for c in box.get_children():
		if c.has_method("show_formula"):
			c.call("show_formula", false)
	## Fighting: use items until the Wizard is beaten (the beat between fights), then on.
	lib.set_face(2, 1)
	var uid_hit: int = lib.uid_of("arrow_head")
	stuck = await lib.act(func() -> void: main._use_item(uid_hit))
	await _frames(30)
	stuck = await lib.settle()
	await _frames(30)
	## Ready again → spinning → fighting, on the next monster.
	var next_id := "golem" if lib.seat_of("golem") >= 0 else "ogre"
	stuck = await lib.spin_onto(next_id)
	await _frames(30)
	var uid_blk: int = lib.uid_of("shield")
	if uid_blk >= 0:
		await lib.act(func() -> void: main._use_item(uid_blk))
	await _frames(30)
	_watch_on = false
	var seen: Array = _watch_phases.keys()
	seen.sort()
	_check("wheel was watched through ready, spinning and fighting",
		_watch_phases.has("ready") and _watch_phases.has("spinning") and _watch_phases.has("fighting"),
		"phases seen=%s" % str(_watch_phases))
	print("    wheel watched for %d frames, phases %s" % [_watch_frames, str(_watch_phases)])
	_check("wheel never moved or resized (worst drift %.2f px)" % _watch_worst, _watch_worst <= 0.5,
		"worst at %s, started %s" % [_watch_worst_at, _watch_ref])
	_check("wheel is still at its two-row place and size", _near((main.wheel_view as Control).get_global_rect(), WHEEL_TWO_ROW, 1.0),
		"wheel=%s" % (main.wheel_view as Control).get_global_rect())

	## The real fight's log: nothing is left open, and no arrow without hidden rows.
	var lg: Variant = main.get("log_label")
	if lg != null and lg is ScrollContainer and lg.has_method("hidden_row_count"):
		var bad_arrow := ""
		var open_n := 0
		var caps := 0
		for n in _walk(lg._col):
			if n is PanelContainer and n.has_meta("kids"):
				caps += 1
				if bool(n.get_meta("expanded", false)):
					open_n += 1
				var chev: Variant = n.get_meta("chevron") if n.has_meta("chevron") else null
				var shows: bool = chev != null and is_instance_valid(chev) and (chev as CanvasItem).visible
				if shows != (lg.hidden_row_count(n) > 0):
					bad_arrow = "capsule with %d hidden rows, arrow shown=%s" % [lg.hidden_row_count(n), shows]
		print("    real fight log: %d capsules" % caps)
		_check("real fight log: every capsule is collapsed", open_n == 0, "%d open" % open_n)
		_check("real fight log: arrows only where rows are hidden", bad_arrow == "", bad_arrow)


func _near(a: Rect2, b: Rect2, tol: float) -> bool:
	return absf(a.position.x - b.position.x) <= tol and absf(a.position.y - b.position.y) <= tol \
		and absf(a.size.x - b.size.x) <= tol and absf(a.size.y - b.size.y) <= tol


func _walk(n: Node) -> Array:
	var out: Array = [n]
	for c in n.get_children():
		out.append_array(_walk(c))
	return out


## ---------------------------------------------------------------- 3. combat log

func _click(lg: Node, ctrl: Control) -> void:
	## The same event the mouse sends; headless has no pointer to hit-test with.
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = Vector2(8, 8)
	ctrl.gui_input.emit(ev)


func _arrow_of(entry: Control) -> CanvasItem:
	if entry.has_meta("chevron"):
		var c: Variant = entry.get_meta("chevron")
		if c != null and is_instance_valid(c) and c is CanvasItem:
			return c as CanvasItem
	return null


func _arrow_shown(entry: Control) -> bool:
	var a: CanvasItem = _arrow_of(entry)
	return a != null and a.is_visible_in_tree()


func _check_combat_log() -> void:
	var lg: ScrollContainer = COMBAT_LOG.new()
	lg.position = Vector2(8, 72)
	lg.size = Vector2(280, 600)
	root.add_child(lg)
	lg.setup()
	await _frames(3)

	## A. Several hidden rows: collapsed from the start, arrow shown, opens cleanly.
	lg.begin_proc({"kind": "monster", "title": "Haunt", "subtitle": "Wraith", "tier": 2, "card_id": "wraith", "special_id": "haunt"})
	var multi: PanelContainer = lg._col.get_child(lg._col.get_child_count() - 1) as PanelContainer
	_check("a new capsule starts collapsed", multi != null and not bool(multi.get_meta("expanded", true)))
	_check("an empty capsule shows no arrow yet", not _arrow_shown(multi))
	lg.push_line("on_resolve", "hit 2 ATK 3 - BLK")
	_check("still collapsed while rows arrive", not bool(multi.get_meta("expanded", true)))
	lg.push_line("blk", "+3 -> 3")
	lg.push_line("hp", "-1 -> 5")
	lg.end_proc()
	await _frames(4)
	var kids: Control = multi.get_meta("kids") as Control
	_check("3 hidden rows are counted", lg.hidden_row_count(multi) == 3, "n=%d" % lg.hidden_row_count(multi))
	_check("collapsed by default after it is written", not bool(multi.get_meta("expanded", true)) and not kids.is_visible_in_tree())
	_check("arrow shown on the entry with hidden rows", _arrow_shown(multi))
	var arrow: CanvasItem = _arrow_of(multi)
	_check("arrow points closed", arrow != null and not bool(arrow.get("open")))
	_check("the entry is clickable", lg.is_expandable(multi) and multi.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND)
	var h_closed: float = multi.size.y
	_click(lg, multi)
	await _frames(4)
	_check("a click opens it", bool(multi.get_meta("expanded", false)) and kids.is_visible_in_tree())
	_check("arrow points open", arrow != null and bool(arrow.get("open")))
	_check("it grows to show the rows (%.0f → %.0f px)" % [h_closed, multi.size.y], multi.size.y > h_closed + 30.0)
	var cap_r: Rect2 = _grect(multi)
	var row_rects: Array = []
	var inside := true
	for ch in kids.get_children():
		var rr: Rect2 = _grect(ch as Control)
		row_rects.append(rr)
		if rr.position.y < cap_r.position.y - 0.5 or rr.end.y > cap_r.end.y + 0.5 or rr.end.x > cap_r.end.x + 0.5:
			inside = false
		for n in _walk(ch):
			if n is RichTextLabel and (n as RichTextLabel).get_parsed_text().strip_edges() != "":
				var rtl: RichTextLabel = n
				if rtl.size.y + 1.0 < float(rtl.get_content_height()):
					inside = false
	_check("opened rows sit inside the capsule, unclipped", inside and row_rects.size() == 3, "capsule=%s rows=%s" % [cap_r, row_rects])
	var stacked := true
	for i in range(1, row_rects.size()):
		if (row_rects[i] as Rect2).position.y < (row_rects[i - 1] as Rect2).end.y - 0.5:
			stacked = false
	_check("opened rows do not overlap each other", stacked, "rows=%s" % str(row_rects))
	_check("opened capsule stays inside the log's width", cap_r.end.x <= lg.global_position.x + lg.size.x + 0.5, "capsule=%s" % cap_r)
	_click(lg, multi)
	await _frames(4)
	_check("a second click closes it again", not bool(multi.get_meta("expanded", true)) and not kids.is_visible_in_tree()
		and absf(multi.size.y - h_closed) <= 1.0, "h=%.0f was %.0f" % [multi.size.y, h_closed])

	## B. Nothing hidden: no arrow, not a button.
	lg.begin_proc({"kind": "item", "title": "Net", "tier": 1, "used": true})
	lg.end_proc()
	await _frames(3)
	var bare: PanelContainer = lg._col.get_child(lg._col.get_child_count() - 1) as PanelContainer
	_check("no hidden rows are counted", lg.hidden_row_count(bare) == 0)
	_check("arrow hidden on an entry with nothing to open", not _arrow_shown(bare))
	_check("that entry is not clickable", not lg.is_expandable(bare) and bare.mouse_default_cursor_shape != Control.CURSOR_POINTING_HAND)
	var h_bare: float = bare.size.y
	_click(lg, bare)
	await _frames(3)
	_check("a click on it changes nothing", not bool(bare.get_meta("expanded", false)) and absf(bare.size.y - h_bare) <= 0.5)

	## C. A one-row event: no arrow, not a button.
	lg.push_line("on_resolve", "defeat")
	await _frames(3)
	var leaf: HBoxContainer = lg._col.get_child(lg._col.get_child_count() - 1) as HBoxContainer
	var leaf_arrows := 0
	if leaf != null:
		for n in _walk(leaf):
			if n is Control and "open" in n and "nested" in n and (n as Control).is_visible_in_tree():
				leaf_arrows += 1
	_check("a one-row event has no arrow", leaf != null and not leaf.has_meta("chevron") and leaf_arrows == 0, "arrows=%d" % leaf_arrows)
	_check("a one-row event is not clickable", leaf != null and leaf.mouse_default_cursor_shape != Control.CURSOR_POINTING_HAND)
	if leaf != null:
		var h_leaf: float = leaf.size.y
		_click(lg, leaf)
		await _frames(3)
		_check("a click on it changes nothing", not bool(leaf.get_meta("expanded", false)) and absf(leaf.size.y - h_leaf) <= 0.5)
		## Its sprite still lines up with the capsules' sprites (the arrow gutter is kept).
		var body: RichTextLabel = leaf.get_meta("kw_body") as RichTextLabel
		_check("a one-row event shows its whole line", body != null and body.size.y + 1.0 >= float(body.get_content_height()))

	## D. Exactly one hidden row is still hidden text: it must stay reachable.
	lg.begin_proc({"kind": "item", "title": "Shield", "tier": 1, "used": true})
	lg.push_line("blk", "+4 -> 4")
	lg.end_proc()
	await _frames(3)
	var one: PanelContainer = lg._col.get_child(lg._col.get_child_count() - 1) as PanelContainer
	_check("one hidden row: collapsed, with an arrow to reach it",
		not bool(one.get_meta("expanded", true)) and _arrow_shown(one) and lg.is_expandable(one))

	## E. Whole feed: an arrow is on screen exactly where rows are hidden.
	var mismatch := ""
	for n in _walk(lg._col):
		if n is PanelContainer and n.has_meta("kids"):
			if _arrow_shown(n as Control) != (lg.hidden_row_count(n) > 0):
				mismatch = "capsule with %d hidden rows" % lg.hidden_row_count(n)
	_check("across the feed, arrows match hidden rows", mismatch == "", mismatch)

	if lg._kw_stack != null and is_instance_valid(lg._kw_stack):
		var tip: Node = lg._kw_stack
		lg._kw_stack = null
		lg._kw_tip = null
		if tip.get_parent() != null:
			tip.get_parent().remove_child(tip)
		tip.free()
	lg.queue_free()
	await _frames(2)


## ---------------------------------------------------------------- 1. Pick-2

func _item_ids() -> Array:
	var out: Array = []
	if "items_by_id" in main and typeof(main.items_by_id) == TYPE_DICTIONARY:
		for id in main.items_by_id.keys():
			var st: String = str((main.items_by_id[id] as Dictionary).get("status", "live"))
			if st == "hold" or st == "retired":
				continue
			out.append(str(id))
	out.sort()
	return out


func _check_pick2() -> void:
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false
	var host: Control = DELVE_DRAFT.new()
	root.add_child(host)
	host.setup()
	host.position = Vector2(600, 120)

	## Nathan's own example first, then every other live item two at a time.
	var ids: Array = _item_ids()
	var order: Array = []
	for id in ["padlock", "ouroboros_band"]:
		if ids.has(id):
			order.append(id)
	for id in ids:
		if not order.has(id):
			order.append(id)
	if order.size() % 2 == 1:
		order.append(order[0])
	_check("there are live items to offer", order.size() >= 2, "n=%d" % order.size())
	var before: int = _failed
	var pairs := 0
	for i in range(0, order.size(), 2):
		var ia: Dictionary = main._make_item(str(order[i]))
		var ib: Dictionary = main._make_item(str(order[i + 1]))
		if ia.is_empty() or ib.is_empty():
			_quiet("%s / %s can be built" % [order[i], order[i + 1]], false)
			continue
		var a: Control = main._delve_draft_card(ia)
		var b: Control = main._delve_draft_card(ib)
		host.call("present", "", "", a, b, ia, ib)
		await _frames(6)
		_assert_slab(a, str(order[i]))
		_assert_slab(b, str(order[i + 1]))
		var pa: Control = a.get("_pick_btn") as Control
		var pb: Control = b.get("_pick_btn") as Control
		if pa != null and pb != null:
			_quiet("%s / %s: both Pick buttons sit on one line" % [order[i], order[i + 1]],
				absf(pa.global_position.y - pb.global_position.y) <= 1.0,
				"y=%.1f and %.1f" % [pa.global_position.y, pb.global_position.y])
		_quiet("%s / %s: the two cards do not overlap" % [order[i], order[i + 1]],
			not _grect(a).grow(-0.5).intersects(_grect(b).grow(-0.5)), "a=%s b=%s" % [_grect(a), _grect(b)])
		if pairs == 0:
			_print_slab(a, str(order[i]))
			_print_slab(b, str(order[i + 1]))
		pairs += 1
		if host.has_method("hide_draft"):
			host.call("hide_draft")
		await _frames(2)
	_check("every live item offered as a Pick-2 card is the right way up (%d pairs)" % pairs, _failed == before and pairs > 0,
		"%d checks failed above" % (_failed - before))

	host.queue_free()
	await _frames(2)


## The Rest Area's own pick (the soup's), where Nathan saw the cards upside down.
## Called once the Rest Area is on screen; the soup places the cards itself.
func _check_rest_pick2() -> void:
	var soup = main.rope_exit.soup
	var soup_draft: Control = soup.get("_draft") as Control
	_check("the Rest Area has its own Pick-2", soup_draft != null and soup_draft.has_method("present"))
	if soup_draft == null or not soup_draft.has_method("present"):
		return
	var sa: Dictionary = main._make_item("padlock")
	var sb: Dictionary = main._make_item("ouroboros_band")
	var ca: Control = main._delve_draft_card(sa)
	var cb: Control = main._delve_draft_card(sb)
	soup_draft.call("present", "", "", ca, cb, sa, sb)
	soup_draft.reset_size()
	soup._place_draft()
	await _frames(2)
	soup._place_draft()
	await _frames(8)
	_check("Rest Area Pick-2 is on screen", soup_draft.is_visible_in_tree() and SCREEN.encloses(soup_draft.get_global_rect()),
		"rect=%s" % soup_draft.get_global_rect())
	var b2: int = _failed
	_assert_slab(ca, "rest/padlock")
	_assert_slab(cb, "rest/ouroboros_band")
	_print_slab(ca, "rest/padlock")
	_print_slab(cb, "rest/ouroboros_band")
	_check("Rest Area Pick-2 cards are the right way up", _failed == b2)
	var pa: Control = ca.get("_pick_btn") as Control
	var pb: Control = cb.get("_pick_btn") as Control
	_check("Rest Area Pick buttons sit on one line at the bottom", pa != null and pb != null
		and absf(pa.global_position.y - pb.global_position.y) <= 1.0)
	if soup_draft.has_method("hide_draft"):
		soup_draft.call("hide_draft")
	await _frames(2)


func _print_slab(card: Control, id: String) -> void:
	var bits: Array = []
	for key in ["_rarity_ribbon", "_title", "_icon", "_num_host", "_ability", "_pick_btn"]:
		var c: Control = card.get(key) as Control
		if c != null and c.is_visible_in_tree():
			bits.append("%s y=%.0f..%.0f" % [key.trim_prefix("_"), c.global_position.y - card.global_position.y,
				c.global_position.y + c.size.y - card.global_position.y])
	print("    %s (card %.0f×%.0f): %s" % [id, card.size.x, card.size.y, ", ".join(bits)])


## One Pick-2 card, after layout: ribbon → title → framed art → icons → rules → Pick.
func _assert_slab(card: Control, id: String) -> void:
	_quiet("%s is a Pick-2 slab" % id, card.has_method("is_relic_slab") and bool(card.call("is_relic_slab")))
	var ribbon: Control = card.get("_rarity_ribbon") as Control
	var title: Control = card.get("_title") as Control
	var art: Control = card.get("_icon") as Control
	var face: Control = card.get("_num_host") as Control
	var rules: RichTextLabel = card.get("_ability") as RichTextLabel
	var pick: Control = card.get("_pick_btn") as Control
	var frame: Control = card.get("_art_frame") as Control
	var col: Control = card.get("_col") as Control
	var all_there: bool = ribbon != null and title != null and art != null and rules != null and pick != null and col != null
	_quiet("%s has ribbon, title, art, rules and Pick" % id, all_there)
	if not all_there:
		return
	_quiet("%s ribbon, title, art and Pick are on screen" % id,
		ribbon.is_visible_in_tree() and title.is_visible_in_tree() and art.is_visible_in_tree() and pick.is_visible_in_tree())
	var card_r: Rect2 = _grect(card)
	var rib_r: Rect2 = _grect(ribbon)
	var title_r: Rect2 = _grect(title)
	var art_r: Rect2 = _grect(art)
	var rules_r: Rect2 = _grect(rules)
	var pick_r: Rect2 = _grect(pick)
	var rules_on: bool = rules.is_visible_in_tree() and rules.get_parsed_text().strip_edges() != ""
	## Rarity word.
	var rib_lab: Label = ribbon.get_node_or_null("RarityLabel") as Label
	_quiet("%s ribbon says Common, Uncommon or Rare" % id,
		rib_lab != null and rib_lab.text in ["Common", "Uncommon", "Rare"], "text=%s" % (rib_lab.text if rib_lab else "?"))
	## Order, top to bottom.
	_quiet("%s ribbon is at the top" % id, rib_r.position.y <= title_r.position.y + 0.5 and rib_r.position.y - card_r.position.y <= 40.0,
		"ribbon y=%.1f title y=%.1f" % [rib_r.position.y, title_r.position.y])
	_quiet("%s title is above the art" % id, title_r.end.y <= art_r.position.y + 0.5,
		"title bottom=%.1f art top=%.1f" % [title_r.end.y, art_r.position.y])
	_quiet("%s art is in the top half" % id, art_r.get_center().y < card_r.get_center().y,
		"art centre=%.1f card centre=%.1f" % [art_r.get_center().y, card_r.get_center().y])
	if rules_on:
		_quiet("%s art is above the rules text" % id, art_r.position.y < rules_r.position.y and art_r.end.y <= rules_r.position.y + 0.5,
			"art=%s rules=%s" % [art_r, rules_r])
		_quiet("%s rules text is above Pick" % id, rules_r.position.y < pick_r.position.y and rules_r.end.y <= pick_r.position.y + 0.5,
			"rules=%s pick=%s" % [rules_r, pick_r])
		_quiet("%s rules text is not clipped" % id, rules_r.size.y + 1.0 >= float(rules.get_content_height()),
			"h=%.1f needs %d" % [rules_r.size.y, rules.get_content_height()])
	_quiet("%s art is above Pick" % id, art_r.end.y <= pick_r.position.y + 0.5, "art=%s pick=%s" % [art_r, pick_r])
	if face != null and face.is_visible_in_tree():
		var face_r: Rect2 = _grect(face)
		_quiet("%s icon row sits between the art and Pick" % id,
			face_r.position.y >= art_r.end.y - 0.5 and face_r.end.y <= pick_r.position.y + 0.5, "icons=%s" % face_r)
	## Pick is the last thing in the card and sits on its bottom edge.
	var lowest: float = 0.0
	var shown: Array = []
	for ch in col.get_children():
		var cc: Control = ch as Control
		if cc == null or not cc.is_visible_in_tree():
			continue
		lowest = maxf(lowest, cc.global_position.y + cc.size.y)
		if cc.name != "RelicSpacer":
			shown.append(cc)
	_quiet("%s nothing sits under Pick" % id, pick_r.end.y >= lowest - 0.5, "pick bottom=%.1f lowest=%.1f" % [pick_r.end.y, lowest])
	_quiet("%s Pick is at the bottom of the card" % id, card_r.end.y - pick_r.end.y <= 40.0 and pick_r.end.y <= card_r.end.y + 0.5,
		"pick bottom=%.1f card bottom=%.1f" % [pick_r.end.y, card_r.end.y])
	## No clipping: everything inside the card. No overlap between the stacked parts.
	for cc in shown:
		var r: Rect2 = _grect(cc)
		_quiet("%s %s is inside the card" % [id, cc.name], card_r.grow(0.5).encloses(r), "part=%s card=%s" % [r, card_r])
	for i in shown.size():
		for j in range(i + 1, shown.size()):
			var ra: Rect2 = _grect(shown[i])
			var rb: Rect2 = _grect(shown[j])
			_quiet("%s %s and %s do not overlap" % [id, shown[i].name, shown[j].name],
				not ra.grow(-0.5).intersects(rb.grow(-0.5)), "%s vs %s" % [ra, rb])
	## The art has its frame, and the frame stays clear of the title and the icons.
	_quiet("%s art is framed" % id, frame != null and frame.is_visible_in_tree())
	if frame != null and frame.is_visible_in_tree():
		var fr: Rect2 = frame.get_global_rect()
		_quiet("%s art frame is inside the card and clear of the title" % id,
			card_r.grow(0.5).encloses(fr) and fr.position.y >= title_r.end.y - 0.5, "frame=%s title=%s" % [fr, title_r])
	## Never the stray collection star.
	var star: Variant = card.call("new_star_control") if card.has_method("new_star_control") else null
	_quiet("%s has no stray star" % id, star == null or not (star as CanvasItem).visible)


## ---------------------------------------------------------------- 4. Rest Area

func _stack_rect(panel) -> Rect2:
	return Rect2(panel.global_position, panel._panel.size)


func _check_rest_area() -> void:
	var state: Dictionary = main._campaign.state
	state["map_pieces"] = ["b2"]
	main._dev_will_jump("b3", true)
	Shell.begin_run(state, 0, false, false)
	main._campaign_on = true
	main._campaign_seed_next_run_if_needed(true)
	main.in_delve = true
	main.phase = "rest"
	main.hotbar.clear()
	for id in ["shield", "sai", "fangs"]:
		main.hotbar.append(main._make_item(id))
	main._reset_soup_for_rest()
	main._refresh()
	await _frames(20)
	var rope = main.rope_exit
	var panel = rope.soup._bosses
	var sign: Control = rope.get_node_or_null("BiomeSign") as Control
	_check("the Rest Area shows the waiting cards", panel != null and panel.is_visible_in_tree() and panel.shown_rows.size() >= 1,
		"rows=%d" % (panel.shown_rows.size() if panel != null else -1))
	_check("the hanging area sign is up", sign != null and sign.is_visible_in_tree())
	if panel == null or sign == null:
		return
	print("    area: %s, %d named, %d more" % [panel.shown_area, panel.shown_rows.size(), panel.shown_more])
	_assert_clear_of_sign(panel, sign, "as dealt (%d cards)" % panel.shown_rows.size())

	## Two cards, the case Nathan saw (the second card was on the sign).
	var two: Array = [
		{"id": "vampire", "name": "Vampire", "line": "+1/+1 each time you lose HP", "tex": null},
		{"id": "spider_queen", "name": "Spider Queen", "line": "On Spin, Gain 1 Spider Egg. When you Spin me, I discard those eggs; I gain +2 HP and +2 Attack for each.", "tex": null},
	]
	rope.soup.show_bosses("Crystal Cavern", two, 0)
	await _frames(6)
	_assert_clear_of_sign(panel, sign, "two cards")

	## The fullest it gets: three named Bosses with the longest rule lines, plus "more".
	var long_a := "On Spin, the Lowest HP Monster gains HP until it equals the next-lowest Monster's HP. When I spawn, I turn the lowest-rank other Monster into another Leech League."
	var long_b := "When I am Defeated, my lower-HP Neighbor gains HP up to the other's HP, then the lower-Attack Neighbor gains Attack up to the other's Attack."
	var long_c := "On Spin, I Attack a random Neighbor. Whenever that Attack Defeats someone, I gain 2 HP and hit one more time with every Attack."
	var many: Array = [
		{"id": "leech_league", "name": "Leech League", "line": long_a, "tex": null},
		{"id": "clockwork_knight", "name": "Clockwork Knight", "line": long_b, "tex": null},
		{"id": "hydra", "name": "Hydra", "line": long_c, "tex": null},
		{"id": "collector", "name": "Collector", "line": long_b, "tex": null},
		{"id": "basilisk", "name": "Basilisk", "line": long_c, "tex": null},
	]
	rope.soup.show_bosses("Shadow Abyss", many, 0)
	await _frames(6)
	_check("five Bosses: three cards and a 'more' line", panel.shown_rows.size() == 3 and panel.shown_more == 2)
	_assert_clear_of_sign(panel, sign, "three cards + more")
	rope.soup.show_bosses("Shadow Abyss", many.slice(0, 3), 0)
	await _frames(6)
	_assert_clear_of_sign(panel, sign, "three cards")
	rope.soup.show_bosses("Crystal Cavern", many.slice(0, 1), 0)
	await _frames(6)
	_assert_clear_of_sign(panel, sign, "one card")
	rope.soup.show_bosses("Crystal Cavern", two, 0)
	await _frames(4)
	print("== 1b. Pick-2 in the Rest Area")
	await _check_rest_pick2()


func _assert_clear_of_sign(panel, sign: Control, tag: String) -> void:
	var stack: Rect2 = _stack_rect(panel)
	var sign_r: Rect2 = sign.get_global_rect()
	_check("%s: stack is clear of the hanging sign (stack bottom %.0f, sign top %.0f)" % [tag, stack.end.y, sign_r.position.y],
		not stack.intersects(sign_r) and stack.end.y <= sign_r.position.y - 4.0, "stack=%s sign=%s" % [stack, sign_r])
	_check("%s: stack is on screen" % tag, SCREEN.encloses(stack), "stack=%s" % stack)
	_check("%s: stack ends above the portal" % tag, stack.end.y <= ROOM.GATE_PLATE.position.y, "stack=%s" % stack)
	_check("%s: stack is no taller than its strip of wall" % tag, stack.size.y <= PREVIEW.MAX_STACK_H + 0.5, "h=%.1f" % stack.size.y)
	var rows: Array = []
	var bad := ""
	for ch in panel._col.get_children():
		var c: Control = ch as Control
		if c == null or not c.is_visible_in_tree():
			continue
		var r: Rect2 = c.get_global_rect()
		rows.append(r)
		if r.intersects(sign_r):
			bad = "%s %s touches the sign" % [c.name, r]
		if not stack.grow(0.5).encloses(r):
			bad = "%s %s leaves the stack %s" % [c.name, r, stack]
		## Portrait, name and rule line all stay inside their own card.
		for n in _walk(c):
			if n is Control and n != c and (n as Control).is_visible_in_tree() and (n.name in ["FaceHost", "NameBox", "BossLine"]):
				var nr: Rect2 = (n as Control).get_global_rect()
				if not r.grow(0.5).encloses(nr):
					bad = "%s in %s: %s leaves %s" % [n.name, c.name, nr, r]
			if n is FitLabelBox and n.name == "BossLine":
				var plan: Dictionary = (n as FitLabelBox).last_fit
				if int(plan.get("size", 0)) < PREVIEW.LINE_PX_MIN:
					bad = "%s rule line font %s is under %d" % [c.name, str(plan.get("size")), PREVIEW.LINE_PX_MIN]
	for i in range(1, rows.size()):
		if (rows[i] as Rect2).position.y < (rows[i - 1] as Rect2).end.y - 0.5:
			bad = "rows %d and %d overlap" % [i - 1, i]
	_check("%s: every card is clear of the sign, inside the stack, and not on another card" % tag, bad == "", bad)
