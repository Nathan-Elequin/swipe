extends SceneTree
## Grandpa's Will and the cabinet: three faces by rank, every item of every area on them
## once, each slot an outline until revealed, dim until brought home, then lit. No lever,
## no lights, nothing locked. Off: five area faces as before.
## Run: godot --headless --path . --script res://scripts/dev/will_cabinets_selftest.gd
## Expect WILL_CABINETS_OK. With a window and "-- <folder>" it also saves pictures.

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const SHELL := preload("res://scripts/campaign_shell.gd")
const MODEL := preload("res://scripts/cabin/trophy_board_model.gd")
const BOARD := preload("res://scripts/cabin/trophy_board.gd")
const WILL := preload("res://scripts/will_rules.gd")

var failed := false


func _initialize() -> void:
	var lib = LIB.new()
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("WILL_CABINETS_FAIL")
		quit(1)
		return
	var main = lib.main
	var rules: Dictionary = SHELL.read_json(SHELL.DATA_PATH)
	var items: Dictionary = main.items_by_id
	rules["will"]["on"] = false
	var old: Array = MODEL.faces(rules, items)
	_check("off: five area faces", old.size() == 5 and str(old[0]["pool_id"]) == "b1")
	var every := {}
	for f in old:
		for id in f["ids"]:
			every[id] = str(f["pool_id"])

	rules["will"]["on"] = true
	var faces: Array = MODEL.faces(rules, items)
	_check("three faces", faces.size() == 3)
	var seen := {}
	for f in faces:
		var rects: Dictionary = MODEL.layout(f)["rects"]
		_check("%s: every item has a place" % f["name"], rects.size() == f["ids"].size() and not rects.is_empty())
		var spots: Array = rects.values()
		for i in spots.size():
			_check("%s: inside the frame" % f["name"], MODEL.FACE_VIEWPORT.encloses(spots[i]))
			for j in range(i + 1, spots.size()):
				_check("%s: no two overlap" % f["name"], not (spots[i] as Rect2).intersects(spots[j]))
		for id in f["ids"]:
			_check("%s is only on one face" % id, not seen.has(id))
			seen[id] = true
	_check("no item left out", seen.size() == every.size())

	## --- One slot of each kind. ---
	var state: Dictionary = SHELL.fresh_state()
	state["will"] = WILL.blank()
	var late: Array = every.keys().filter(func(id): return every[id] == "b3")
	var first: Array = every.keys().filter(func(id): return every[id] == "b1")
	state["will"]["revealed"] = [late[0], late[1]]
	state["banked"] = {first[0]: true, late[1]: true}
	_check("not revealed: outline", MODEL.will_slot_state(rules, state, items[late[2]]) == &"hidden")
	_check("revealed: shown", MODEL.will_slot_state(rules, state, items[late[0]]) == &"revealed")
	_check("the first area is shown from the start", MODEL.will_slot_state(rules, state, items[first[1]]) == &"revealed")
	_check("brought home: lit", MODEL.will_slot_state(rules, state, items[late[1]]) == &"claimed")
	_check("still in the bag: not lit yet", MODEL.will_slot_state(rules, state, items[late[1]], [late[1]]) == &"revealed")

	## --- The real board. ---
	for n in first.size():
		if n % 3 == 0:
			state["banked"][first[n]] = true
	state["will"]["revealed"] = late
	var layer := CanvasLayer.new()
	layer.layer = 90
	root.add_child(layer)
	var back := ColorRect.new()
	back.color = Color("2b1a12")
	back.size = Vector2(1680, 1040)
	layer.add_child(back)
	var board = BOARD.new()
	layer.add_child(board)
	board.set_item_textures(main.tex_by_item)
	board.setup(rules, items, state, {}, [])
	board.position.y += 90.0
	for i in 3:
		await board.slide_to(i, true)
		await process_frame
		var face = board.face_node_at(i)
		_check("%s: no lever or lights" % faces[i]["name"], not face.lever_control().visible and not (face._lights[0] as Control).visible and not face._padlock.visible)
		var count_blob: String = ""
		if face.has_method("get_count_text"):
			count_blob = str(face.get_count_text())
		elif face.get("_count_total") != null:
			count_blob = str(face._count_total.text)
		elif face.get("_count") != null and face._count.get("text") != null:
			count_blob = str(face._count.text)
		_check("%s: counted" % faces[i]["name"], count_blob.contains(str(faces[i]["ids"].size())))
		_check("%s: signed" % faces[i]["name"], board._plaque_lab.visible and board._plaque_lab.text == faces[i]["name"])
		if not OS.get_cmdline_user_args().is_empty():
			for k in 20:
				await process_frame
			root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/cabinet_%d.png" % i)
	_check("two dots put away", not board._dots[3].visible and board._dots[2].visible)
	## An item landing lights its slot.
	state["banked"][late[0]] = true
	board.place_claimed(late[0], false)
	var lit := false
	for i in 3:
		var slot = board.face_node_at(i).slot_node(late[0])
		lit = lit or (slot != null and slot.slot_state == &"claimed")
	_check("an item coming home lights its slot", lit)

	print("WILL_CABINETS_FAIL" if failed else "WILL_CABINETS_OK")
	quit(1 if failed else 0)


func _check(what: String, ok: bool) -> void:
	if not ok:
		failed = true
		print("FAIL ", what)
