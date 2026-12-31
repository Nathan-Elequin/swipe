extends SceneTree
## BOARD contract selftest for scripts/matchup/matchup_board.gd.
## Run: godot --headless --path . --script res://scripts/dev/matchup_board_selftest.gd
## Expect MATCHUP_BOARD_OK.

const BOARD_PATH := "res://scripts/matchup/matchup_board.gd"
const OK_MARK := "MATCHUP_BOARD_OK"
const FAIL_MARK := "MATCHUP_BOARD_FAIL"

var failed := false
var _changed_count: int = 0
var _finished_rows: Dictionary = {}
var _back_hit: bool = false


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_check("board script exists", ResourceLoader.exists(BOARD_PATH))
	var scr = load(BOARD_PATH)
	_check("board script loads", scr != null)
	if scr == null:
		_finish()
		return

	## No class_name — instantiate from the script resource.
	var board: Control = scr.new() as Control
	_check("instantiates Control", board != null)
	root.add_child(board)
	await process_frame

	_check("has open_board", board.has_method("open_board"))
	_check("has current_rows", board.has_method("current_rows"))
	_check("signal board_changed", board.has_signal("board_changed"))
	_check("signal finished", board.has_signal("finished"))
	_check("signal back", board.has_signal("back"))

	## Source scan: no class_name; call it a ranking board; no player-facing "Tier".
	var src := FileAccess.get_file_as_string(BOARD_PATH)
	_check("no global script name", src.find("class_name ") < 0 and src.find("class_name\t") < 0)
	_check("says ranking (not tier list title)", src.find("ranking") >= 0)
	_check("no preload of scripts/dev", src.find("res://scripts/dev/") < 0)
	## Player-facing strings: title/subtitle/buttons must not say Tier.
	for bad in ["\"Tier", "'Tier", "Tier List", "tier list"]:
		_check("no player Tier word (%s)" % bad, src.find(bad) < 0)

	var fake_catalog := FakeCatalog.new()
	var seed_rows := {
		"S": ["boot", "net"],
		"A": ["smoke_bomb", "sledgehammer"],
		"B": ["longbow", "crossbow", "knife"],
		"C": ["hex", "polymorph"],
		"D": ["candle"],
		"F": ["goblin_item"],
	}
	## Pad toward ~40 ids across rows for capacity smoke.
	for i in range(30):
		(seed_rows["B"] as Array).append("filler_%02d" % i)

	board.board_changed.connect(func(_rows: Dictionary) -> void:
		_changed_count += 1
	)
	board.finished.connect(func(rows: Dictionary) -> void:
		_finished_rows = rows
	)
	board.back.connect(func() -> void:
		_back_hit = true
	)

	board.open_board("item", 1, seed_rows, fake_catalog, null)
	await process_frame
	await process_frame

	var hover_tip: Control = board.get_node_or_null("MatchupHoverTip")
	_check("hover tip is overlay on board", hover_tip != null and hover_tip.get_parent() == board)
	if hover_tip != null:
		_check("hover tip ignores mouse", hover_tip.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		var board_root: Control = board.find_child("RankingBoard", true, false) as Control
		_check("ranking board node exists", board_root != null)
		var h_before: float = 0.0
		if board_root != null:
			h_before = board_root.size.y
		var dummy := Control.new()
		dummy.size = Vector2(80, 56)
		board.add_child(dummy)
		dummy.global_position = Vector2(80, 80)
		board._on_chip_hovered("boot", dummy)
		await process_frame
		_check("hover tip visible on chip hover", hover_tip.visible)
		if board_root != null:
			_check("hover does not shrink ranking board", is_equal_approx(board_root.size.y, h_before))
		board._on_chip_unhovered(dummy)
		await process_frame
		_check("hover tip hides on unhover", not hover_tip.visible)
		dummy.queue_free()

	var cur: Dictionary = board.current_rows()
	_check("current_rows has S", cur.has("S"))
	_check("current_rows has F", cur.has("F"))
	_check("S prefilled", (cur.get("S", []) as Array).size() == 2)
	_check("B holds fillers", (cur.get("B", []) as Array).size() >= 30)
	var total := 0
	for k in ["S", "A", "B", "C", "D", "F"]:
		total += (cur.get(k, []) as Array).size()
	_check("fits about 40 cards (got %d)" % total, total >= 38 and total <= 50)

	## Simulate a within/between-row move via the drop handler.
	_check("has drop path", board.has_method("_on_chip_dropped"))
	board._on_chip_dropped("A", "boot", 0)
	await process_frame
	var after: Dictionary = board.current_rows()
	_check("board_changed emitted", _changed_count >= 1)
	_check("boot left S", not (after.get("S", []) as Array).has("boot"))
	_check("boot in A first", (after.get("A", []) as Array).size() > 0 and str((after.get("A", []) as Array)[0]) == "boot")

	## Reorder within A: move boot after smoke_bomb.
	board._on_chip_dropped("A", "boot", 2)
	await process_frame
	var a_row: Array = board.current_rows().get("A", [])
	_check("within-row reorder kept boot", a_row.has("boot"))
	_check("board_changed again", _changed_count >= 2)

	## Normalize helper de-dupes.
	if board.has_method("matchup_board_normalize_rows"):
		var messy := {"S": ["a", "a", "b"], "A": ["b"], "B": [], "C": [], "D": [], "F": []}
		var norm: Dictionary = board.matchup_board_normalize_rows(messy)
		_check("normalize de-dupes", (norm.get("S", []) as Array).size() == 2)
		_check("normalize first-wins", str((norm.get("S", []) as Array)[0]) == "a")

	## Row badge: Label fallback when art missing; never uses row art as a strip StyleBox.
	if board.has_method("matchup_board_row_badge"):
		var badge: Control = board.matchup_board_row_badge("S")
		_check("row badge is Control", badge != null)
		var is_label := badge is Label
		var is_tex := badge is TextureRect
		_check("row badge is Label or square TextureRect", is_label or is_tex)
		if is_tex:
			var tr := badge as TextureRect
			_check("row badge is square", is_equal_approx(tr.custom_minimum_size.x, tr.custom_minimum_size.y))
			_check("row badge nearest", tr.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST)
		## Source: do not StyleBoxTexture-stretch row_*.png across the strip.
		_check("no row_*.png as panel StyleBox", src.find("row_%s.png") < 0 or src.find("Never stretch row_") >= 0 or src.find("never stretch row_") >= 0)
		## Stronger: the old stretch pattern is gone.
		_check("row art not applied as StyleBoxTexture to strip", src.find("wb.texture = load(row_tex_path)") < 0)

	## Done / Back with fx null.
	board._on_done_pressed()
	_check("finished emitted rows", not _finished_rows.is_empty())
	board._on_back_pressed()
	_check("back emitted", _back_hit)

	## Share helper returns a path string on desktop (headless may still write).
	if board.has_method("matchup_board_share_image"):
		var tiny := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		tiny.fill(Color(0.2, 0.15, 0.1))
		var msg: String = await board.matchup_board_share_image(tiny)
		_check("share_image returns message", msg != "" and msg.find("Could not") < 0)

	board.queue_free()
	_finish()


func _finish() -> void:
	print(FAIL_MARK if failed else OK_MARK)
	quit(1 if failed else 0)


func _check(label: String, ok: bool) -> void:
	if ok:
		print("  ok  ", label)
	else:
		failed = true
		print("  FAIL ", label)


## Local fake — contract: do not preload missing siblings.
class FakeCatalog extends RefCounted:
	func group_name(kind: String, group: int) -> String:
		if kind == "item":
			match group:
				2:
					return "Uncommon"
				3:
					return "Rare"
				_:
					return "Common"
		match group:
			2:
				return "Elite"
			3:
				return "Boss"
			_:
				return "Minion"

	func card(kind: String, id: String) -> Dictionary:
		return {
			"id": id,
			"kind": kind,
			"group": 1,
			"name": id.capitalize().replace("_", " "),
			"text": "Ability for %s" % id,
			"stats": "1/1",
			"tex": null,
		}
