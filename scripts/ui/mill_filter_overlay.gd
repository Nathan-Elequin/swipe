extends Control
## Developer mill filter. F12 / old Play Latest. Not player-facing copy.

signal closed
signal wipe_wanted

const FILTER := preload("res://scripts/tools/mill_filter.gd")
const REVIEW_STAGE := preload("res://scripts/review_stage.gd")
const BUCKET := preload("res://scripts/bucket_rules.gd")
const PARCHMENT := preload("res://scripts/ui/parchment_card.gd")

var filter: RefCounted
var art
var monsters_by_id: Dictionary = {}
var items_by_id: Dictionary = {}
var outing_live: bool = false
var confirm_open: bool = false

var _items_col: VBoxContainer
var _mons_col: VBoxContainer
var _status: Label
var _wipe_btn: Button
var _confirm_row: HBoxContainer


func setup(f: RefCounted, dungeon_art, monsters: Dictionary, items: Dictionary) -> void:
	filter = f
	art = dungeon_art
	monsters_by_id = monsters
	items_by_id = items
	if name == "":
		name = "MillFilter"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 420
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	add_to_group("key_modal")
	_build()


func open_overlay(run_live: bool) -> void:
	outing_live = run_live
	confirm_open = false
	visible = true
	move_to_front()
	_rebuild_lists()
	_sync_footer()


func hide_overlay() -> void:
	visible = false
	confirm_open = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			hide_overlay()
			get_viewport().set_input_as_handled()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			hide_overlay()
	)
	add_child(dim)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", PARCHMENT.paper_style())
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(1480, 920)
	panel.offset_left = -740
	panel.offset_right = 740
	panel.offset_top = -460
	panel.offset_bottom = 460
	add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	var title := Label.new()
	title.text = "Mill filter"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("3a2414"))
	col.add_child(title)

	var hint := Label.new()
	hint.text = "Click a sprite to keep it out of draws. F10 is still biome haze. F12 closes this. Marks last until you Stop Play."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color("5a3a22"))
	col.add_child(hint)

	col.add_child(_chip_row("Review", REVIEW_STAGE.STAGES, _on_review_chip))
	col.add_child(_chip_row("Pool", ["1", "2", "3", "4", "5"], _on_pool_chip))
	col.add_child(_chip_row("Rank", ["Minion / Common", "Elite / Uncommon", "Boss / Rare"], _on_rank_chip))
	col.add_child(_chip_row("Item type", ["Attack", "Defense", "Cheese", "Utility"], _on_mix_chip))

	var lists := HBoxContainer.new()
	lists.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lists.add_theme_constant_override("separation", 16)
	col.add_child(lists)

	_items_col = _kind_column("Items")
	_mons_col = _kind_column("Monsters")
	lists.add_child(_wrap_scroll(_items_col))
	lists.add_child(_wrap_scroll(_mons_col))

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	col.add_child(foot)
	_status = Label.new()
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", Color("3a2414"))
	foot.add_child(_status)
	foot.add_child(_plank("All on", _on_all_on))
	_wipe_btn = _plank("Wipe outing", _on_wipe)
	foot.add_child(_wipe_btn)
	foot.add_child(_plank("Close", hide_overlay))

	_confirm_row = HBoxContainer.new()
	_confirm_row.add_theme_constant_override("separation", 10)
	_confirm_row.visible = false
	col.add_child(_confirm_row)
	var ask := Label.new()
	ask.text = "End this outing (no haul). Cabin save stays. Then start again with this mill."
	ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ask.add_theme_font_size_override("font_size", 15)
	ask.add_theme_color_override("font_color", Color("6b1008"))
	_confirm_row.add_child(ask)
	_confirm_row.add_child(_plank("Confirm wipe", _on_wipe_yes))
	_confirm_row.add_child(_plank("Keep outing", _on_wipe_no))


func _wrap_scroll(inner: Control) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(inner)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return sc


func _kind_column(caption: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var lab := Label.new()
	lab.text = caption
	lab.add_theme_font_size_override("font_size", 20)
	lab.add_theme_color_override("font_color", Color("3a2414"))
	box.add_child(lab)
	return box


func _chip_row(caption: String, labels: Array, cb: Callable) -> HFlowContainer:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("separation", 6)
	var lab := Label.new()
	lab.text = caption
	lab.add_theme_font_size_override("font_size", 14)
	lab.add_theme_color_override("font_color", Color("3a2414"))
	row.add_child(lab)
	for i in labels.size():
		var b := Button.new()
		b.text = str(labels[i])
		b.custom_minimum_size = Vector2(0, 28)
		_dress_small(b)
		var idx: int = i
		b.pressed.connect(func() -> void:
			cb.call(idx, labels[idx], b)
		)
		row.add_child(b)
	return row


func _dress_small(b: Button) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("dcc9a8")
	sb.border_color = Color("5a3d22")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_color_override("font_color", Color("3a2414"))
	b.custom_minimum_size.y = 28


func _plank(caption: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(120, 40)
	PARCHMENT.dress_button(b, 0.0, caption == "Confirm wipe")
	b.pressed.connect(cb)
	return b


func _on_review_chip(idx: int, _label: Variant, _btn: Button) -> void:
	var stage: String = str(REVIEW_STAGE.STAGES[idx])
	var turning_off: bool = _majority_on_for(func(kind: String, card: Dictionary) -> bool:
		return REVIEW_STAGE.of_card(card) == stage
	)
	filter.stamp_review("item", stage, turning_off, monsters_by_id, items_by_id)
	filter.stamp_review("monster", stage, turning_off, monsters_by_id, items_by_id)
	_rebuild_lists()
	_sync_footer()


func _on_pool_chip(idx: int, _label: Variant, _btn: Button) -> void:
	var pool: int = idx + 1
	var turning_off: bool = _majority_on_for(func(_kind: String, card: Dictionary) -> bool:
		return BUCKET.of_card(card) == pool
	)
	filter.stamp_pool("item", pool, turning_off, monsters_by_id, items_by_id)
	filter.stamp_pool("monster", pool, turning_off, monsters_by_id, items_by_id)
	_rebuild_lists()
	_sync_footer()


func _on_rank_chip(idx: int, _label: Variant, _btn: Button) -> void:
	var tier: int = idx + 1
	var turning_off: bool = _majority_on_for(func(kind: String, card: Dictionary) -> bool:
		return int(card.get("tier", 1)) == tier
	)
	filter.stamp_rank("item", tier, turning_off, monsters_by_id, items_by_id)
	filter.stamp_rank("monster", tier, turning_off, monsters_by_id, items_by_id)
	_rebuild_lists()
	_sync_footer()


func _on_mix_chip(idx: int, _label: Variant, _btn: Button) -> void:
	var mix: String = str(FILTER.MIX[idx])
	var turning_off: bool = true
	var on_n: int = 0
	var off_n: int = 0
	for id in filter.live_ids("item", monsters_by_id, items_by_id):
		if filter.mix_type(items_by_id[id]) != mix:
			continue
		if filter.is_off("item", id):
			off_n += 1
		else:
			on_n += 1
	turning_off = on_n >= off_n
	filter.stamp_mix("item", mix, turning_off, monsters_by_id, items_by_id)
	_rebuild_lists()
	_sync_footer()


func _majority_on_for(pred: Callable) -> bool:
	var on_n: int = 0
	var off_n: int = 0
	for kind in ["item", "monster"]:
		var by: Dictionary = items_by_id if kind == "item" else monsters_by_id
		for id in filter.live_ids(kind, monsters_by_id, items_by_id):
			if not pred.call(kind, by[id]):
				continue
			if filter.is_off(kind, id):
				off_n += 1
			else:
				on_n += 1
	return on_n >= off_n


func _on_all_on() -> void:
	filter.clear()
	_rebuild_lists()
	_sync_footer()


func _on_wipe() -> void:
	if not outing_live:
		hide_overlay()
		return
	confirm_open = true
	_confirm_row.visible = true


func _on_wipe_yes() -> void:
	confirm_open = false
	_confirm_row.visible = false
	hide_overlay()
	wipe_wanted.emit()


func _on_wipe_no() -> void:
	confirm_open = false
	_confirm_row.visible = false


func _rebuild_lists() -> void:
	_fill_kind(_items_col, "item", items_by_id)
	_fill_kind(_mons_col, "monster", monsters_by_id)


func _fill_kind(box: VBoxContainer, kind: String, by: Dictionary) -> void:
	var doomed: Array = []
	for child in box.get_children():
		if child is Label:
			continue
		doomed.append(child)
	for gone in doomed:
		box.remove_child(gone)
		gone.free()
	var ids: PackedStringArray = filter.live_ids(kind, monsters_by_id, items_by_id)
	for i in ids.size():
		var id: String = str(ids[i])
		var card: Dictionary = by.get(id, {})
		box.add_child(_row(kind, id, i, card))


func _row(kind: String, id: String, index: int, card: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var turned_off: bool = filter.is_off(kind, id)
	var rim: Color = filter.rank_ink(card)
	var mix: Color = filter.mix_ink(card) if kind == "item" else rim
	var spr := TextureRect.new()
	spr.custom_minimum_size = Vector2(40, 40)
	spr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.texture = _tex(kind, id)
	spr.modulate = Color(0.45, 0.45, 0.45, 1.0) if turned_off else Color.WHITE
	row.add_child(spr)
	var name_l := Label.new()
	name_l.text = str(card.get("name", id))
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.add_theme_font_size_override("font_size", 15)
	name_l.add_theme_color_override("font_color", mix if kind == "item" else rim)
	if turned_off:
		name_l.add_theme_color_override("font_color", Color("6a5f52"))
	row.add_child(name_l)
	var mark := Label.new()
	mark.text = "off" if turned_off else "on"
	mark.add_theme_font_size_override("font_size", 13)
	mark.add_theme_color_override("font_color", Color("6b1008") if turned_off else Color("2a5a2a"))
	row.add_child(mark)
	var cut_off := Button.new()
	cut_off.text = "Off below"
	cut_off.custom_minimum_size = Vector2(88, 28)
	_dress_small(cut_off)
	cut_off.pressed.connect(func() -> void:
		filter.cutoff(kind, index, true, monsters_by_id, items_by_id)
		_rebuild_lists()
		_sync_footer()
	)
	row.add_child(cut_off)
	var cut_on := Button.new()
	cut_on.text = "On below"
	cut_on.custom_minimum_size = Vector2(84, 28)
	_dress_small(cut_on)
	cut_on.pressed.connect(func() -> void:
		filter.cutoff(kind, index, false, monsters_by_id, items_by_id)
		_rebuild_lists()
		_sync_footer()
	)
	row.add_child(cut_on)
	spr.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			filter.toggle(kind, id)
			_rebuild_lists()
			_sync_footer()
	)
	name_l.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			filter.toggle(kind, id)
			_rebuild_lists()
			_sync_footer()
	)
	name_l.mouse_filter = Control.MOUSE_FILTER_STOP
	spr.mouse_filter = Control.MOUSE_FILTER_STOP
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("e9dcc0") if not turned_off else Color("cfc3ad")
	sb.border_color = rim
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	frame.add_theme_stylebox_override("panel", sb)
	frame.add_child(row)
	return frame


func _tex(kind: String, id: String) -> Texture2D:
	if art == null:
		return null
	if kind == "item" and art.has_method("item_tex"):
		return art.item_tex(id)
	if kind == "monster" and art.has_method("monster_still"):
		return art.monster_still(id)
	return null


func _sync_footer() -> void:
	var items_on: int = filter.count_on("item", monsters_by_id, items_by_id)
	var mons_on: int = filter.count_on("monster", monsters_by_id, items_by_id)
	var items_n: int = filter.live_ids("item", monsters_by_id, items_by_id).size()
	var mons_n: int = filter.live_ids("monster", monsters_by_id, items_by_id).size()
	_status.text = "Items %s / %s on · Monsters %s / %s on" % [items_on, items_n, mons_on, mons_n]
	if _wipe_btn:
		_wipe_btn.visible = outing_live
		_wipe_btn.text = "Wipe outing" if outing_live else "Close"
	if _confirm_row and not confirm_open:
		_confirm_row.visible = false
