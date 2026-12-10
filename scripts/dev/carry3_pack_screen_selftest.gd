extends SceneTree
## Headless layout + wiring checks for the Carry-3 "Pack for the next delve" screen.
## Opens the overlay with a pool that has one new/unclaimed item and one claimed item.
## Asserts: real ItemCard path + ability text; new star only on unclaimed; no card outside
## the backpack plate; title clear of the plate rim; selecting fills a bag slot.
##
## Run: godot --headless --path . --script res://scripts/dev/carry3_pack_screen_selftest.gd


const OK_MARK := "CARRY3_PACK_SCREEN_OK"
const FAIL_MARK := "CARRY3_PACK_SCREEN_FAIL"
const CARRY3 := preload("res://scripts/cabin/carry3_ui.gd")
const ITEM_CARD := preload("res://scripts/item_card.gd")


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var failed := false
	var host := Control.new()
	host.name = "Host"
	host.size = Vector2(1680, 1040)
	root.add_child(host)

	var cabin := _MockCabin.new()
	cabin.name = "MockCabin"
	host.add_child(cabin)

	var ui = CARRY3.new()
	host.add_child(ui)
	ui.setup(cabin, null, null)
	await process_frame
	await process_frame

	var items: Array = [
		{
			"uid": 101,
			"card_id": "crossbow",
			"name": "Crossbow",
			"ability": "Deal 3. Pick a seat.",
			"number": "3",
			"pack_tier": 2,
			"tier": 2,
			"pool": 2,
		},
		{
			"uid": 202,
			"card_id": "boot",
			"name": "Boot",
			"ability": "Defeat if Attack is 1 or less.",
			"number": "",
			"pack_tier": 1,
			"tier": 1,
			"pool": 1,
		},
		{
			"uid": 303,
			"card_id": "net",
			"name": "Net",
			"ability": "Spin again.",
			"number": "",
			"pack_tier": 1,
			"tier": 1,
			"pool": 1,
		},
	]
	## Cabinet claims Boot only — Crossbow and Net stay starred (same rule as hotbar).
	cabin.claimed["boot"] = true

	ui.open_overlay(items, [])
	## Layout needs a couple of frames after add_child (PanelContainer / showcase).
	await process_frame
	await process_frame
	await process_frame
	await process_frame

	failed = _check(failed, "overlay open", ui.is_overlay_open()) or failed
	failed = _check(failed, "plate node visible", ui.get_node_or_null("Carry3Plate") != null and ui.get_node("Carry3Plate").visible) or failed

	var title_r: Rect2 = ui.title_rect()
	var rim_r: Rect2 = ui.plate_rim_top_rect()
	failed = _check(
		failed,
		"title does not intersect plate rim",
		not title_r.intersects(rim_r)
	) or failed
	failed = _check(
		failed,
		"keeping does not intersect plate rim",
		not ui.keeping_rect().intersects(rim_r)
	) or failed

	var plate_r: Rect2 = ui.plate_rect()
	var pool: Control = ui.get_node_or_null("LeavePool") as Control
	failed = _check(failed, "pool host present", pool != null) or failed

	var cards: Array = []
	if pool != null:
		for wrap in pool.get_children():
			if not (wrap is Control):
				continue
			var card: Node = wrap.get_node_or_null("ItemCard")
			if card != null:
				cards.append({"wrap": wrap, "card": card})
	failed = _check(failed, "pool has 3 ItemCards", cards.size() == 3) or failed

	var saw_ability := false
	var star_on_new := false
	var star_on_claimed := false
	for row in cards:
		var card: Control = row["card"]
		var wrap: Control = row["wrap"]
		failed = _check(
			failed,
			"card uses item_card.gd",
			card.get_script() == ITEM_CARD
		) or failed
		## Ability text on showcase path.
		var ability = card.get("_ability")
		if ability != null and str(ability.text).strip_edges() != "" and ability.visible:
			saw_ability = true
		## Global rect of the wrap must sit inside the backpack plate.
		var gr: Rect2 = wrap.get_global_rect()
		## Wrap origin + size must not spill past plate edges by more than chip pad.
		var spill: bool = (
			gr.position.x < plate_r.position.x - 8.0
			or gr.position.y < plate_r.position.y - 8.0
			or gr.end.x > plate_r.end.x + 8.0
			or gr.end.y > plate_r.end.y + 8.0
		)
		failed = _check(failed, "no card Control outside plate (%s)" % card.card_id, not spill) or failed
		var star = card.get("_new_star")
		var starred: bool = star != null and star.visible
		if str(card.card_id) == "boot":
			star_on_claimed = starred
		elif str(card.card_id) == "crossbow":
			star_on_new = starred

	failed = _check(failed, "ability text visible on pool card", saw_ability) or failed
	failed = _check(failed, "new star on unclaimed crossbow", star_on_new) or failed
	failed = _check(failed, "no new star on claimed boot", not star_on_claimed) or failed

	## Selecting fills a bag slot with a real ItemCard.
	ui._toggle(101)
	await process_frame
	await process_frame
	await process_frame
	failed = _check(failed, "selection has crossbow", ui._selection == [101]) or failed
	var bag: Control = ui.get_node_or_null("BagZone") as Control
	var filled := 0
	var bag_has_item_card := false
	if bag != null:
		for slot in bag.get_children():
			if not (slot is Control) or not str(slot.name).begins_with("Slot_"):
				continue
			var uid: int = int(slot.get_meta("uid", -1))
			if uid >= 0:
				filled += 1
			var card_host: Node = slot.get_node_or_null("CardHost")
			if card_host != null:
				for c in card_host.get_children():
					if c.get_script() == ITEM_CARD:
						bag_has_item_card = true
	failed = _check(failed, "one bag slot filled", filled == 1) or failed
	failed = _check(failed, "bag slot hosts ItemCard", bag_has_item_card) or failed

	## Chosen pool card looks chosen (dim / mark), not removed without feedback.
	var chosen_marked := false
	if pool != null:
		for wrap in pool.get_children():
			if wrap is Control and int(wrap.get_meta("uid", -1)) == 101:
				chosen_marked = bool(wrap.get_meta("chosen", false)) or wrap.get_node_or_null("ChosenMark") != null
	failed = _check(failed, "chosen pool card marked", chosen_marked) or failed

	## Plate hides when overlay closes (Dec 9 keep).
	ui.close_overlay()
	await process_frame
	await process_frame
	var plate: CanvasItem = ui.get_node_or_null("Carry3Plate") as CanvasItem
	failed = _check(failed, "overlay closed", not ui.is_overlay_open()) or failed
	failed = _check(failed, "plate hidden on close", plate == null or not plate.visible) or failed

	host.queue_free()
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _check(failed: bool, label: String, ok: bool) -> bool:
	if ok:
		print("ok  ", label)
		return failed
	print("FAIL ", label)
	return true


class _MockCabin extends Node:
	var claimed: Dictionary = {}
	var items_by_id: Dictionary = {
		"crossbow": {"id": "crossbow", "pool": 2, "status": "live", "name": "Crossbow"},
		"boot": {"id": "boot", "pool": 1, "status": "live", "name": "Boot"},
		"net": {"id": "net", "pool": 1, "status": "live", "name": "Net"},
	}
	var sfx = null
	var swiped: Dictionary = {}

	func is_cabinet_claimed(id: String) -> bool:
		return bool(claimed.get(str(id), false))

	func is_swiped(id: String) -> bool:
		return bool(swiped.get(str(id), false)) or is_cabinet_claimed(id)
