extends SceneTree
## Headless layout + wiring checks for the Carry-3 "Pack for the next delve" screen.
## Opens the overlay with a pool that has one new/unclaimed item and one claimed item.
## Asserts: real ItemCard path + ability text; new star only on unclaimed; no card outside
## the backpack plate; title clear of the plate rim; selecting fills a bag slot.
## Polish: every pool card + hover rim stays inside its cell and the plate inner rect;
## ability text is not clipped; READY caption meets a min font size.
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

	## Wire dungeon_art so ItemCard icons resolve (same path as the live cabin).
	var art = load("res://scripts/dungeon_art.gd").new()
	host.add_child(art)
	art.setup()

	var ui = CARRY3.new()
	host.add_child(ui)
	ui.setup(cabin, art, null)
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
			"card_id": "da_boot",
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
		{
			"uid": 404,
			"card_id": "longbow",
			"name": "Longbow",
			"ability": "Deal 5 Attack to the monster directly across from you.",
			"number": "5",
			"pack_tier": 2,
			"tier": 2,
			"pool": 2,
		},
		{
			"uid": 505,
			"card_id": "throwing_knife",
			"name": "Throwing Knife",
			"ability": "ATK 3, or ATK 1 and Keep this Item.",
			"number": "3",
			"pack_tier": 1,
			"tier": 1,
			"pool": 1,
		},
		{
			"uid": 606,
			"card_id": "counting_beads",
			"name": "Counting Beads",
			"ability": "(1), (2), (3), (4) or (5) ATK.",
			"number": "",
			"pack_tier": 2,
			"tier": 2,
			"pool": 2,
		},
	]
	## Cabinet claims Boot only — Crossbow and Net stay starred (same rule as hotbar).
	cabin.claimed["da_boot"] = true

	ui.open_overlay(items, [])
	## Layout needs a couple of frames after add_child (PanelContainer / showcase).
	await process_frame
	await process_frame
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
	var plate_inner: Rect2 = ui.plate_inner_rect()
	var pool: Control = ui.find_child("LeavePool", true, false) as Control
	failed = _check(failed, "pool host present", pool != null) or failed
	failed = _check(
		failed,
		"pool scroll clips",
		ui.get_node_or_null("LeavePoolScroll") != null and ui.get_node("LeavePoolScroll").clip_contents
	) or failed

	var cards: Array = []
	if pool != null:
		for wrap in pool.get_children():
			if not (wrap is Control):
				continue
			var card: Node = wrap.get_node_or_null("ItemCard")
			if card != null:
				cards.append({"wrap": wrap, "card": card})
	failed = _check(failed, "pool has 6 ItemCards", cards.size() == 6) or failed

	var saw_ability := false
	var star_on_new := false
	var star_on_claimed := false
	var leave_chip_found := false
	for row in cards:
		var card: Control = row["card"]
		var wrap: Control = row["wrap"]
		failed = _check(
			failed,
			"card uses item_card.gd",
			card.get_script() == ITEM_CARD
		) or failed
		## Ability text on showcase path — content must fit the label (not clipped by size).
		var ability = card.get("_ability")
		if ability != null and str(ability.text).strip_edges() != "" and ability.visible:
			saw_ability = true
			failed = _check(
				failed,
				"ability label fits content (%s)" % card.card_id,
				_ability_fits(ability)
			) or failed
		## Card + hover rim stay inside the cell (≤1.03 center bump, no pivot slide).
		## Godot 4.7 get_global_rect already returns the visual AABB under scale+pivot.
		var cell_r: Rect2 = Rect2(wrap.global_position, wrap.size)
		var card_r: Rect2 = card.get_global_rect()
		failed = _check(
			failed,
			"card inside cell (%s)" % card.card_id,
			_rect_inside(card_r, cell_r, 2.0)
		) or failed
		var hover: Control = wrap.get_node_or_null("HoverRim") as Control
		failed = _check(failed, "hover rim present (%s)" % card.card_id, hover != null) or failed
		if hover != null:
			var hr: Rect2 = Rect2(wrap.global_position + hover.position, hover.size)
			failed = _check(
				failed,
				"hover rim inside cell (%s)" % card.card_id,
				_rect_inside(hr, cell_r, 1.0)
			) or failed
			hover.visible = true
		var bump := float(card.get_meta("pack_hover_bump", 0.0)) if card.has_meta("pack_hover_bump") else 0.0
		failed = _check(
			failed,
			"pack hover bump ≤ 1.03 (%s)" % card.card_id,
			bump > 0.0 and bump <= 1.03001
		) or failed
		## Simulate hover lift and assert the scaled rect still fits the cell.
		if card.has_method("_on_in"):
			card.call("_on_in")
			await process_frame
			await process_frame
			## Snap tween: force the lifted scale so we do not wait on animation.
			var rest_s: Vector2 = card.get("_rest_scale") as Vector2
			card.scale = rest_s * bump
			await process_frame
			var hovered_r: Rect2 = card.get_global_rect()
			failed = _check(
				failed,
				"hovered card inside cell (%s)" % card.card_id,
				_rect_inside(hovered_r, cell_r, 2.0)
			) or failed
			if card.has_method("_on_out"):
				card.call("_on_out")
			card.scale = rest_s
		## Visible slice of the cell (inside the scroll viewport) must stay in plate open.
		var scroll: Control = ui.get_node_or_null("LeavePoolScroll") as Control
		if scroll != null:
			var visible_cell: Rect2 = cell_r.intersection(scroll.get_global_rect())
			if visible_cell.size.x > 1.0 and visible_cell.size.y > 1.0:
				failed = _check(
					failed,
					"visible cell inside plate inner (%s)" % card.card_id,
					_rect_inside(visible_cell, plate_inner, 10.0)
				) or failed
		## No tiny leave chip / leave label under cards.
		if wrap.get_node_or_null("LeaveChip") != null:
			leave_chip_found = true
		for ch in wrap.get_children():
			if ch is FitLabelBox and str((ch as FitLabelBox).copy_key) == "carry3.overlay.leave":
				leave_chip_found = true
		var star = card.get("_new_star")
		var starred: bool = star != null and star.visible
		if str(card.card_id) == "da_boot":
			star_on_claimed = starred
		elif str(card.card_id) == "crossbow":
			star_on_new = starred
		## Sprites must resolve when dungeon_art is wired (not blank plates).
		var icon = card.get("_icon")
		if icon != null and icon is TextureRect:
			failed = _check(
				failed,
				"item sprite present (%s)" % card.card_id,
				(icon as TextureRect).texture != null
			) or failed

	failed = _check(failed, "ability text visible on pool card", saw_ability) or failed
	failed = _check(failed, "new star on unclaimed crossbow", star_on_new) or failed
	failed = _check(failed, "no new star on claimed boot", not star_on_claimed) or failed
	failed = _check(failed, "no leave chip under pool cards", not leave_chip_found) or failed
	## Three columns so the pool fills the plate (not two narrow cols + empty middle).
	failed = _check(failed, "pool uses 3 columns", int(ui.POOL_COLS) == 3) or failed

	## READY caption min font.
	var cap: FitLabelBox = ui.get_node_or_null("Carry3Caption") as FitLabelBox
	if cap == null:
		## Built without a fixed name — find by copy key.
		cap = _find_ready_caption(ui)
	failed = _check(failed, "ready caption present", cap != null) or failed
	if cap != null:
		failed = _check(
			failed,
			"ready caption min font >= %d" % ui.ready_min_font(),
			int(cap.min_font_size) >= int(ui.ready_min_font())
		) or failed
		var lab: Label = cap.get_node_or_null("Label") as Label
		if lab != null:
			var applied: int = int(lab.get_theme_font_size("font_size"))
			failed = _check(
				failed,
				"ready applied font >= %d (got %d)" % [ui.ready_min_font(), applied],
				applied >= int(ui.ready_min_font())
			) or failed
		## Caption sits inside / near plate without colliding the outer frame hard.
		failed = _check(
			failed,
			"ready caption inside panel",
			_rect_inside(ui.delve_caption_rect(), plate_r, 4.0)
		) or failed

	## Pip purse: selecting adds a packed row inside the bag zone and spends pips.
	ui._toggle(101)
	await process_frame
	await process_frame
	await process_frame
	failed = _check(failed, "selection has crossbow", ui._selection == [101]) or failed
	var bag: Control = ui.get_node_or_null("BagZone") as Control
	var filled := 0
	if bag != null:
		var bag_r: Rect2 = Rect2(bag.global_position, bag.size)
		for slot in bag.get_children():
			if not (slot is Control) or not str(slot.name).begins_with("Slot_"):
				continue
			if int(slot.get_meta("uid", -1)) == 101:
				filled += 1
				failed = _check(failed, "bag row inside bag zone", _rect_inside((slot as Control).get_global_rect(), bag_r, 1.0)) or failed
	failed = _check(failed, "one bag row filled", filled == 1) or failed
	var pip_row: Control = bag.get_node_or_null("PipRow") as Control if bag != null else null
	failed = _check(failed, "pip row present", pip_row != null) or failed
	if pip_row != null:
		failed = _check(failed, "pip row spends 4 for uncommon", int(pip_row.get("spent")) == 4 and int(pip_row.get("fresh")) + int(pip_row.get("saved")) == 8) or failed
	failed = _check(failed, "delve ready within purse", not ui._delve_btn.disabled) or failed
	## Pack two Uncommons + Counting Beads (Uncommon) = 12 > 8: Delve locks.
	ui._toggle(404)
	await process_frame
	ui._toggle(606)
	await process_frame
	failed = _check(failed, "delve locked when overspent", ui._delve_btn.disabled) or failed
	ui._toggle(404)
	await process_frame
	ui._toggle(606)
	await process_frame

	## Chosen pool card looks chosen (dim / mark), not removed without feedback.
	var chosen_marked := false
	var empty_checkbox := false
	if pool != null:
		for wrap in pool.get_children():
			if wrap is Control and int(wrap.get_meta("uid", -1)) == 101:
				chosen_marked = bool(wrap.get_meta("chosen", false)) or wrap.get_node_or_null("ChosenMark") != null
				## Old empty 32×32 keep_rim_64 checkbox must stay gone.
				var mark: Control = wrap.get_node_or_null("ChosenMark") as Control
				if mark != null and mark.size.x <= 36.0 and mark.size.y <= 36.0 and not (mark is NinePatchRect):
					empty_checkbox = true
	failed = _check(failed, "chosen pool card marked", chosen_marked) or failed
	failed = _check(failed, "no tiny empty checkbox mark", not empty_checkbox) or failed

	## Plate hides when overlay closes (Dec 9 keep).
	## Closing fades the screen out, so wait for it to finish before looking.
	await ui.close_overlay()
	await process_frame
	await process_frame
	var plate: CanvasItem = ui.get_node_or_null("Carry3Plate") as CanvasItem
	failed = _check(failed, "overlay closed", not ui.is_overlay_open()) or failed
	failed = _check(failed, "plate hidden on close", plate == null or not plate.visible) or failed

	## Also assert pool/bag zones themselves sit in the plate open.
	failed = _check(
		failed,
		"pool rect inside plate inner",
		_rect_inside(ui.pool_rect(), plate_inner, 12.0)
	) or failed
	failed = _check(
		failed,
		"bag zone inside plate inner",
		_rect_inside(ui.bag_zone_rect(), plate_inner, 12.0)
	) or failed

	host.queue_free()
	if failed:
		print(FAIL_MARK)
		quit(1)
		return
	print(OK_MARK)
	quit(0)


func _ability_fits(ability: Control) -> bool:
	## RichTextLabel: content height should not exceed the control height by more than a px.
	if ability is RichTextLabel:
		var rtl: RichTextLabel = ability
		## Force a content update.
		var content_h: float = rtl.get_content_height()
		if content_h <= 1.0:
			return true
		return content_h <= rtl.size.y + 2.0
	return true


func _rect_inside(inner: Rect2, outer: Rect2, pad: float = 0.0) -> bool:
	var o := outer.grow(pad)
	return (
		inner.position.x >= o.position.x - 0.5
		and inner.position.y >= o.position.y - 0.5
		and inner.end.x <= o.end.x + 0.5
		and inner.end.y <= o.end.y + 0.5
	)


func _find_ready_caption(ui: Node) -> FitLabelBox:
	for n in ui.get_children():
		if n is FitLabelBox and str((n as FitLabelBox).copy_key).begins_with("carry3.overlay."):
			var key := str((n as FitLabelBox).copy_key)
			if key == "carry3.overlay.ready" or key == "carry3.overlay.locked":
				return n
	## After set_copy the key stays ready/locked; also accept any FitLabelBox overlapping DELVE_CAP.
	for n in ui.get_children():
		if n is FitLabelBox:
			var r: Rect2 = (n as Control).get_rect()
			if absf(r.position.y - ui.delve_caption_rect().position.y) < 4.0:
				return n
	return null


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
		"da_boot": {"id": "da_boot", "pool": 1, "status": "live", "name": "Boot"},
		"net": {"id": "net", "pool": 1, "status": "live", "name": "Net"},
		"longbow": {"id": "longbow", "pool": 2, "status": "live", "name": "Longbow"},
		"throwing_knife": {"id": "throwing_knife", "pool": 1, "status": "live", "name": "Throwing Knife"},
		"counting_beads": {"id": "counting_beads", "pool": 2, "status": "live", "name": "Counting Beads"},
	}
	var sfx = null
	var swiped: Dictionary = {}

	func is_cabinet_claimed(id: String) -> bool:
		return bool(claimed.get(str(id), false))

	func is_swiped(id: String) -> bool:
		return bool(swiped.get(str(id), false)) or is_cabinet_claimed(id)
