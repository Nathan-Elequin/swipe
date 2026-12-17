extends SceneTree
## A loot card picked the moment it opens must count, even if the game is not waiting yet.
##   godot --headless --path . --script res://scripts/dev/quick_pick_selftest.gd

var main
var got: Dictionary = {}
var bad := 0


func _initialize() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	for i in 600:
		await process_frame
		main = root.get_node_or_null("Main")
		if main != null and main.delve_draft_ui != null:
			break
	if main.playtest_telemetry != null:
		main.playtest_telemetry._enabled = false
	var ids: Array = main.items_by_id.keys()
	var a: Dictionary = main._make_item(ids[0])
	var b: Dictionary = main._make_item(ids[1])

	_open(a, b)
	_check("early pick accepted", main.delve_draft_ui.pick_card_id(str(b.card_id)))
	await _decide()
	_check("early pick counts", got.get("kind") == "pick" and int(got.get("uid")) == int(b.uid))

	_open(a, b)
	main.delve_draft_ui.pick_card_id(str(a.card_id))
	main.delve_draft_ui.hide_draft()
	_open(a, b)
	_decide()
	for i in 5:
		await process_frame
	_check("old pick does not leak into the next offer", got.is_empty())
	main.delve_draft_ui.pick_card_id(str(a.card_id))
	for i in 5:
		await process_frame
	_check("normal pick still works", got.get("kind") == "pick" and int(got.get("uid")) == int(a.uid))

	print("QUICK_PICK_OK" if bad == 0 else "QUICK_PICK_FAIL")
	quit(0 if bad == 0 else 1)


func _open(a: Dictionary, b: Dictionary) -> void:
	var ui = main.delve_draft_ui
	ui.present_for_fx("", "", main._delve_draft_card(a), main._delve_draft_card(b), a, b)
	ui.fx_ready_input()


func _decide() -> void:
	got = {}
	var box := [false]
	var run := func() -> void:
		got = await main._campaign_draft_decision()
		box[0] = true
	run.call()
	for i in 60:
		if box[0]:
			return
		await process_frame


func _check(what: String, ok: bool) -> void:
	print("PASS " if ok else "FAIL ", what)
	if not ok:
		bad += 1
