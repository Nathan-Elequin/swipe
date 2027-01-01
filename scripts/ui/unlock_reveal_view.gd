extends Control
## Shared New Unlocks presentation: Heirloom Trunk (items) + Looming Spotlight Stage (monsters).
## Used by bucket_reveal.gd and will_reveal_card.gd. Presentation only — unlock math unchanged.
## Never shows the word "Tier". Never draws a giant star.

signal card_hovered(kind: String, card_id: String, slot: Control)
signal card_unhovered
signal page_changed(page_i: int, page_count: int)
signal dismiss_requested
signal reveal_advanced

const COPY := preload("res://scripts/player_copy.gd")
const STYLE := preload("res://scripts/ui/unlock_reveal_style.gd")
const MODEL := preload("res://scripts/ui/unlock_reveal_model.gd")
const BAR := preload("res://scripts/ui/unlock_reveal_bar.gd")
const SFX := preload("res://scripts/ui/unlock_reveal_sfx.gd")
const GAME_FONTS := preload("res://scripts/ui/game_fonts.gd")
const RANKS := preload("res://scripts/ui/rank_colors.gd")
const DUNGEON_ART := preload("res://scripts/dungeon_art.gd")
const JUICE := preload("res://scripts/fx/juice_ui.gd")
const STAT_ICON := preload("res://scripts/ui/unlock_stat_icon.gd")
const SKULL := "res://assets/icons/skull.svg"

const CABIN_BG := "res://assets/dungeon/home/rooms/room_main.png"
const CABIN_BG_ALT := "res://assets/dungeon/home/cabin_interior.png"
const PER_PAGE := 3
## Compact enough that 3 cards arc above the trunk without overlap/clip.
const ITEM_CARD := Vector2(176, 268)
## Monster column: sprite stands in the beam; plate sits under the floor pool.
const MON_SPRITE := Vector2(128, 140)
const MON_PLATE := Vector2(188, 210)
const MON_SCALE := [1.0, 1.12, 1.26]
const TRUNK_NATIVE := Vector2(168, 112)

var sfx_node: Node = null
var _sfx: Node = null
var _art = null

var _items: Array = []
var _monsters: Array = []
var _page_i: int = 0
var _revealed_on_page: Dictionary = {} ## "item:0" / "monster:1" -> true
var _busy: bool = false
var _reduce_motion: bool = false
var _clock: float = 0.0
var _flip_queue: Array = []
var _flip_i: int = 0
var _active_tweens: Array = [] ## Tweens to kill on page rebuild

var will_bar: Control = null
var trunk_panel: Control = null
var stage_panel: Control = null
var title_box: Control = null
var sub_box: Control = null
var dismiss_btn: Button = null
var page_dots: HBoxContainer = null
var _trunk_stage: Control = null
var _stage_stage: Control = null
var _trunk_art: Control = null ## HeirloomTrunkProp (texture or drawn open trunk)
var _item_host: Control = null
var _monster_host: Control = null
var _item_slots: Array = []
var _monster_slots: Array = []
var _built: bool = false


func _ready() -> void:
	if not _built:
		build()


func build() -> void:
	if _built:
		return
	_built = true
	name = "UnlockRevealView"
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sfx = SFX.new()
	_sfx.name = "RevealSfx"
	_sfx.game_sfx = sfx_node
	add_child(_sfx)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)

	title_box = FitLabelBox.make()
	title_box.show_frame = false
	title_box.padding = 0
	title_box.max_font_size = 52
	title_box.min_font_size = 22
	title_box.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_box.custom_minimum_size = Vector2(720, 56)
	title_box.font_color = Color("f0d78a")
	_dress_title(title_box, 48)
	col.add_child(title_box)

	sub_box = FitLabelBox.make()
	sub_box.show_frame = false
	sub_box.padding = 0
	sub_box.max_font_size = 20
	sub_box.min_font_size = 14
	sub_box.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_box.custom_minimum_size = Vector2(640, 0)
	sub_box.font_color = Color("e6d7c4")
	sub_box.visible = false
	col.add_child(sub_box)

	will_bar = BAR.new()
	will_bar.visible = false
	will_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(will_bar)

	var halves := HBoxContainer.new()
	halves.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	halves.add_theme_constant_override("separation", 22)
	halves.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(halves)

	trunk_panel = _make_trunk_panel()
	halves.add_child(trunk_panel)
	stage_panel = _make_stage_panel()
	halves.add_child(stage_panel)

	page_dots = HBoxContainer.new()
	page_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	page_dots.add_theme_constant_override("separation", 10)
	page_dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(page_dots)

	var bar := CenterContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bar)
	dismiss_btn = FitButton.new()
	dismiss_btn.max_font_size = 26
	dismiss_btn.min_font_size = 16
	dismiss_btn.text = COPY.text("bucket.onward", "Onward")
	dismiss_btn.custom_minimum_size = Vector2(260, 64)
	dismiss_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dismiss_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_paint_button(dismiss_btn)
	dismiss_btn.pressed.connect(func() -> void: dismiss_requested.emit())
	bar.add_child(dismiss_btn)


func _dress_title(box, px: int) -> void:
	var font: Font = GAME_FONTS.display()
	if font != null:
		box.add_theme_font_override("font", font)
	var lab = box.get_node_or_null("Label")
	if lab == null and "_label" in box:
		lab = box._label
	if lab is Label:
		GAME_FONTS.dress_title(lab, px)
		lab.add_theme_color_override("font_color", Color("f0d78a"))
		lab.add_theme_color_override("font_outline_color", Color("1a0c06"))
		lab.add_theme_constant_override("outline_size", 10)


func _paint_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _btn_box(Color("241c14"), Color("e8c36a")))
	b.add_theme_stylebox_override("hover", _btn_box(Color("3a2e1c"), Color("f0d78a")))
	b.add_theme_stylebox_override("pressed", _btn_box(Color("1a140e"), Color("c4a574")))
	b.add_theme_stylebox_override("disabled", _btn_box(Color("16130f"), Color("5c5144")))
	b.add_theme_color_override("font_color", Color("f4ede3"))
	b.add_theme_color_override("font_hover_color", Color("fff6e4"))
	b.add_theme_color_override("font_disabled_color", Color("8a7d6c"))


func _btn_box(bg: Color, edge: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _make_trunk_panel() -> Control:
	var shell := PanelContainer.new()
	shell.name = "HeirloomTrunkPanel"
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Do not clip cards — names / abilities must stay readable.
	shell.clip_contents = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = STYLE.TRUNK_WOOD
	sb.border_color = Color("8a5a28")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	shell.add_theme_stylebox_override("panel", sb)

	var root := Control.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.clip_contents = false
	shell.add_child(root)
	_trunk_stage = root

	## Cabin atmosphere. room_main / cabin_interior in-repo are sparse marker PNGs;
	## CabinPanelBg falls back to warm plank wash so the panel still reads as a cabin.
	var bg := CabinPanelBg.new()
	bg.name = "CabinBg"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var head := Label.new()
	head.name = "ItemsHead"
	head.text = COPY.text("bucket.loot", "Items")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GAME_FONTS.dress_card_title(head, 34)
	head.add_theme_color_override("font_color", Color("f0d78a"))
	head.add_theme_color_override("font_outline_color", Color("1a0c06"))
	head.add_theme_constant_override("outline_size", 8)
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.offset_top = 6
	head.offset_bottom = 48
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(head)

	## Arc zone sits fully above the trunk band.
	_item_host = Control.new()
	_item_host.name = "ItemArc"
	_item_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_item_host.offset_top = 52
	_item_host.offset_bottom = -150
	_item_host.z_index = 2
	root.add_child(_item_host)

	## Large open heirloom trunk (opt_A). Positioned in _size_trunk() — sprite at
	## assets/ui/unlock/trunk_open.png (not the cabin prop path).
	_trunk_art = HeirloomTrunkProp.new()
	_trunk_art.name = "HeirloomTrunk"
	_trunk_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trunk_art.z_index = 4
	_trunk_art.position = Vector2(40, 400)
	_trunk_art.size = TRUNK_NATIVE * 2.0
	root.add_child(_trunk_art)

	return shell


func _make_stage_panel() -> Control:
	var shell := PanelContainer.new()
	shell.name = "SpotlightStagePanel"
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.clip_contents = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = STYLE.STAGE_VOID
	sb.border_color = Color("6a3038")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	shell.add_theme_stylebox_override("panel", sb)

	var root := StageCanvas.new()
	root.name = "StageRoot"
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.clip_contents = false
	shell.add_child(root)
	_stage_stage = root

	var head := Label.new()
	head.name = "MonstersHead"
	head.text = COPY.text("bucket.foes", "Monsters")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GAME_FONTS.dress_card_title(head, 34)
	head.add_theme_color_override("font_color", Color("f0d78a"))
	head.add_theme_color_override("font_outline_color", Color("1a0c06"))
	head.add_theme_constant_override("outline_size", 8)
	head.set_anchors_preset(Control.PRESET_TOP_WIDE)
	head.offset_top = 6
	head.offset_bottom = 48
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.z_index = 2
	root.add_child(head)

	_monster_host = Control.new()
	_monster_host.name = "MonsterStage"
	_monster_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_monster_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_monster_host.offset_top = 52
	_monster_host.offset_bottom = -8
	_monster_host.z_index = 2
	root.add_child(_monster_host)

	return shell


func set_title(text: String) -> void:
	if title_box != null:
		title_box.text = text


func set_subtitle(text: String) -> void:
	if sub_box == null:
		return
	var t := text.strip_edges()
	if t == "":
		sub_box.visible = false
		sub_box.text = ""
		sub_box.custom_minimum_size = Vector2(640, 0)
	else:
		sub_box.text = t
		sub_box.visible = true
		sub_box.custom_minimum_size = Vector2(640, 28)


func set_dismiss_text(text: String) -> void:
	if dismiss_btn != null:
		dismiss_btn.text = text


func show_timeline(tl: Dictionary) -> void:
	if will_bar == null:
		return
	if tl.is_empty() or int(tl.get("total", 0)) <= 0:
		will_bar.visible = false
		return
	var skull: Texture2D = load(SKULL) as Texture2D if ResourceLoader.exists(SKULL) else null
	will_bar.show_timeline(tl, STYLE.trunk_texture(), skull)
	will_bar.visible = true


func hide_timeline() -> void:
	if will_bar != null:
		will_bar.visible = false


## Normalize entry dictionaries from bucket (Loot/Foe) or Will (item/monster).
static func normalize_entry(entry: Dictionary) -> Dictionary:
	var out := entry.duplicate(true)
	var kind := str(out.get("kind", "")).to_lower()
	if kind in ["foe", "monster"]:
		out["kind"] = "monster"
	else:
		out["kind"] = "item"
	if not out.has("rank"):
		out["rank"] = clampi(int(out.get("tier", 1)), 1, 3)
	else:
		out["rank"] = clampi(int(out["rank"]), 1, 3)
	if not out.has("line") and out.has("ability"):
		out["line"] = str(out.get("ability", ""))
	if not out.has("ability") and out.has("line"):
		out["ability"] = str(out.get("line", ""))
	if not out.has("call") and out.has("call_name"):
		out["call"] = str(out.get("call_name", ""))
	return out


func set_entries(items: Array, monsters: Array) -> void:
	_items = []
	_monsters = []
	for e in items:
		if typeof(e) == TYPE_DICTIONARY:
			_items.append(normalize_entry(e))
	for e in monsters:
		if typeof(e) == TYPE_DICTIONARY:
			_monsters.append(normalize_entry(e))
	_items.sort_custom(func(a, b): return int(a.get("rank", 1)) < int(b.get("rank", 1)))
	_monsters.sort_custom(func(a, b): return int(a.get("rank", 1)) < int(b.get("rank", 1)))
	_page_i = 0
	_revealed_on_page.clear()
	_layout_visibility()
	_rebuild_page(true)
	## After items-only / monsters-only expand, re-layout once the HBox has a real size.
	call_deferred("_relayout_after_expand")


func _relayout_after_expand() -> void:
	if not is_inside_tree():
		return
	_size_trunk()
	_layout_item_arc()
	_layout_monster_row()
	if _trunk_art != null:
		_trunk_art.queue_redraw()
	if _stage_stage != null:
		_stage_stage.queue_redraw()


func page_count() -> int:
	var n := maxi(_items.size(), _monsters.size())
	if n <= 0:
		return 1
	return int(ceili(float(n) / float(PER_PAGE)))


func current_page() -> int:
	return _page_i


func item_count() -> int:
	return _items.size()


func monster_count() -> int:
	return _monsters.size()


func total_count() -> int:
	return _items.size() + _monsters.size()


func reachable_count() -> int:
	## Every unlock is on exactly one page slot.
	return total_count()


func is_busy() -> bool:
	return _busy


## How many cards are face-up across the whole unlock set (flip order).
## Earlier pages count as fully revealed; the current page uses `_revealed_on_page`.
func revealed_count() -> int:
	var order: Array = MODEL.flip_order(_items.size(), _monsters.size())
	var n := 0
	for step in order:
		var kind := str(step.get("kind", "item"))
		var i: int = int(step.get("i", 0))
		var page: int = int(i / PER_PAGE)
		if page < _page_i:
			n += 1
			continue
		if page > _page_i:
			break
		var key := "%s:%d" % [kind, i]
		if bool(_revealed_on_page.get(key, false)):
			n += 1
	return n


## Freeze the page so exactly `k` cards in flip order are face-up. Stops auto-reveal
## so the Review Reel / skip_to can stand on one state without racing the ceremony.
func snap_revealed(k: int) -> void:
	var order: Array = MODEL.flip_order(_items.size(), _monsters.size())
	k = clampi(k, 0, order.size())
	var target_page := 0
	if k > 0:
		target_page = int(int(order[k - 1].get("i", 0)) / PER_PAGE)
	_page_i = target_page
	_rebuild_page_frozen()
	var page_items := _page_slice(_items)
	var page_mons := _page_slice(_monsters)
	_flip_queue = MODEL.flip_order(page_items.size(), page_mons.size())
	var revealed_in_queue := 0
	for gi in k:
		var step: Dictionary = order[gi]
		if int(int(step.get("i", 0)) / PER_PAGE) != _page_i:
			continue
		var local_i: int = int(step.get("i", 0)) % PER_PAGE
		var slot: Control = null
		if str(step.get("kind", "")) == "item" and local_i < _item_slots.size():
			slot = _item_slots[local_i]
		elif str(step.get("kind", "")) == "monster" and local_i < _monster_slots.size():
			slot = _monster_slots[local_i]
		if slot == null or not is_instance_valid(slot):
			continue
		slot.modulate = Color.WHITE
		slot.scale = Vector2.ONE
		if slot.has_meta("back"):
			var back = slot.get_meta("back")
			if back != null and is_instance_valid(back):
				(back as CanvasItem).visible = false
		_mark_revealed(slot)
		revealed_in_queue += 1
	## Waiting cards: item backs up; monster silhouettes stay dark until emerge.
	for slot2 in card_controls():
		if not (slot2 is Control) or not is_instance_valid(slot2):
			continue
		var c := slot2 as Control
		if bool(c.get_meta("revealed", false)):
			continue
		c.modulate = Color.WHITE
		c.scale = Vector2.ONE
		if c.has_meta("back"):
			var b = c.get_meta("back")
			if b != null and is_instance_valid(b):
				(b as CanvasItem).visible = true
	_flip_i = revealed_in_queue
	_busy = false


## Place the current page with no auto-flip and no reveal-all (Review Reel staging).
func _rebuild_page_frozen() -> void:
	_busy = false
	_flip_queue.clear()
	_flip_i = 0
	_kill_active_tweens()
	_clear_host(_item_host)
	_clear_host(_monster_host)
	_item_slots.clear()
	_monster_slots.clear()
	_revealed_on_page.clear()
	_reduce_motion = JUICE.reduce_motion_enabled(self)
	var page_items := _page_slice(_items)
	var page_mons := _page_slice(_monsters)
	_place_items(page_items, false)
	_place_monsters(page_mons, false)
	_rebuild_dots()
	_size_trunk()
	if _stage_stage is StageCanvas:
		(_stage_stage as StageCanvas).spot_count = page_mons.size()
		(_stage_stage as StageCanvas).queue_redraw()
	page_changed.emit(_page_i, page_count())
	call_deferred("_layout_item_arc")
	call_deferred("_layout_monster_row")


func card_controls() -> Array:
	var out: Array = []
	out.append_array(_item_slots)
	out.append_array(_monster_slots)
	return out


func all_card_rects() -> Array:
	var out: Array = []
	for s in card_controls():
		if s is Control and (s as Control).visible:
			out.append((s as Control).get_global_rect())
	return out


func dismiss_rect() -> Rect2:
	if dismiss_btn == null:
		return Rect2()
	return dismiss_btn.get_global_rect()


func trunk_has_no_monsters() -> bool:
	for c in _item_host.get_children() if _item_host else []:
		if c is Control and str(c.get_meta("card_kind", "")) == "monster":
			return false
	return true


func stage_has_no_trunk() -> bool:
	if stage_panel == null:
		return true
	return stage_panel.find_child("HeirloomTrunk", true, false) == null \
		and stage_panel.find_child("CabinBg", true, false) == null


func _layout_visibility() -> void:
	var has_i := not _items.is_empty()
	var has_m := not _monsters.is_empty()
	if trunk_panel != null:
		trunk_panel.visible = has_i or not has_m
		if has_i and not has_m:
			trunk_panel.size_flags_stretch_ratio = 1.0
		elif has_i and has_m:
			trunk_panel.size_flags_stretch_ratio = 1.0
	if stage_panel != null:
		stage_panel.visible = has_m or not has_i
		if has_m and not has_i:
			stage_panel.size_flags_stretch_ratio = 1.0
		elif has_i and has_m:
			stage_panel.size_flags_stretch_ratio = 1.0
	if not has_i and trunk_panel != null:
		trunk_panel.visible = false
	if not has_m and stage_panel != null:
		stage_panel.visible = false


func _page_slice(list: Array) -> Array:
	var start := _page_i * PER_PAGE
	if start >= list.size():
		return []
	return list.slice(start, mini(start + PER_PAGE, list.size()))


func _kill_active_tweens() -> void:
	for tw in _active_tweens:
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_active_tweens.clear()


func _rebuild_page(animate: bool = true) -> void:
	## Kill in-flight rise/emerge tweens before freeing cards.
	_busy = false
	_flip_queue.clear()
	_flip_i = 0
	_kill_active_tweens()
	_clear_host(_item_host)
	_clear_host(_monster_host)
	_item_slots.clear()
	_monster_slots.clear()
	_revealed_on_page.clear()
	_reduce_motion = JUICE.reduce_motion_enabled(self)
	var page_items := _page_slice(_items)
	var page_mons := _page_slice(_monsters)
	_place_items(page_items, animate)
	_place_monsters(page_mons, animate)
	_rebuild_dots()
	_size_trunk()
	if _stage_stage is StageCanvas:
		(_stage_stage as StageCanvas).spot_count = page_mons.size()
		(_stage_stage as StageCanvas).queue_redraw()
	page_changed.emit(_page_i, page_count())
	if animate and not _reduce_motion:
		_begin_reveal_sequence(page_items, page_mons)
	else:
		_reveal_all_immediate()


func _clear_host(host: Control) -> void:
	if host == null:
		return
	for c in host.get_children():
		host.remove_child(c)
		c.queue_free()


func _size_trunk() -> void:
	if not is_inside_tree() or _trunk_art == null or trunk_panel == null:
		return
	## Size against the trunk stage (inner root), not the panel chrome.
	var area: Vector2 = _trunk_stage.size if _trunk_stage != null else trunk_panel.size
	if area.x < 8.0 or area.y < 8.0:
		area = Vector2(720, 620)
	## ~52–58% of panel width, integer nearest scale from native 168×112.
	var target_w: float = clampf(area.x * 0.56, TRUNK_NATIVE.x * 2.0, TRUNK_NATIVE.x * 4.0)
	var scale_i: int = maxi(2, int(round(target_w / TRUNK_NATIVE.x)))
	var w: float = TRUNK_NATIVE.x * float(scale_i)
	var h: float = TRUNK_NATIVE.y * float(scale_i)
	_trunk_art.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_trunk_art.anchor_right = 0.0
	_trunk_art.anchor_bottom = 0.0
	_trunk_art.position = Vector2((area.x - w) * 0.5, area.y - h - 10.0)
	_trunk_art.size = Vector2(w, h)
	_trunk_art.custom_minimum_size = Vector2(w, h)
	_trunk_art.queue_redraw()
	if _item_host != null:
		_item_host.offset_bottom = -(h + 24.0)


func _rebuild_dots() -> void:
	if page_dots == null:
		return
	for c in page_dots.get_children():
		page_dots.remove_child(c)
		c.queue_free()
	var n := page_count()
	page_dots.visible = n > 1
	for i in n:
		var dot := Button.new()
		dot.focus_mode = Control.FOCUS_NONE
		dot.custom_minimum_size = Vector2(14, 14)
		dot.text = ""
		var on := i == _page_i
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("f0d78a") if on else Color("5a4a38")
		sb.set_corner_radius_all(7)
		dot.add_theme_stylebox_override("normal", sb)
		dot.add_theme_stylebox_override("hover", sb)
		dot.add_theme_stylebox_override("pressed", sb)
		var page := i
		dot.pressed.connect(func() -> void: goto_page(page))
		page_dots.add_child(dot)


func goto_page(i: int) -> void:
	var n := page_count()
	_page_i = clampi(i, 0, maxi(0, n - 1))
	_rebuild_page(true)


func next_page_or_dismiss() -> bool:
	## Returns true if advanced a page; false if caller should dismiss.
	if _busy:
		_skip_current_reveals()
		return true
	if _page_i + 1 < page_count():
		_page_i += 1
		_rebuild_page(true)
		reveal_advanced.emit()
		return true
	return false


func previous_page() -> void:
	if _page_i > 0:
		_page_i -= 1
		_rebuild_page(false)


func _place_items(page_items: Array, animate: bool) -> void:
	var n := page_items.size()
	if n == 0 or _item_host == null:
		return
	for i in n:
		var entry: Dictionary = page_items[i]
		var slot := _make_item_card(entry, i)
		_item_host.add_child(slot)
		_item_slots.append(slot)
		slot.set_meta("global_index", _page_i * PER_PAGE + i)
		## Arc positions — laid out after host has size.
		slot.visible = true
		if animate and not _reduce_motion:
			slot.modulate.a = 0.0
			slot.scale = Vector2(0.7, 0.7)
	call_deferred("_layout_item_arc")


func _layout_item_arc() -> void:
	if not is_inside_tree():
		return
	var n := _item_slots.size()
	if n == 0 or _item_host == null:
		return
	var area := _item_host.size
	## After items-only expand, host size can lag a frame — fall back to panel.
	if area.x < 64.0 or area.y < 64.0:
		if trunk_panel != null and trunk_panel.size.x > 64.0:
			area = Vector2(trunk_panel.size.x - 24.0, maxf(280.0, trunk_panel.size.y - 200.0))
		else:
			area = Vector2(720, 420)
	## Even spacing with a clear gap; arc peaks in the middle (opt_A). No overlaps.
	var gap: float = 18.0
	var total_w: float = ITEM_CARD.x * float(n) + gap * float(maxi(0, n - 1))
	## If the row is wider than the host, shrink gap (never overlap cards).
	if total_w > area.x - 20.0 and n > 1:
		gap = maxf(8.0, (area.x - 20.0 - ITEM_CARD.x * float(n)) / float(n - 1))
		total_w = ITEM_CARD.x * float(n) + gap * float(n - 1)
	var x0: float = maxf(10.0, (area.x - total_w) * 0.5)
	var peak: float = minf(64.0, area.y * 0.16)
	## Keep the whole card above the trunk band (host already ends above trunk).
	var edge_y: float = maxf(6.0, area.y - ITEM_CARD.y - 8.0)
	for i in n:
		var slot: Control = _item_slots[i]
		var t: float = 0.5 if n == 1 else float(i) / float(n - 1)
		var x: float = x0 + float(i) * (ITEM_CARD.x + gap)
		var y: float = edge_y - sin(t * PI) * peak
		y = clampf(y, 4.0, maxf(4.0, area.y - ITEM_CARD.y - 4.0))
		slot.position = Vector2(x, y)
		slot.rotation_degrees = 0.0
		slot.pivot_offset = ITEM_CARD * 0.5
		slot.z_index = 2 + i
		slot.size = ITEM_CARD


func _place_monsters(page_mons: Array, animate: bool) -> void:
	var n := page_mons.size()
	if n == 0 or _monster_host == null:
		return
	for i in n:
		var entry: Dictionary = page_mons[i]
		var slot := _make_monster_card(entry, i)
		_monster_host.add_child(slot)
		_monster_slots.append(slot)
		slot.set_meta("global_index", _page_i * PER_PAGE + i)
		if animate and not _reduce_motion:
			slot.modulate = Color(0, 0, 0, 0)
	call_deferred("_layout_monster_row")


func _layout_monster_row() -> void:
	if not is_inside_tree():
		return
	var n := _monster_slots.size()
	if n == 0 or _monster_host == null:
		return
	var area := _monster_host.size
	if area.x < 8.0 or area.y < 8.0:
		area = Vector2(720, 560)
	var spots: Array = []
	for i in n:
		var slot: Control = _monster_slots[i]
		var rank: int = int(slot.get_meta("tier", 1))
		var sc: float = float(MON_SCALE[clampi(rank, 1, 3) - 1])
		var plate_w: float = MON_PLATE.x * sc
		var plate_h: float = MON_PLATE.y * sc
		var spr_h: float = MON_SPRITE.y * sc
		var sz := Vector2(plate_w, spr_h + plate_h + 8.0)
		slot.custom_minimum_size = sz
		slot.size = sz
		spots.append({"slot": slot, "sz": sz, "rank": rank, "sc": sc, "spr_h": spr_h, "plate_h": plate_h})
	var total_w := 0.0
	for s in spots:
		total_w += (s["sz"] as Vector2).x
	var gap: float = 16.0
	total_w += gap * float(maxi(0, n - 1))
	var x0: float = maxf(8.0, (area.x - total_w) * 0.5)
	var x: float = x0
	## Floor line where feet / light pools sit — lower third so beams reach the stage floor.
	var floor_y: float = area.y * 0.62
	var centers: Array = []
	for s in spots:
		var slot: Control = s["slot"]
		var sz: Vector2 = s["sz"]
		var spr_h: float = float(s["spr_h"])
		## Column top so sprite feet land on the floor pool; plate hangs beneath.
		var y: float = floor_y - spr_h
		y = clampf(y, 4.0, maxf(4.0, area.y - sz.y - 4.0))
		slot.position = Vector2(x, y)
		slot.rotation_degrees = 0.0
		slot.pivot_offset = Vector2(sz.x * 0.5, spr_h)
		centers.append(Vector2(x + sz.x * 0.5, y + spr_h))
		x += sz.x + gap
	if _stage_stage is StageCanvas:
		## Convert host-local floor points into StageCanvas local.
		var stage_centers: Array = []
		for c in centers:
			var g := _monster_host.get_global_transform() * (c as Vector2)
			stage_centers.append(_stage_stage.get_global_transform().affine_inverse() * g)
		(_stage_stage as StageCanvas).spot_centers = stage_centers
		(_stage_stage as StageCanvas).spot_count = n
		(_stage_stage as StageCanvas).queue_redraw()


func _make_item_card(entry: Dictionary, _local_i: int) -> Control:
	var rank: int = clampi(int(entry.get("rank", 1)), 1, 3)
	var metal: Color = STYLE.metal(rank)
	var wrap := Control.new()
	## No clip_contents — names / abilities must never be cut off.
	wrap.clip_contents = false
	wrap.custom_minimum_size = ITEM_CARD
	wrap.size = ITEM_CARD
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wrap.set_meta("card_kind", "item")
	wrap.set_meta("tier", rank)
	wrap.set_meta("entry", entry)
	wrap.set_meta("open", false)
	wrap.set_meta("revealed", false)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.clip_contents = false
	var sb := STYLE.trunk_panel_style(rank)
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_meta("edge", sb)
	panel.set_meta("metal", metal)
	wrap.add_child(panel)
	wrap.set_meta("panel", panel)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	inner.alignment = BoxContainer.ALIGNMENT_BEGIN
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(inner)

	inner.add_child(STYLE.rarity_badge("item", rank))

	var tex := TextureRect.new()
	tex.texture = entry.get("tex", null) as Texture2D
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex.custom_minimum_size = Vector2(84, 84)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex.modulate = Color(0, 0, 0, 1)
	inner.add_child(tex)
	wrap.set_meta("tex", tex)

	var nm := Label.new()
	nm.text = str(entry.get("name", ""))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.clip_text = false
	nm.custom_minimum_size = Vector2(150, 0)
	GAME_FONTS.dress_card_title(nm, 18)
	nm.add_theme_color_override("font_color", Color("f4ede3"))
	nm.add_theme_color_override("font_outline_color", Color("100e0c"))
	nm.add_theme_constant_override("outline_size", 5)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(nm)
	wrap.set_meta("name", nm)

	var ability := str(entry.get("ability", entry.get("line", ""))).strip_edges()
	var chips := STYLE.make_ability_rtl(13, Color("e6d7c4"))
	chips.fit_content = true
	chips.scroll_active = false
	chips.custom_minimum_size = Vector2(150, 0)
	chips.text = STYLE.keyword_chips_bb(ability, true)
	chips.visible = chips.text.strip_edges() != ""
	inner.add_child(chips)
	wrap.set_meta("chips", chips)

	var body := STYLE.make_ability_rtl(13, Color("f0e6d8"))
	body.fit_content = true
	body.scroll_active = true
	body.custom_minimum_size = Vector2(150, 40)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	STYLE.fill_ability_block(body, ability, true)
	inner.add_child(body)
	wrap.set_meta("ability", body)

	## Back face for flip ceremony.
	var back := Panel.new()
	back.name = "CardBack"
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color("2a1c14")
	bsb.border_color = metal
	bsb.set_border_width_all(4)
	bsb.set_corner_radius_all(12)
	back.add_theme_stylebox_override("panel", bsb)
	back.visible = false
	wrap.add_child(back)
	wrap.set_meta("back", back)

	wrap.mouse_entered.connect(_on_card_enter.bind(wrap))
	wrap.mouse_exited.connect(_on_card_exit.bind(wrap))
	return wrap


func _make_monster_card(entry: Dictionary, _local_i: int) -> Control:
	## Opt_C layout: live sprite stands in the beam on the floor pool; plate sits beneath.
	var rank: int = clampi(int(entry.get("rank", 1)), 1, 3)
	var card_id := str(entry.get("id", ""))
	var boss := STYLE.is_boss_id(card_id, rank)
	var metal: Color = Color("c41e1e") if boss else STYLE.metal(rank)
	var sc: float = float(MON_SCALE[rank - 1])
	var spr_sz: Vector2 = MON_SPRITE * sc
	var plate_sz: Vector2 = MON_PLATE * sc
	var sz := Vector2(plate_sz.x, spr_sz.y + plate_sz.y + 8.0)

	var wrap := Control.new()
	wrap.clip_contents = false
	wrap.custom_minimum_size = sz
	wrap.size = sz
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	wrap.set_meta("card_kind", "monster")
	wrap.set_meta("tier", rank)
	wrap.set_meta("entry", entry)
	wrap.set_meta("open", false)
	wrap.set_meta("revealed", false)

	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(col)

	## Sprite zone — stands in the spotlight, feet on the floor pool.
	var tex := TextureRect.new()
	tex.name = "MonsterSprite"
	tex.texture = entry.get("tex", null) as Texture2D
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex.custom_minimum_size = spr_sz
	tex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex.modulate = Color(0, 0, 0, 1) ## silhouette until revealed
	col.add_child(tex)
	wrap.set_meta("tex", tex)
	_setup_monster_anim(wrap, tex, card_id, entry)

	## Info plate under the figure (badge, name, call, stats, ability).
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.clip_contents = false
	panel.custom_minimum_size = plate_sz
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := STYLE.stage_panel_style(rank, boss)
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_meta("edge", sb)
	panel.set_meta("metal", metal)
	col.add_child(panel)
	wrap.set_meta("panel", panel)

	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 3)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(inner)

	inner.add_child(STYLE.rarity_badge("monster", rank))

	var nm := Label.new()
	nm.text = str(entry.get("name", ""))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.clip_text = false
	GAME_FONTS.dress_card_title(nm, 20)
	nm.add_theme_color_override("font_color", Color("f4ede3"))
	nm.add_theme_color_override("font_outline_color", Color("100e0c"))
	nm.add_theme_constant_override("outline_size", 5)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(nm)
	wrap.set_meta("name", nm)

	var call := str(entry.get("call", "")).strip_edges()
	if call != "":
		var call_lab := Label.new()
		call_lab.text = call
		call_lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		call_lab.clip_text = false
		GAME_FONTS.dress_body(call_lab, 13, true)
		call_lab.add_theme_color_override("font_color", Color("e8c36a"))
		call_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(call_lab)
		wrap.set_meta("call_lab", call_lab)

	var stats := HBoxContainer.new()
	stats.alignment = BoxContainer.ALIGNMENT_CENTER
	stats.add_theme_constant_override("separation", 10)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(stats)
	var hp_s := str(entry.get("hp", "")).strip_edges()
	var atk_s := str(entry.get("atk", "")).strip_edges()
	var hp_icon = STAT_ICON.new()
	hp_icon.show_stat(true, hp_s if hp_s != "" else "—")
	hp_icon.custom_minimum_size = Vector2(48, 48)
	hp_icon.size = Vector2(48, 48)
	stats.add_child(hp_icon)
	var atk_icon = STAT_ICON.new()
	atk_icon.show_stat(false, atk_s if atk_s != "" else "—")
	atk_icon.custom_minimum_size = Vector2(48, 48)
	atk_icon.size = Vector2(48, 48)
	stats.add_child(atk_icon)
	wrap.set_meta("stats", stats)

	var ability := str(entry.get("ability", entry.get("line", ""))).strip_edges()
	var chips := STYLE.make_ability_rtl(12, Color("e6d7c4"))
	chips.fit_content = true
	chips.text = STYLE.keyword_chips_bb(ability, false)
	chips.visible = chips.text.strip_edges() != ""
	inner.add_child(chips)
	wrap.set_meta("chips", chips)

	var body := STYLE.make_ability_rtl(13, Color("f0e6d8"))
	body.fit_content = true
	body.scroll_active = true
	body.custom_minimum_size = Vector2(150, 36)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	STYLE.fill_ability_block(body, ability, false)
	inner.add_child(body)
	wrap.set_meta("ability", body)

	wrap.mouse_entered.connect(_on_card_enter.bind(wrap))
	wrap.mouse_exited.connect(_on_card_exit.bind(wrap))
	return wrap


func _art_node():
	if _art == null:
		_art = DUNGEON_ART.new()
		add_child(_art)
	return _art


func _setup_monster_anim(wrap: Control, tex_rect: TextureRect, card_id: String, entry: Dictionary) -> void:
	var frames: Array = []
	var raw: Variant = entry.get("frames", null)
	if typeof(raw) == TYPE_ARRAY:
		for f in raw:
			if f is Texture2D:
				frames.append(f)
	if frames.is_empty():
		var art = _art_node()
		if art != null and art.has_method("monster_idle"):
			var idle: Variant = art.monster_idle(card_id)
			if typeof(idle) == TYPE_ARRAY:
				frames = idle
	if frames.is_empty() and entry.get("tex", null) is Texture2D:
		frames = [entry.get("tex")]
	wrap.set_meta("frames", frames)
	wrap.set_meta("frame_i", 0)
	wrap.set_meta("frame_t", randf() * 0.2)
	if not frames.is_empty() and tex_rect.texture == null:
		tex_rect.texture = frames[0]


func _process(delta: float) -> void:
	_clock += delta
	for wrap in _monster_slots:
		if wrap == null or not is_instance_valid(wrap):
			continue
		var frames: Array = wrap.get_meta("frames", [])
		var tex: TextureRect = wrap.get_meta("tex", null)
		if tex == null or not is_instance_valid(tex):
			continue
		if not bool(wrap.get_meta("revealed", false)):
			continue
		if frames.size() >= 2:
			var t: float = float(wrap.get_meta("frame_t", 0.0)) + delta
			var fi: int = int(wrap.get_meta("frame_i", 0))
			if t >= 0.2:
				t = 0.0
				fi = (fi + 1) % frames.size()
				tex.texture = frames[fi]
			wrap.set_meta("frame_t", t)
			wrap.set_meta("frame_i", fi)
		## Soft idle bob while standing in the beam.
		tex.position.y = sin(_clock * 2.2 + float(wrap.get_meta("global_index", 0))) * 2.0
	if _stage_stage is StageCanvas:
		(_stage_stage as StageCanvas).pulse = 0.5 + 0.5 * sin(_clock * 1.4)
		(_stage_stage as StageCanvas).queue_redraw()


func _begin_reveal_sequence(page_items: Array, page_mons: Array) -> void:
	_busy = true
	_flip_queue = MODEL.flip_order(page_items.size(), page_mons.size())
	_flip_i = 0
	if _sfx != null:
		_sfx.cue("summon")
	_run_next_flip()


func _run_next_flip() -> void:
	if _flip_i >= _flip_queue.size():
		_busy = false
		return
	var step: Dictionary = _flip_queue[_flip_i]
	_flip_i += 1
	var kind := str(step.get("kind", "item"))
	var i: int = int(step.get("i", 0))
	var slot: Control = null
	if kind == "item" and i < _item_slots.size():
		slot = _item_slots[i]
		_animate_item_rise(slot)
	elif kind == "monster" and i < _monster_slots.size():
		slot = _monster_slots[i]
		_animate_monster_emerge(slot)
	else:
		_run_next_flip()
		return


func _animate_item_rise(slot: Control) -> void:
	if slot == null or not is_instance_valid(slot):
		_run_next_flip()
		return
	var back: Control = slot.get_meta("back", null)
	if back != null:
		back.visible = true
	slot.modulate.a = 1.0
	var start := slot.position + Vector2(0, 80)
	var end := slot.position
	slot.position = start
	slot.scale = Vector2(0.75, 0.75)
	if _sfx != null:
		_sfx.cue("swirl")
	var tw := create_tween()
	_active_tweens.append(tw)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.set_parallel(true)
	tw.tween_property(slot, "position", end, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(slot, "scale", Vector2.ONE, 0.45)
	tw.chain().tween_callback(_on_item_rise_done.bind(slot, back))


func _on_item_rise_done(slot: Control, back: Control) -> void:
	if not is_inside_tree() or slot == null or not is_instance_valid(slot):
		return
	if _sfx != null:
		_sfx.cue("sparkle")
	if back != null and is_instance_valid(back):
		back.visible = false
	_mark_revealed(slot)
	_run_next_flip()


func _animate_monster_emerge(slot: Control) -> void:
	if slot == null or not is_instance_valid(slot):
		_run_next_flip()
		return
	slot.modulate = Color(0, 0, 0, 0)
	if _sfx != null:
		_sfx.cue("impact")
	var tw := create_tween()
	_active_tweens.append(tw)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(slot, "modulate", Color(0.05, 0.04, 0.06, 1.0), 0.25)
	tw.tween_property(slot, "modulate", Color.WHITE, 0.35)
	tw.tween_callback(_on_monster_emerge_done.bind(slot))


func _on_monster_emerge_done(slot: Control) -> void:
	if not is_inside_tree() or slot == null or not is_instance_valid(slot):
		return
	_mark_revealed(slot)
	_run_next_flip()


func _reveal_all_immediate() -> void:
	for slot in card_controls():
		if slot is Control and is_instance_valid(slot):
			(slot as Control).modulate = Color.WHITE
			(slot as Control).scale = Vector2.ONE
			if (slot as Control).has_meta("back"):
				var back = (slot as Control).get_meta("back")
				if back != null and is_instance_valid(back):
					(back as CanvasItem).visible = false
			_mark_revealed(slot as Control)
	_busy = false


func _skip_current_reveals() -> void:
	## First skip: finish current page reveals instantly.
	for slot in card_controls():
		if slot is Control and is_instance_valid(slot) and not bool((slot as Control).get_meta("revealed", false)):
			(slot as Control).modulate = Color.WHITE
			(slot as Control).scale = Vector2.ONE
			if (slot as Control).has_meta("back"):
				var back = (slot as Control).get_meta("back")
				if back != null and is_instance_valid(back):
					(back as CanvasItem).visible = false
			_mark_revealed(slot as Control)
	_flip_i = _flip_queue.size()
	_busy = false
	reveal_advanced.emit()


func _mark_revealed(slot: Control) -> void:
	if slot == null or not is_instance_valid(slot):
		return
	slot.set_meta("revealed", true)
	slot.set_meta("open", true)
	var tex: TextureRect = slot.get_meta("tex", null)
	if tex != null and is_instance_valid(tex):
		tex.modulate = Color.WHITE
	var key := "%s:%s" % [slot.get_meta("card_kind", ""), slot.get_meta("global_index", 0)]
	_revealed_on_page[key] = true


func _on_card_enter(slot: Control) -> void:
	if not bool(slot.get_meta("revealed", false)):
		return
	var entry: Dictionary = slot.get_meta("entry", {})
	var kind := str(entry.get("kind", slot.get_meta("card_kind", "item")))
	## Match main.gd hover: bucket uses "Foe" / "Loot"; Will uses item/monster.
	var emit_kind := kind
	if kind == "monster":
		emit_kind = "Foe" if entry.get("kind", "") == "monster" or str(entry.get("kind", "")).to_lower() == "foe" else kind
		## Prefer Foe for bucket hover path when kind was normalized.
		if str(slot.get_meta("card_kind", "")) == "monster":
			emit_kind = "Foe"
	elif kind == "item":
		emit_kind = "Loot"
	if _sfx != null:
		_sfx.cue("hover")
	card_hovered.emit(emit_kind, str(entry.get("id", "")), slot)


func _on_card_exit(_slot: Control) -> void:
	card_unhovered.emit()


func fill_bar_to_notch(still: bool = false) -> void:
	if will_bar != null and will_bar.has_method("fill_to") and will_bar.visible:
		## unlock_reveal_bar fill_to uses timeline n.
		var tl = will_bar.get("_tl") if "_tl" in will_bar else {}
		if typeof(tl) == TYPE_DICTIONARY and int(tl.get("n", 0)) > 0:
			await will_bar.fill_to(float(tl["n"]), still, _sfx.cue if _sfx else Callable())


## Containment helpers for selftests.
func assert_layout_ok() -> Dictionary:
	var issues: PackedStringArray = PackedStringArray()
	await get_tree().process_frame
	await get_tree().process_frame
	var dismiss_r := dismiss_rect()
	var cards := all_card_rects()
	for i in cards.size():
		var a: Rect2 = cards[i]
		if dismiss_r.size.x > 1.0 and a.intersects(dismiss_r):
			issues.append("card_%d_overlaps_dismiss" % i)
		for j in range(i + 1, cards.size()):
			var b: Rect2 = cards[j]
			var inter := a.intersection(b)
			if inter.size.x > 1.0 and inter.size.y > 1.0:
				issues.append("card_%d_overlaps_%d" % [i, j])
		if trunk_panel != null and trunk_panel.visible:
			var tr := trunk_panel.get_global_rect()
			## Item cards should sit in trunk panel.
			pass
	if not stage_has_no_trunk():
		issues.append("stage_has_trunk")
	if not trunk_has_no_monsters():
		issues.append("trunk_has_monster")
	return {"ok": issues.is_empty(), "issues": issues}


## Warm cabin wash when room_main / cabin_interior are marker-sparse.
class CabinPanelBg extends Control:
	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			queue_redraw()

	func _draw() -> void:
		if size.x < 4.0 or size.y < 4.0:
			return
		## Floor + wall.
		draw_rect(Rect2(Vector2.ZERO, size), Color("3a2414"), true)
		var plank_h: float = maxf(14.0, size.y / 22.0)
		var y: float = 0.0
		var i: int = 0
		while y < size.y:
			var shade: float = 0.0 if (i % 2) == 0 else 0.06
			draw_rect(Rect2(0, y, size.x, plank_h - 2.0), Color(0.48 + shade, 0.30 + shade * 0.5, 0.16, 1.0), true)
			draw_line(Vector2(0, y + plank_h - 2.0), Vector2(size.x, y + plank_h - 2.0), Color(0.16, 0.09, 0.05, 0.7), 2.0)
			y += plank_h
			i += 1
		## Left fireplace glow.
		var hearth := Rect2(size.x * 0.04, size.y * 0.28, size.x * 0.18, size.y * 0.42)
		draw_rect(hearth, Color(0.22, 0.12, 0.08, 1.0), true)
		draw_rect(Rect2(hearth.position + Vector2(10, hearth.size.y * 0.35), Vector2(hearth.size.x - 20, hearth.size.y * 0.5)), Color(0.95, 0.5, 0.14, 0.7), true)
		draw_circle(hearth.get_center() + Vector2(0, hearth.size.y * 0.15), minf(hearth.size.x, hearth.size.y) * 0.28, Color(1.0, 0.65, 0.22, 0.45))
		## Dim for card readability.
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.03, 0.02, 0.32), true)


## Large open heirloom trunk. Draws assets/ui/unlock/trunk_open.png (pixel art).
## Falls back to the locked opt_A geometric open trunk only if that texture is missing.
class HeirloomTrunkProp extends Control:
	var _tex: Texture2D = null

	func _init() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tex = load("res://assets/ui/unlock/trunk_open.png") as Texture2D

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED:
			queue_redraw()

	func _draw() -> void:
		if size.x < 8.0 or size.y < 8.0:
			return
		if _tex != null:
			draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)
			return
		## Fallback geometric open trunk (wood body, open cavity, latch).
		var body := Rect2(size.x * 0.02, size.y * 0.40, size.x * 0.96, size.y * 0.56)
		var wood := Color("a06a30")
		var wood_dark := Color("5a3818")
		var wood_light := Color("e0b45a")
		var cavity := Color("2a1a0c")
		var glow := Color("f0d78a")
		## Shadow under the trunk.
		draw_rect(Rect2(body.position.x + 8.0, body.end.y - 2.0, body.size.x - 16.0, 12.0), Color(0, 0, 0, 0.45), true)
		## Body.
		draw_rect(body, wood, true)
		draw_rect(body, wood_dark, false, 4.0)
		## Plank seams.
		for i in 3:
			var yy: float = body.position.y + body.size.y * (0.28 + 0.22 * float(i))
			draw_line(Vector2(body.position.x + 10.0, yy), Vector2(body.end.x - 10.0, yy), Color(wood_dark, 0.65), 3.0)
		## Open lid cavity (recessed top).
		var mouth := Rect2(body.position.x + body.size.x * 0.05, body.position.y - size.y * 0.28, body.size.x * 0.90, size.y * 0.40)
		draw_rect(mouth, cavity, true)
		draw_rect(mouth, wood_dark, false, 4.0)
		## Inner light / open glow.
		var inner := Rect2(mouth.position.x + 10.0, mouth.position.y + 12.0, mouth.size.x - 20.0, mouth.size.y - 18.0)
		draw_rect(inner, Color(glow.r, glow.g, glow.b, 0.28), true)
		## Soft card stubs rising from the mouth (read as open trunk).
		var stub_n: int = 5
		for i in stub_n:
			var t: float = (float(i) + 0.5) / float(stub_n)
			var sx: float = inner.position.x + inner.size.x * t - 9.0
			var sh: float = inner.size.y * (0.50 + 0.22 * sin(t * PI))
			draw_rect(Rect2(sx, inner.end.y - sh, 18.0, sh), Color(0.95, 0.90, 0.80, 0.92), true)
			draw_rect(Rect2(sx, inner.end.y - sh, 18.0, sh), Color(wood_dark, 0.55), false, 2.0)
		## Lid lip highlight (open lid edge).
		draw_rect(Rect2(mouth.position.x, mouth.position.y, mouth.size.x, 14.0), wood_light, true)
		draw_rect(Rect2(mouth.position.x, mouth.position.y, mouth.size.x, 14.0), wood_dark, false, 3.0)
		## Center latch.
		var latch := Rect2(body.get_center().x - 18.0, body.position.y + body.size.y * 0.40, 36.0, 36.0)
		draw_rect(latch, wood_dark, true)
		draw_rect(latch.grow(-8.0), Color("1a1008"), true)
		draw_rect(latch, wood_light, false, 3.0)


## Spotlight stage canvas: void + downward beams + floor pools.
class StageCanvas extends Control:
	var pulse: float = 0.5
	var spot_count: int = 0
	var spot_centers: Array = [] ## local positions

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), STYLE.STAGE_VOID, true)
		## Floor wash — beams terminate here.
		draw_rect(Rect2(0, size.y * 0.62, size.x, size.y * 0.38), Color(0.04, 0.03, 0.06, 0.92), true)
		var centers: Array = spot_centers
		if centers.is_empty() and spot_count > 0:
			for i in spot_count:
				var t: float = 0.5 if spot_count == 1 else float(i) / float(spot_count - 1)
				centers.append(Vector2(lerpf(size.x * 0.2, size.x * 0.8, t), size.y * 0.70))
		for c in centers:
			## Beam reaches the floor pool under each monster's feet.
			STYLE.draw_spotlight_beam(self, c, maxf(120.0, c.y - 12.0), pulse)
			## Extra visible floor pool ring.
			draw_circle(c, 54.0, Color(1.0, 0.92, 0.7, 0.10 + 0.05 * pulse))
			draw_arc(c, 48.0, 0.0, TAU, 48, Color(0.95, 0.8, 0.4, 0.28 + 0.1 * pulse), 3.0, true)
