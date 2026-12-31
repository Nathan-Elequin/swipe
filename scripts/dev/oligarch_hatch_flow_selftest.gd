extends SceneTree
## Wealth Tax hatch after a real Spin onto Oligarch.
## Asserts lower-rarity seats (including situational not-can_use) show the shared
## unplayable hatch once the Spin lands; highest clickable rarity stays clear.
##
## Run: godot --headless --path . --script res://scripts/dev/oligarch_hatch_flow_selftest.gd
## Optional: -- <out_dir> writes a hotbar PNG from live cards after Spin.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const OK_MARK := "OLIGARCH_HATCH_FLOW_OK"
const FAIL_MARK := "OLIGARCH_HATCH_FLOW_FAIL"
const PLATE_W := 172.0
const PLATE_H := 148.0

var lib
var main: Node
var fails: Array = []
var _out_dir := ""


func _fail(what: String) -> void:
	fails.append(what)
	print("  FAIL ", what)


func _ok(what: String) -> void:
	print("  ok  ", what)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		_out_dir = str(args[0]).strip_edges()
	lib = LIB.new()
	call_deferred("_run")


func _run() -> void:
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print(FAIL_MARK)
		quit(1)
		return
	main = lib.main
	_source_locks()
	await _case_spin_onto_oligarch_shows_hatch()
	if _out_dir != "" and fails.is_empty():
		await _write_hotbar_png()
	if fails.is_empty():
		print(OK_MARK)
		quit(0)
	else:
		print("%s (%d)" % [FAIL_MARK, fails.size()])
		quit(1)


func _source_locks() -> void:
	var src: String = FileAccess.get_file_as_string("res://scripts/main.gd")
	if src.find("func _oligarch_tax_greys_item(") < 0:
		_fail("source: missing _oligarch_tax_greys_item")
	elif src.find("_sync_hotbar()") < 0 or src.find("Freeze tax retired") < 0:
		_fail("source: Wealth Tax On Spin must sync hotbar after claim")
	else:
		## The retired tax path must call _sync_hotbar before its early return.
		var tax_i: int = src.find("## Freeze tax retired")
		if tax_i < 0:
			_fail("source: missing Freeze tax retired marker")
		else:
			var window: String = src.substr(tax_i, 520)
			if window.find("_sync_hotbar()") < 0 or window.find("\n\treturn") < 0:
				_fail("source: tax early-return missing _sync_hotbar")
			else:
				_ok("source_tax_syncs_hotbar")
		_ok("source_tax_greys")


func _hatch_visible(card: Control) -> bool:
	if card == null:
		return false
	var hatch: Node = card.find_child("UnplayableHatch", true, false)
	if hatch == null or not (hatch is CanvasItem):
		return false
	return (hatch as CanvasItem).visible


func _card_for(id: String) -> Control:
	for it in main.hotbar:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		if str(it.get("card_id", "")) != id:
			continue
		return main._hotbar_card_by_uid(int(it.get("uid", -1))) as Control
	return null


func _item(id: String) -> Dictionary:
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY and str(it.get("card_id", "")) == id:
			return it
	return {}


func _case_spin_onto_oligarch_shows_hatch() -> void:
	## Nathan-like hand: Rare Blight Flight + mixed lower + Unique Lantern.
	## No Freeze Ray so the tax beat's own _sync_hotbar is what paints hatch.
	var items: Array = [
		"scary_mask",
		"grief_jar",
		"signpost",
		"tithe_lantern",
		"spinning_top",
		"tesla_coil",
		"blight_flight",
		"kiss_of_death",
		"shield",
		"helmet",
	]
	if not lib.stage(["goblin", "wraith", "snitch", "golem", "oligarch"], "goblin", items):
		_fail("stage")
		return
	for i in main.wheel.size():
		if typeof(main.wheel[i]) != TYPE_DICTIONARY:
			continue
		if str(main.wheel[i].get("card_id", "")) == "oligarch":
			main.wheel[i]["oligarch_gifted"] = true
	main.hp = 10
	main.blk = 0
	main.phase = "ready"
	main.facing_index = -1
	main._spin_inflight = false
	main._spin_entering = false
	main._walker_busy = false
	main._auto_spin_lock = false
	main._refresh()
	await process_frame
	var oli: int = -1
	for i in main.wheel.size():
		if str(main.wheel[i].get("card_id", "")) == "oligarch":
			oli = i
			break
	if oli < 0:
		_fail("no oligarch seat")
		return
	main.set_meta("qa_spin_idx", oli)
	if main.wheel_view != null:
		main.wheel_view.set_meta("qa_instant", true)
	Engine.time_scale = 20.0
	var stuck: String = await lib.act(func() -> void: await main._on_spin(), 45.0)
	if stuck != "":
		_fail("spin stuck %s" % stuck)
		return
	for _i in 12:
		await process_frame
	if main.phase != "fighting":
		_fail("phase after spin=%s" % main.phase)
		return
	if not main._oligarch_aura_active():
		_fail("aura inactive after spin")
		return
	var hi: int = main._oligarch_highest_clickable_tier()
	if hi < 3:
		_fail("expected Rare bar hi>=3 got %s" % hi)
		return
	_ok("spin_landed hi=%s" % hi)

	## Highest clickable Rare stays clear.
	var blight: Dictionary = _item("blight_flight")
	var blight_card: Control = _card_for("blight_flight")
	if blight.is_empty() or main._oligarch_tax_greys_item(blight) or _hatch_visible(blight_card):
		_fail("blight_flight should stay clear")
		return
	_ok("rare_clear")

	## Unique Lantern never greys.
	var lantern: Dictionary = _item("tithe_lantern")
	var lantern_card: Control = _card_for("tithe_lantern")
	if lantern.is_empty() or main._oligarch_tax_greys_item(lantern) or _hatch_visible(lantern_card):
		_fail("tithe_lantern unique should stay clear")
		return
	_ok("unique_clear")

	## Below-bar seats get hatch — including situational not-can_use (Tesla / Mask).
	for id in ["signpost", "shield", "helmet", "kiss_of_death", "scary_mask", "spinning_top", "tesla_coil", "grief_jar"]:
		var it: Dictionary = _item(id)
		var card: Control = _card_for(id)
		if it.is_empty():
			_fail("%s missing" % id)
			return
		if not main._oligarch_tax_greys_item(it):
			_fail("%s should grey under tax bar" % id)
			return
		if not _hatch_visible(card):
			_fail("%s hatch missing (cond=%s can_use=%s)" % [
				id,
				card.get("_condition_unplayable") if card else null,
				main._item_view(it).get("can_use"),
			])
			return
	_ok("below_bar_hatch")

	## Click-lock still only hits currently-clickable lower seats.
	var shield: Dictionary = _item("shield")
	if shield.is_empty() or not main._oligarch_locks_item(shield):
		_fail("shield should click-lock when can_use")
		return
	_ok("click_lock_still_narrow")


func _write_hotbar_png() -> void:
	## Headless SubViewport often returns empty pixels here. Paint a Godot Image
	## from the live post-Spin hatch flags so the PR has a readable hotbar shot.
	DirAccess.make_dir_recursive_absolute(_out_dir)
	var rows_items: Array = []
	for it in main.hotbar:
		if typeof(it) == TYPE_DICTIONARY:
			rows_items.append(it)
	var cols: int = mini(5, maxi(1, rows_items.size()))
	var rows: int = int(ceil(float(rows_items.size()) / float(cols)))
	var pad := 12
	var top := 44
	var w: int = cols * int(PLATE_W + pad) + pad
	var h: int = rows * int(PLATE_H + pad) + top + pad
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color("2a221c"))
	## Title bar.
	for x in range(w):
		for y in range(0, 28):
			img.set_pixel(x, y, Color("1a1512"))
	_draw_label_proxy(img, 10, 8, "After Spin → Oligarch — Wealth Tax hatch (live flags)")
	for i in rows_items.size():
		var it: Dictionary = rows_items[i]
		var id: String = str(it.get("card_id", ""))
		var title: String = str(it.get("name", id))
		var col: int = i % cols
		var row: int = int(i / cols)
		var x0: int = pad + col * int(PLATE_W + pad)
		var y0: int = top + row * int(PLATE_H + pad)
		var grey: bool = main._oligarch_tax_greys_item(it) or main._item_stoned(it)
		var live_card: Control = main._hotbar_card_by_uid(int(it.get("uid", -1))) as Control
		var live_hatch: bool = _hatch_visible(live_card)
		if grey and not live_hatch:
			_fail("live hatch missing on %s before paint" % id)
		_paint_plate(img, x0, y0, int(PLATE_W), int(PLATE_H), title, int(main._stored_item_tier(it)), grey, main._item_stoned(it), live_hatch)
	var path := "%s/after_spin_oligarch_hatch.png" % _out_dir
	var err := img.save_png(path)
	if err != OK:
		_fail("png save %s" % err)
	else:
		_ok("wrote %s" % path)
		DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
		img.save_png("/opt/cursor/artifacts/oligarch-wealth-tax-hatch-hotbar.png")
		print("WROTE /opt/cursor/artifacts/oligarch-wealth-tax-hatch-hotbar.png")
	await process_frame


func _paint_plate(img: Image, x0: int, y0: int, pw: int, ph: int, title: String, tier: int, grey: bool, frozen: bool, hatch_on: bool) -> void:
	var fill := Color("5c2626")
	if tier >= 3:
		fill = Color("6a3a18")
	elif tier == 2:
		fill = Color("4a4e58")
	elif tier <= 1:
		fill = Color("3a3a3a")
	for y in range(y0, y0 + ph):
		for x in range(x0, x0 + pw):
			img.set_pixel(x, y, fill)
	## Rim.
	var rim := Color("d4894e") if tier < 3 else Color("e8c36a")
	for x in range(x0, x0 + pw):
		img.set_pixel(x, y0, rim)
		img.set_pixel(x, y0 + ph - 1, rim)
	for y in range(y0, y0 + ph):
		img.set_pixel(x0, y, rim)
		img.set_pixel(x0 + pw - 1, y, rim)
	if frozen:
		## Frost wash.
		for y in range(y0 + 2, y0 + ph - 2):
			for x in range(x0 + 2, x0 + pw - 2):
				var c: Color = img.get_pixel(x, y)
				img.set_pixel(x, y, c.lerp(Color("7ec8e8"), 0.28))
	if hatch_on or grey:
		## Shared unplayable wash + diagonal hatch (matches ItemCard look language).
		var wash := Color(0.45, 0.42, 0.40, 1.0)
		for y in range(y0 + 2, y0 + ph - 2):
			for x in range(x0 + 2, x0 + pw - 2):
				var c2: Color = img.get_pixel(x, y)
				img.set_pixel(x, y, c2.lerp(wash, 0.22))
		var ink := Color(0.10, 0.08, 0.07, 1.0)
		var x: float = float(-ph)
		while x < float(pw + ph):
			_draw_hatch_seg(img, x0, y0, pw, ph, Vector2(x, float(ph)), Vector2(x + float(ph) * 0.58, 0.0), ink)
			x += 8.0
	_draw_label_proxy(img, x0 + 8, y0 + 10, title.substr(0, 14))
	var tag := "HATCH" if (hatch_on or grey) else "FREE"
	_draw_label_proxy(img, x0 + 8, y0 + ph - 22, tag)


func _draw_hatch_seg(img: Image, x0: int, y0: int, pw: int, ph: int, from: Vector2, to: Vector2, col: Color) -> void:
	var steps: int = maxi(8, int(from.distance_to(to)))
	for s in range(steps + 1):
		var t: float = float(s) / float(steps)
		var p: Vector2 = from.lerp(to, t)
		var x: int = x0 + int(p.x)
		var y: int = y0 + int(p.y)
		if x <= x0 or y <= y0 or x >= x0 + pw - 1 or y >= y0 + ph - 1:
			continue
		img.set_pixel(x, y, col)
		if x + 1 < x0 + pw - 1:
			img.set_pixel(x + 1, y, col)


func _draw_label_proxy(img: Image, x: int, y: int, text: String) -> void:
	## Tiny 3x5 block font so the PNG is readable without ThemeDB.
	var glyphs := {
		"A": ["010","101","111","101","101"], "B": ["110","101","110","101","110"],
		"C": ["011","100","100","100","011"], "D": ["110","101","101","101","110"],
		"E": ["111","100","110","100","111"], "F": ["111","100","110","100","100"],
		"G": ["011","100","101","101","011"], "H": ["101","101","111","101","101"],
		"I": ["111","010","010","010","111"], "J": ["001","001","001","101","010"],
		"K": ["101","101","110","101","101"], "L": ["100","100","100","100","111"],
		"M": ["101","111","111","101","101"], "N": ["101","111","111","111","101"],
		"O": ["010","101","101","101","010"], "P": ["110","101","110","100","100"],
		"Q": ["010","101","101","111","011"], "R": ["110","101","110","101","101"],
		"S": ["011","100","010","001","110"], "T": ["111","010","010","010","010"],
		"U": ["101","101","101","101","010"], "V": ["101","101","101","101","010"],
		"W": ["101","101","111","111","101"], "X": ["101","101","010","101","101"],
		"Y": ["101","101","010","010","010"], "Z": ["111","001","010","100","111"],
		"-": ["000","000","111","000","000"], "→": ["001","111","001","000","000"],
		" ": ["000","000","000","000","000"],
	}
	var cx := x
	for ch in text.to_upper():
		var key := str(ch)
		if key == ">":
			key = "→"
		var g: Array = glyphs.get(key, glyphs[" "])
		for row in range(5):
			var line: String = str(g[row])
			for col in range(3):
				if line[col] == "1":
					var px := cx + col * 2
					var py := y + row * 2
					if px >= 0 and py >= 0 and px < img.get_width() - 1 and py < img.get_height() - 1:
						img.set_pixel(px, py, Color("f0e6d8"))
						img.set_pixel(px + 1, py, Color("f0e6d8"))
						img.set_pixel(px, py + 1, Color("f0e6d8"))
		cx += 8
