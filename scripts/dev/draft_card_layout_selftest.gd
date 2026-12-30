extends SceneTree
## Draft + soup (rest-zone) item cards: one Ability line, no hover double-text,
## no sibling text overlap, no overflow past the gold rim — for EVERY catalog item.
## Run: godot --headless --path . --script res://scripts/dev/draft_card_layout_selftest.gd
## Expect: DRAFT_CARD_LAYOUT_OK

const LIB := preload("res://scripts/dev/every_card_lib.gd")
const DELVE_DRAFT := preload("res://scripts/delve_draft.gd")
const ITEM_CARD := preload("res://scripts/item_card.gd")

var lib
var _failed := 0
var _checked := 0


func _initialize() -> void:
	lib = LIB.new()
	call_deferred("_run")


func _run() -> void:
	if not await lib.boot(self):
		print("FAIL main did not boot")
		print("DRAFT_CARD_LAYOUT_FAIL")
		quit(1)
		return
	var main = lib.main
	## Quiet chrome so draft cards are not buried under hub overlays.
	for key in ["playtest_hub", "playtest_intro", "playtest_feedback", "playtest_tier", "home_cabin"]:
		if main.get(key) is CanvasItem:
			(main.get(key) as CanvasItem).visible = false

	var ids: Array = _item_ids(main)
	_check("catalog has items", ids.size() > 0)
	print("ITEMS %d" % ids.size())

	## Shared pick-two host (main draft + soup both mount ItemCards here).
	var draft_host: Control = DELVE_DRAFT.new()
	root.add_child(draft_host)
	draft_host.setup()
	draft_host.visible = true
	draft_host.position = Vector2(600, 200)

	## Soup draft host when available (same card builder; layout in the rest overlay).
	var soup_draft: Control = null
	if main.rope_exit != null and main.rope_exit.soup != null:
		soup_draft = main.rope_exit.soup.get("_draft") as Control

	for id in ids:
		var it: Dictionary = _make_item(main, str(id))
		if it.is_empty():
			_check("%s buildable" % id, false)
			continue
		await _assert_card_flow(main, draft_host, "delve", it)
		if soup_draft != null and soup_draft.has_method("present"):
			await _assert_card_flow(main, soup_draft, "soup", it)

	draft_host.queue_free()
	print("CHECKED %d card states" % _checked)
	if _failed > 0:
		print("DRAFT_CARD_LAYOUT_FAIL")
		quit(1)
		return
	print("DRAFT_CARD_LAYOUT_OK")
	quit(0)


func _item_ids(main) -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	## Prefer runtime live list; fall back to catalog table.
	if main.has_method("ids_to_run") == false:
		pass
	var live: Array = []
	if "items_by_id" in main and typeof(main.items_by_id) == TYPE_DICTIONARY:
		for id in main.items_by_id.keys():
			var row: Dictionary = main.items_by_id[id]
			if str(row.get("status", "live")) == "hold" or str(row.get("status", "live")) == "retired":
				continue
			live.append(str(id))
	live.sort()
	for id in live:
		if seen.has(id):
			continue
		seen[id] = true
		out.append(id)
	if out.is_empty():
		var f := FileAccess.open("res://data/runtime.json", FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				for id in parsed.get("items", []):
					out.append(str(id))
	return out


func _make_item(main, id: String) -> Dictionary:
	if main.has_method("_make_item"):
		var got = main.call("_make_item", id)
		if typeof(got) == TYPE_DICTIONARY and not (got as Dictionary).is_empty():
			return got as Dictionary
	if main.has_method("_cabin_item_from_id"):
		var cabin = main.call("_cabin_item_from_id", id)
		if typeof(cabin) == TYPE_DICTIONARY and not (cabin as Dictionary).is_empty():
			var it: Dictionary = (cabin as Dictionary).duplicate(true)
			if int(it.get("uid", 0)) <= 0:
				it["uid"] = 900000 + absi(id.hash() % 100000)
			return it
	return {}


func _assert_card_flow(main, host: Control, lane: String, it: Dictionary) -> void:
	var id: String = str(it.get("card_id", "?"))
	var card: Control = main._delve_draft_card(it)
	_check("%s/%s card built" % [lane, id], card != null)
	if card == null:
		return
	## Mount like a real pick-two (second slot empty so layout is still valid).
	if host.has_method("present"):
		host.call("present", "", "", card, null, it, {})
	else:
		host.add_child(card)
	for _i in 8:
		await process_frame
	_assert_card_state(main, card, it, lane, id, false)
	## Hover path that used to force the Shift equation on top of Ability.
	if main.has_method("_present_item_plate"):
		main.call("_present_item_plate", it, card)
	elif card.has_method("show_formula"):
		card.call("show_formula", true)
	for _j in 4:
		await process_frame
	_assert_card_state(main, card, it, lane, id, true)
	## Unhover restore.
	if main.has_method("_on_item_unhovered"):
		main.call("_on_item_unhovered")
	elif card.has_method("show_formula"):
		card.call("show_formula", false)
	if host.has_method("hide_draft"):
		host.call("hide_draft")
	elif is_instance_valid(card):
		card.queue_free()
	for _k in 2:
		await process_frame


func _assert_card_state(main, card: Control, it: Dictionary, lane: String, id: String, hovered: bool) -> void:
	_checked += 1
	var tag: String = "%s/%s/%s" % [lane, id, "hover" if hovered else "idle"]
	_check("%s showcase" % tag, card.has_method("is_showcase") and bool(card.call("is_showcase")))
	## Option A relic slabs: compact plate + Long ability (not classic 236×400 Ability plate).
	if card.has_method("is_relic_slab"):
		_check("%s relic slab" % tag, bool(card.call("is_relic_slab")))
	var want_w: float = float(ITEM_CARD.RELIC_W)
	var plate: Vector2 = card.custom_minimum_size
	if plate.x < 1.0:
		plate = card.size
	_check("%s compact relic width ≤220 (got %.0f)" % [tag, plate.x], plate.x <= 220.0 and plate.x >= want_w - 8.0)
	var desc: Array = _desc_labels(card)
	_check("%s one description block (got %d)" % [tag, desc.size()], desc.size() == 1)
	if not hovered and main.has_method("_item_rule"):
		var hover: Dictionary = main._item_rule(it)
		_check("%s hover equation empty" % tag, str(hover.get("equation", "")).strip_edges() == "")
		var ab: String = str(it.get("ability", "")).strip_edges()
		var ex: String = str(it.get("explainer", "")).strip_edges()
		var hover_body: String = str(hover.get("body", "")).strip_edges()
		if ab != "" and ab != "---":
			_check("%s hover body nonempty" % tag, hover_body != "")
		if ex != "" and ex != ab and hover_body.find(ex) >= 0 and ab.find(ex) < 0:
			_check("%s hover is Ability, not Long ability" % tag, false)
	## Formula (_eq) must stay hidden on showcase — even after hover inject.
	var eq: RichTextLabel = _find_eq(card)
	if eq != null:
		_check("%s formula hidden" % tag, not eq.visible or eq.text.strip_edges() == "" or eq.text == "[center][/center]")
	if desc.size() == 1:
		var body: RichTextLabel = desc[0]
		## Relic slabs print Long ability (fall back to Ability) with keyword chips.
		var want: String = str(it.get("explainer", "")).strip_edges()
		if want == "" or (main.has_method("_is_formula_placeholder_explainer") and bool(main.call("_is_formula_placeholder_explainer", want))):
			want = str(it.get("ability", "")).strip_edges()
		if want != "":
			_check("%s body non-empty" % tag, body.get_parsed_text().strip_edges() != "")
	_check("%s no desc overlap" % tag, not _desc_overlaps_siblings(card, desc))
	_check("%s no desc overflow" % tag, not _desc_overflows(card, desc))
	## Banned player-facing words on the plate (Nathan: never Tier/Weak/Tough/Deadly/Swipe).
	var banned := ["Tier", "Weak", "Tough", "Deadly", "Swipe"]
	for rtl_v in desc:
		var rtl: RichTextLabel = rtl_v as RichTextLabel
		if rtl == null:
			continue
		var plain: String = rtl.get_parsed_text()
		for bad in banned:
			if plain.find(bad) >= 0:
				_check("%s no banned word %s" % [tag, bad], false)


func _desc_labels(card: Control) -> Array:
	## Showcase Ability is the only RichTextLabel that is a direct content description
	## under the card column (not the face equation inside NumHost).
	var out: Array = []
	for n in _all_text_controls(card):
		if not (n is RichTextLabel):
			continue
		var rtl: RichTextLabel = n
		if not rtl.visible:
			continue
		var plain: String = rtl.get_parsed_text().strip_edges()
		if plain == "":
			continue
		## Skip OR dual-number face and empty centers.
		if rtl.get_parent() != null and str(rtl.get_parent().name).find("Num") >= 0:
			## Equation lives under the face host — counts as a second description if visible.
			out.append(rtl)
			continue
		## Ability RichTextLabel sits in the main column.
		out.append(rtl)
	## Title is FitLabelBox (not RichTextLabel). Face glyphs are TextureRect/Label numbers.
	return out


func _find_eq(card: Control) -> RichTextLabel:
	for n in _all_text_controls(card):
		if not (n is RichTextLabel):
			continue
		var rtl: RichTextLabel = n
		var p: Node = rtl.get_parent()
		if p != null and p is Control and (p as Control).clip_contents:
			## Num host clips; equation is a full-rect child there.
			if rtl.autowrap_mode != TextServer.AUTOWRAP_OFF:
				return rtl
	return null


func _all_text_controls(node: Node) -> Array:
	var out: Array = []
	_collect_text(node, out)
	return out


func _collect_text(node: Node, out: Array) -> void:
	if node is Label or node is RichTextLabel:
		out.append(node)
	for c in node.get_children():
		_collect_text(c, out)


## Ability must not collide with other visible text blocks (title / formula / face words).
func _desc_overlaps_siblings(card: Control, desc: Array) -> bool:
	if desc.is_empty():
		return false
	for d_v in desc:
		var d: Control = d_v as Control
		if d == null:
			continue
		var dr := _ctrl_rect(d).grow(-1.0)
		for n in _all_text_controls(card):
			var other: Control = n as Control
			if other == null or other == d or not other.visible or other.modulate.a < 0.05:
				continue
			if _is_ancestor(d, other) or _is_ancestor(other, d):
				continue
			## Face pip numbers sit in the glyph host — fine next to Ability below.
			if _under_face_host(other):
				continue
			var o_r := _ctrl_rect(other)
			if o_r.size.x < 1.0 or o_r.size.y < 1.0:
				continue
			if dr.intersects(o_r):
				var inter: Rect2 = dr.intersection(o_r)
				if inter.get_area() > 8.0:
					print("OVERLAP desc vs %s area=%.1f" % [other.name, inter.get_area()])
					return true
	return false


func _under_face_host(n: Node) -> bool:
	var p: Node = n
	while p != null:
		if str(p.name) == "Face":
			return true
		## NumHost clips face glyphs / equation / live number.
		if p is Control and (p as Control).clip_contents:
			return true
		p = p.get_parent()
	return false


func _is_ancestor(a: Node, b: Node) -> bool:
	var n: Node = b.get_parent()
	while n != null:
		if n == a:
			return true
		n = n.get_parent()
	return false


## Ability (and only Ability) must stay inside the gold rim.
func _desc_overflows(card: Control, desc: Array) -> bool:
	var card_r := Rect2(card.global_position, card.size)
	if card_r.size.x < 8.0 or card_r.size.y < 8.0:
		card_r.size = card.get_combined_minimum_size()
	## Outline / nearest-filter slop.
	card_r = card_r.grow(2.0)
	for d_v in desc:
		var d: Control = d_v as Control
		if d == null or not d.visible:
			continue
		var r := _ctrl_rect(d)
		if r.size.x < 0.5 or r.size.y < 0.5:
			continue
		if r.position.x < card_r.position.x \
			or r.position.y < card_r.position.y \
			or r.position.x + r.size.x > card_r.position.x + card_r.size.x \
			or r.position.y + r.size.y > card_r.position.y + card_r.size.y:
			print("OVERFLOW desc rect=%s card=%s" % [r, card_r])
			return true
	return false


func _ctrl_rect(ctrl: Control) -> Rect2:
	var r := Rect2(ctrl.global_position, ctrl.size)
	if r.size.x < 0.5 or r.size.y < 0.5:
		r.size = ctrl.get_combined_minimum_size()
	return r


func _check(label: String, ok: bool) -> void:
	print("CASE %s ok=%s" % [label, ok])
	if not ok:
		_failed += 1
