extends Control
## Carry-3 pack screen: backpack plate + real hotbar ItemCards + bag slots.
## Room bag affordance lives on rope_exit; this owns the fullscreen overlay + reminder.

signal closed
signal delve_requested
signal continue_without_packing

const KIT := preload("res://scripts/cabin/cabin_kit.gd")
const RULES := preload("res://scripts/carry3_ui_rules.gd")
const ITEM_CARD := preload("res://scripts/item_card.gd")
const BUCKET := preload("res://scripts/bucket_rules.gd")
const JuiceUi := preload("res://scripts/fx/juice_ui.gd")
const JuiceHome := preload("res://scripts/fx/juice_home.gd")
const AwaitUtil := preload("res://scripts/await_util.gd")
const PURSE := preload("res://scripts/carry_purse.gd")
const PIP_ROW := preload("res://scripts/ui/pip_row.gd")
const HOURGLASS := preload("res://scripts/ui/hourglass_badge.gd")
const CABIN_DIALOG := preload("res://scripts/cabin/cabin_dialog.gd")
const BOSS_PREVIEW := preload("res://scripts/ui/boss_preview.gd")
## The strip right of the backpack plate: who is waiting one area down.
const BOSSES_POS := Vector2(1452, 240)
## Pip purse: pip row at the top of the bag zone, packed list below (local to BAG_ZONE).
const PIP_R := Rect2(14, 14, 256, 96)
const BAG_LIST_Y := 120.0
const BAG_ROW_H := 28.0
const BAG_ROW_GAP := 2.0

## Header sits above the painted plate so title/keeping never cover the wood rim.
const TITLE_R := Rect2(240, 6, 1200, 40)
## Hint gets two clean lines so "Take up to 3." is not cramped against the rim.
const HINT_R := Rect2(260, 46, 1160, 42)
const KEEPING_R := Rect2(280, 88, 1120, 26)
## Native backpack_plate.png is 1200×880. Top rim band (~0–100 local) stays clear of text.
const PANEL := Rect2(240, 120, 1200, 880)
## Open interior of the plate (local to PANEL). Used by selftest + layout.
const PLATE_OPEN := Rect2(72, 108, 1056, 640)
## Top rim band of the plate texture — title must not intersect this in screen space.
const PLATE_RIM_TOP_H := 100.0
## Pool + bag + Delve stay inside the *painted* open well (leather bottom eats ~120px
## below the geometric PLATE_OPEN end). Keep a clear margin above the buckle.
## Plate open screen: (312, 228) → (1368, 868); usable well ~ends near y=800.
## Pool spans almost to the bag so 3 columns fill the plate (no empty middle gap).
## Pool spans almost to the bag; height sized so 2 rows of 3-col cards fit without
## clipping ability text (scroll only for taller hauls).
const POOL_R := Rect2(320, 248, 720, 548)
const BAG_ZONE := Rect2(1056, 240, 284, 430)
const SLOT_W := 248.0
## Idle ItemCard is 172×148 — slot clears the full scaled card + frame chrome.
const SLOT_H := 142.0
const SLOT_GAP_Y := 6.0
const SLOT_CARD_PAD := 34.0
const DELVE_R := Rect2(1064, 686, 268, 64)
const DELVE_CAP_R := Rect2(1064, 754, 268, 40)
const READY_MIN_FONT := 24
const REMINDER_PANEL := Rect2(520, 300, 640, 360)
const REMINDER_TITLE := Rect2(560, 330, 560, 48)
const REMINDER_BODY := Rect2(560, 390, 560, 120)
const REMINDER_OK := Rect2(560, 540, 240, 72)
const REMINDER_NO := Rect2(840, 540, 280, 72)

## Pool: 3 columns. Scale fits two full rows inside POOL_R so ability text is not
## clipped; bar docks at the pool's right edge and hides when nothing overflows.
## Cell reserves hover pad so a ≤1.03 center bump + rim stay inside the cell.
const POOL_COLS := 3
## 236×0.72 ≈ 170; 3 cells ≈ 576 of 720 (centered). Two rows ≈ 534 ≤ 548.
const POOL_CARD_SCALE := 0.72
const POOL_HOVER_PAD := 8.0
const POOL_CELL_GAP := 6.0
const POOL_HOVER_BUMP := 1.03
## Idle 172×148 must clear SLOT_H with chrome — pad beats BAG_CARD_SCALE when tighter.
const BAG_CARD_SCALE := 0.68

var cabin
var art
var main
var _bosses = null
var _items: Array = []
var _selection: Array = []
var _overlay_open: bool = false
var _reminder_open: bool = false
var _toggle_guard: bool = false
## A click is waiting to toggle (deferred out of the clicked card's input handler).
var _toggle_pending: bool = false

var _opaque: ColorRect
var _scrim: ColorRect
var _panel: NinePatchRect
var _plate: TextureRect
var _title: FitLabelBox
var _hint: FitLabelBox
var _keeping: FitLabelBox
var _pool_scroll: ScrollContainer
var _pool_host: Control
var _bag_host: Control
var _slots: Array = []
var _delve_btn: TextureButton
var _delve_label: FitLabelBox
var _delve_caption: FitLabelBox
var _hover_uid: int = -1
## Pip purse info from Main: purse, saved, allowance, expire_pips, expiring, hand.
var _info: Dictionary = {}
var _pip_row = null ## PipRow
var _dialog = null
var _overlay_animating: bool = false
var _plate_base_y: float = -1.0

var _reminder_root: Control
var _reminder_scrim: ColorRect
var _reminder_panel: NinePatchRect
var _reminder_title: FitLabelBox
var _reminder_body: FitLabelBox
var _reminder_ok: FitButton
var _reminder_ok_lab: FitLabelBox
var _reminder_no: FitButton
var _reminder_no_lab: FitLabelBox


func setup(p_cabin, p_art, p_main) -> void:
	cabin = p_cabin
	art = p_art
	main = p_main
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = true
	z_as_relative = false
	## Above playtest Feedback / voice chips (z 120) so cabin chrome cannot bleed through.
	z_index = 130
	_build_overlay()
	_build_reminder()
	_set_overlay_visible(false)
	_set_reminder_visible(false)


func is_overlay_open() -> bool:
	return _overlay_open


func is_reminder_open() -> bool:
	return _reminder_open


## Screen-space rect of the backpack plate (for selftests / layout asserts).
func plate_rect() -> Rect2:
	return PANEL


## Screen-space rect of the decorative top rim (must stay clear of title/keeping).
func plate_rim_top_rect() -> Rect2:
	return Rect2(PANEL.position, Vector2(PANEL.size.x, PLATE_RIM_TOP_H))


func title_rect() -> Rect2:
	return TITLE_R


func keeping_rect() -> Rect2:
	return KEEPING_R


func pool_rect() -> Rect2:
	return POOL_R


func bag_zone_rect() -> Rect2:
	return BAG_ZONE


## Screen-space open interior of the backpack plate (content must stay inside).
func plate_inner_rect() -> Rect2:
	return Rect2(PANEL.position + PLATE_OPEN.position, PLATE_OPEN.size)


func delve_caption_rect() -> Rect2:
	return DELVE_CAP_R


func ready_min_font() -> int:
	return READY_MIN_FONT


## Cell size for one pool card. Width spans the pool evenly (3 cols fill the well);
## height fits the scaled card + hover pad. Exposed for selftests.
func pool_cell_size() -> Vector2:
	var card_h := ITEM_CARD.SHOW_H * POOL_CARD_SCALE
	var cell_w: float = floorf((POOL_R.size.x - 4.0) / float(POOL_COLS))
	var cell_h: float = card_h + POOL_HOVER_PAD * 2.0 + POOL_CELL_GAP
	return Vector2(cell_w, cell_h)


func open_overlay(items: Array, selection: Array = []) -> void:
	_info = {}
	if main and main.has_method("carry_purse_info"):
		_info = main.carry_purse_info()
	## Last-trip items already paid out on entry: they cannot be packed.
	_items = PURSE.packable(items.duplicate(true), _info.get("expiring", []))
	_selection = selection.duplicate()
	if main and main.has_method("mark_bag_opened_this_transition"):
		main.mark_bag_opened_this_transition()
	_set_reminder_visible(false)
	_set_overlay_visible(true)
	_rebuild_lists()
	_refresh_boss_preview()
	_play_pack_open_anim()
	_hide_cabin_chrome(true)
	KIT.cue(cabin.sfx if cabin else null, &"cabin.sack_shake")


func close_overlay(keep_chrome: bool = true) -> void:
	if not _overlay_open:
		return
	## Drop a waiting click, Nib's line and the inspect plate along with the screen.
	_toggle_pending = false
	_dismiss_lesson()
	if _hover_uid >= 0 and main != null and main.has_method("_on_item_unhovered"):
		main._on_item_unhovered()
	_hover_uid = -1
	await _set_overlay_visible(false, true)
	if _overlay_open:
		return
	_hide_cabin_chrome(false)
	if keep_chrome and main and main.rope_exit and main.rope_exit.has_method("set_chrome_visible"):
		main.rope_exit.set_chrome_visible(true)
	closed.emit()


func _refresh_boss_preview() -> void:
	if _bosses == null:
		_bosses = BOSS_PREVIEW.new()
		_bosses.name = "BossPreview"
		_bosses.position = BOSSES_POS
		_bosses.z_index = 60
		add_child(_bosses)
	var info: Dictionary = {}
	if main and main.has_method("campaign_next_bosses"):
		info = main.campaign_next_bosses()
	_bosses.show_bosses(str(info.get("area", "")), info.get("rows", []), int(info.get("more", 0)))


func show_reminder() -> void:
	_set_overlay_visible(false)
	_set_reminder_visible(true)
	_hide_cabin_chrome(true)
	if main and main.rope_exit and main.rope_exit.has_method("set_chrome_visible"):
		main.rope_exit.set_chrome_visible(false)
	KIT.cue(cabin.sfx if cabin else null, &"cabin.click")


func hide_reminder() -> void:
	_set_reminder_visible(false)
	_hide_cabin_chrome(false)
	if main and main.rope_exit and main.rope_exit.has_method("set_chrome_visible"):
		main.rope_exit.set_chrome_visible(true)


func _hide_cabin_chrome(hide_on: bool) -> void:
	if main == null:
		return
	if main.rope_exit and main.rope_exit.has_method("set_chrome_visible"):
		main.rope_exit.set_chrome_visible(not hide_on)
	## Feedback FAB + right-click tip sit at z 120; hide while pack/reminder covers the room.
	if hide_on:
		if main.get("playtest_fab") != null and main.playtest_fab:
			main.playtest_fab.visible = false
		if main.get("playtest_voice") != null and main.playtest_voice:
			main.playtest_voice.visible = false
	elif main.has_method("_sync_playtest_chrome"):
		main._sync_playtest_chrome()


func _build_overlay() -> void:
	## Fully opaque base so Feedback / voice / room chrome cannot show through edges.
	_opaque = ColorRect.new()
	_opaque.name = "Carry3Opaque"
	_opaque.color = Color("100e0c")
	_opaque.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_opaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_opaque.z_index = 48
	add_child(_opaque)
	_scrim = KIT.scrim(0.86, 50)
	_scrim.name = "Carry3Scrim"
	_scrim.gui_input.connect(_on_scrim_input)
	add_child(_scrim)
	_panel = KIT.ui_nine("carry3/overlay_panel_9.png", 12, 12, 12, 12)
	_panel.name = "Carry3Panel"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	KIT.apply_rect(_panel, PANEL, 55)
	## Keep the 9-slice for hit-testing; hide its opaque fill under the MJ plate.
	_panel.texture = null
	add_child(_panel)
	_plate = TextureRect.new()
	_plate.name = "Carry3Plate"
	_plate.texture = KIT.ui_tex("mj_v2/backpack/backpack_plate.png")
	_plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_plate.stretch_mode = TextureRect.STRETCH_KEEP
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	KIT.apply_rect(_plate, PANEL, 56)
	add_child(_plate)
	_title = KIT.fit_label(
		"carry3.overlay.title",
		TITLE_R,
		40,
		22,
		1,
		KIT.TITLE_CREAM,
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		65
	)
	add_child(_title)
	_hint = KIT.fit_label(
		"carry3.overlay.hint",
		HINT_R,
		20,
		15,
		2,
		KIT.CREAM,
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		65
	)
	add_child(_hint)
	_keeping = KIT.fit_label(
		"carry3.overlay.keeping",
		KEEPING_R,
		24,
		16,
		1,
		Color("ffd84a"),
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		65
	)
	add_child(_keeping)
	_pool_scroll = ScrollContainer.new()
	_pool_scroll.name = "LeavePoolScroll"
	_pool_scroll.position = POOL_R.position
	_pool_scroll.size = POOL_R.size
	_pool_scroll.z_index = 60
	_pool_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	## No horizontal bar. Vertical bar only when content overflows — sits on the pool's right edge.
	_pool_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_pool_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_pool_scroll.clip_contents = true
	add_child(_pool_scroll)
	_pool_host = Control.new()
	_pool_host.name = "LeavePool"
	_pool_host.mouse_filter = Control.MOUSE_FILTER_STOP
	_pool_host.clip_contents = false
	_pool_scroll.add_child(_pool_host)
	_bag_host = Control.new()
	_bag_host.name = "BagZone"
	_bag_host.position = BAG_ZONE.position
	_bag_host.size = BAG_ZONE.size
	_bag_host.z_index = 60
	_bag_host.mouse_filter = Control.MOUSE_FILTER_STOP
	_bag_host.clip_contents = true
	add_child(_bag_host)
	## Destination frame behind the three bag slots (reads as the bag, not empty dashes alone).
	var bag_well := NinePatchRect.new()
	bag_well.name = "BagWell"
	bag_well.texture = KIT.ui_tex("carry3/overlay_panel_9.png")
	if bag_well.texture == null:
		bag_well.texture = KIT.ui_tex("panel/parchment_panel_9.png")
	bag_well.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bag_well.patch_margin_left = 12
	bag_well.patch_margin_top = 12
	bag_well.patch_margin_right = 12
	bag_well.patch_margin_bottom = 12
	bag_well.position = Vector2(8, 8)
	bag_well.size = Vector2(BAG_ZONE.size.x - 16.0, BAG_ZONE.size.y - 16.0)
	## Quieter well — fewer competing outlines against slot pads + mini cards.
	bag_well.modulate = Color(1, 1, 1, 0.28)
	bag_well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bag_host.add_child(bag_well)
	## Pip purse: stitched pip row at the top of the bag; packed rows rebuild below.
	_slots.clear()
	_pip_row = PIP_ROW.new()
	_pip_row.name = "PipRow"
	_pip_row.position = PIP_R.position
	_pip_row.z_index = 2
	_bag_host.add_child(_pip_row)
	_delve_btn = TextureButton.new()
	_delve_btn.name = "Delve"
	_delve_btn.ignore_texture_size = true
	_delve_btn.stretch_mode = TextureButton.STRETCH_SCALE
	_delve_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_delve_btn.texture_normal = KIT.ui_tex("carry3/delve_normal")
	_delve_btn.texture_hover = KIT.ui_tex("carry3/delve_hover")
	_delve_btn.texture_disabled = KIT.ui_tex("carry3/delve_locked_badged")
	_delve_btn.texture_pressed = KIT.ui_tex("carry3/delve_hover")
	KIT.apply_rect(_delve_btn, DELVE_R, 70)
	_delve_btn.pressed.connect(_on_delve_pressed)
	add_child(_delve_btn)
	_delve_label = KIT.fit_label(
		"carry3.overlay.delve",
		DELVE_R,
		36,
		22,
		1,
		KIT.INK,
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		71
	)
	_delve_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_delve_label)
	_delve_caption = KIT.fit_label(
		"carry3.overlay.ready",
		DELVE_CAP_R,
		34,
		READY_MIN_FONT,
		1,
		Color("ffd84a"),
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		71
	)
	_delve_caption.set_outline(Color("100e0c"), 5)
	add_child(_delve_caption)


func _build_reminder() -> void:
	_reminder_root = Control.new()
	_reminder_root.name = "Carry3Reminder"
	_reminder_root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_reminder_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_reminder_root.z_index = 80
	add_child(_reminder_root)
	_reminder_scrim = KIT.scrim(0.72, 50)
	_reminder_root.add_child(_reminder_scrim)
	_reminder_panel = KIT.ui_nine("carry3/reminder_panel_9.png", 14, 14, 14, 14)
	_reminder_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	KIT.apply_rect(_reminder_panel, REMINDER_PANEL, 55)
	_reminder_root.add_child(_reminder_panel)
	_reminder_title = KIT.fit_label(
		"carry3.reminder.title",
		REMINDER_TITLE,
		36,
		22,
		2,
		KIT.TITLE_CREAM,
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		65
	)
	_reminder_root.add_child(_reminder_title)
	_reminder_body = KIT.fit_label(
		"carry3.reminder.body",
		REMINDER_BODY,
		24,
		14,
		4,
		KIT.CREAM,
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_TOP,
		65
	)
	_reminder_root.add_child(_reminder_body)
	_reminder_ok = KIT.plank(REMINDER_OK, 70, true)
	_reminder_ok.pressed.connect(_on_reminder_okay)
	_reminder_root.add_child(_reminder_ok)
	_reminder_ok_lab = KIT.fit_label(
		"carry3.reminder.okay",
		REMINDER_OK,
		28,
		16,
		1,
		KIT.INK,
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		71
	)
	_reminder_ok_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reminder_root.add_child(_reminder_ok_lab)
	_reminder_no = KIT.plank(REMINDER_NO, 70, false)
	_reminder_no.pressed.connect(_on_reminder_continue)
	_reminder_root.add_child(_reminder_no)
	_reminder_no_lab = KIT.fit_label(
		"carry3.reminder.continue",
		REMINDER_NO,
		26,
		14,
		1,
		KIT.INK,
		HORIZONTAL_ALIGNMENT_CENTER,
		VERTICAL_ALIGNMENT_CENTER,
		71
	)
	_reminder_no_lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reminder_root.add_child(_reminder_no_lab)


func _set_overlay_visible(on: bool, animate_close: bool = false) -> void:
	_overlay_open = on
	if on:
		if _opaque:
			_opaque.visible = true
		_scrim.visible = true
		_panel.visible = true
		if _plate:
			_plate.visible = true
		_title.visible = true
		_hint.visible = true
		_keeping.visible = true
		if _pool_scroll:
			_pool_scroll.visible = true
		_pool_host.visible = true
		_bag_host.visible = true
		_delve_btn.visible = true
		_delve_label.visible = true
		_delve_caption.visible = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		return
	## Close: optional fade then hide.
	if animate_close:
		await _play_pack_close_anim()
		## Reopened while the fade ran (Esc, then the bag right away): this close is stale.
		## Hiding now would leave an invisible "open" pack screen that lets clicks fall
		## through to the room (Climb).
		if _overlay_open:
			return
	if _opaque:
		_opaque.visible = false
	_scrim.visible = false
	_panel.visible = false
	if _plate:
		_plate.visible = false
	_title.visible = false
	_hint.visible = false
	_keeping.visible = false
	if _pool_scroll:
		_pool_scroll.visible = false
	_pool_host.visible = false
	_bag_host.visible = false
	_delve_btn.visible = false
	_delve_label.visible = false
	_delve_caption.visible = false
	if _bosses:
		_bosses.visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP if _reminder_open else Control.MOUSE_FILTER_IGNORE


func _play_pack_open_anim() -> void:
	if _plate != null and _plate_base_y < 0.0:
		_plate_base_y = _plate.position.y
	var rm: bool = JuiceUi.reduce_motion_enabled(self) or (cabin != null and cabin.get("reduce_motion") == true)
	if _scrim:
		_scrim.modulate.a = 0.0
	if rm:
		if _scrim:
			var tw_rm := JuiceUi.process_tween(self)
			if tw_rm != null:
				tw_rm.tween_property(_scrim, "modulate:a", 1.0, 0.1)
		return
	if _plate:
		_plate.position.y = _plate_base_y + 30.0
	var tw := JuiceUi.process_tween(self)
	if tw != null:
		tw.set_parallel(true)
		if _scrim:
			tw.tween_property(_scrim, "modulate:a", 1.0, 0.15)
		if _plate:
			tw.tween_property(_plate, "position:y", _plate_base_y, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	## Stagger pool cards after rebuild may have run — gather current children.
	var cards: Array = []
	if _pool_host != null:
		for c in _pool_host.get_children():
			if c is Control and str(c.name).begins_with("Cell"):
				cards.append(c)
			elif c is Control and c.get("uid") != null:
				cards.append(c)
			elif c is Control and not str(c.name).begins_with("Bag"):
				cards.append(c)
	if cards.is_empty() and _pool_host != null:
		for c2 in _pool_host.get_children():
			if c2 is Control:
				cards.append(c2)
	JuiceUi.stagger_rise(self, cards, 16.0, 0.18, 0.04, true)
	## Bag slots pop 0.9→1.0 stagger 0.05.
	for i in _slots.size():
		var slot: Control = _slots[i]
		if slot == null or not slot.visible:
			continue
		slot.pivot_offset = slot.size * 0.5
		slot.scale = Vector2.ONE * 0.9
		var tws := JuiceUi.process_tween(self)
		if tws != null:
			tws.tween_interval(0.05 * float(i))
			tws.tween_property(slot, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _play_pack_close_anim() -> void:
	var rm: bool = JuiceUi.reduce_motion_enabled(self) or (cabin != null and cabin.get("reduce_motion") == true)
	var tw := JuiceUi.process_tween(self)
	if tw == null:
		return
	tw.set_parallel(true)
	var dur := 0.1 if rm else 0.12
	if _scrim:
		tw.tween_property(_scrim, "modulate:a", 0.0, dur)
	if _plate:
		tw.tween_property(_plate, "modulate:a", 0.0, dur)
	await AwaitUtil.bound_tween(self, tw)
	if _plate:
		_plate.modulate.a = 1.0
	if _scrim:
		_scrim.modulate.a = 1.0
	if _plate != null and _plate_base_y >= 0.0:
		_plate.position.y = _plate_base_y


func _set_reminder_visible(on: bool) -> void:
	_reminder_open = on
	_reminder_root.visible = on
	mouse_filter = Control.MOUSE_FILTER_STOP if on or _overlay_open else Control.MOUSE_FILTER_IGNORE


func _clear_host(host: Control) -> void:
	if host == null:
		return
	## Detach now so a rebuild cannot leave a leftover card outside the plate for a frame;
	## free later, because the node being detached may be the one whose click started this
	## (freeing it here prints "Object is locked and can't be freed").
	var kids: Array = host.get_children()
	for c in kids:
		if c is Control and str(c.name).begins_with("BagWell"):
			continue
		if c is Control and str(c.name).begins_with("Slot_"):
			var ch: Node = c.get_node_or_null("CardHost")
			if ch:
				for nested in ch.get_children():
					_detach_and_free(nested)
			continue
		_detach_and_free(c)


func _detach_and_free(n: Node) -> void:
	if n == null or not is_instance_valid(n):
		return
	var parent: Node = n.get_parent()
	if parent != null:
		parent.remove_child(n)
	n.queue_free()


func _rebuild_lists() -> void:
	## The hovered card is about to go away: drop its inspect plate first so it does not
	## linger over the pack screen pointing at a freed card.
	if _hover_uid >= 0 and main != null and main.has_method("_on_item_unhovered"):
		main._on_item_unhovered()
	_clear_host(_pool_host)
	_hover_uid = -1
	var packed: Dictionary = {}
	for raw in _selection:
		packed[int(raw)] = true
	var ordered: Array = []
	var keep_items: Array = []
	for it in _items:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		var uid: int = int(it.get("uid", -1))
		if uid < 0:
			continue
		ordered.append(it)
		if packed.has(uid):
			keep_items.append(it)
	var cell: Vector2 = pool_cell_size()
	var cols := POOL_COLS
	var rows := int(ceili(float(ordered.size()) / float(cols))) if ordered.size() > 0 else 0
	## Host fills the scroll width so the vertical scrollbar docks at the pool's right edge
	## (not a thin content strip floating mid-plate).
	var host_w: float = maxf(POOL_R.size.x - 4.0, float(cols) * cell.x)
	var host_h: float = maxf(POOL_R.size.y - 4.0, float(rows) * cell.y + 8.0)
	_pool_host.custom_minimum_size = Vector2(host_w, host_h)
	_pool_host.size = _pool_host.custom_minimum_size
	## Hide the bar entirely when rows already fit — no mid-plate ghost line.
	var fits_without_scroll: bool = float(rows) * cell.y + 8.0 <= POOL_R.size.y + 0.5
	_pool_scroll.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_SHOW_NEVER if fits_without_scroll
		else ScrollContainer.SCROLL_MODE_AUTO
	)
	for i in ordered.size():
		var it: Dictionary = ordered[i]
		var uid: int = int(it.get("uid", -1))
		var chosen: bool = packed.has(uid)
		var col: int = i % cols
		var row: int = i / cols
		var wrap := _make_pool_card(it, chosen)
		wrap.position = Vector2(float(col) * cell.x, float(row) * cell.y + 4.0)
		_pool_host.add_child(wrap)
	## Pip purse bag: one compact row per packed item (no count limit).
	for old in _slots:
		_detach_and_free(old)
	_slots.clear()
	for i in keep_items.size():
		var kit: Dictionary = keep_items[i]
		var row_c := _make_bag_row(kit)
		row_c.name = "Slot_%d" % i
		row_c.position = Vector2(12.0, BAG_LIST_Y + float(i) * (BAG_ROW_H + BAG_ROW_GAP))
		row_c.gui_input.connect(_on_slot_input.bind(int(kit.get("uid", -1))))
		_bag_host.add_child(row_c)
		_slots.append(row_c)
	_refresh_keeping_and_delve()
	_push_selection_to_main()


func _make_pool_card(it: Dictionary, chosen: bool) -> Control:
	var wrap := Control.new()
	var card_w := ITEM_CARD.SHOW_W * POOL_CARD_SCALE
	var card_h := ITEM_CARD.SHOW_H * POOL_CARD_SCALE
	var cell: Vector2 = pool_cell_size()
	wrap.name = "PoolCell"
	wrap.size = cell
	wrap.clip_contents = true
	wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var uid: int = int(it.get("uid", -1))
	wrap.set_meta("uid", uid)
	wrap.set_meta("chosen", chosen)
	wrap.set_meta("cell_rect", Rect2(Vector2.ZERO, cell))

	## Center-scale layout: position the *unscaled* card so its centre matches the cell
	## centre, then scale around pivot. A ≤1.03 bump stays inside the cell with no slide.
	var rest := Vector2(POOL_CARD_SCALE, POOL_CARD_SCALE)
	var show_sz := Vector2(ITEM_CARD.SHOW_W, ITEM_CARD.SHOW_H)
	var card_pos := (cell - show_sz) * 0.5
	## Visual top-left of the scaled card (for rim / pip placement).
	var visual_pos := (cell - Vector2(card_w, card_h)) * 0.5

	## In-cell hover rim — sized to the scaled card bounds (+pad), never the full cell edge.
	var hover_rim := Panel.new()
	hover_rim.name = "HoverRim"
	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = Color(1, 1, 1, 0.0)
	hover_sb.border_color = Color("ffd84a")
	hover_sb.set_border_width_all(4)
	hover_sb.set_corner_radius_all(8)
	hover_rim.add_theme_stylebox_override("panel", hover_sb)
	hover_rim.position = visual_pos - Vector2(4.0, 4.0)
	hover_rim.size = Vector2(card_w + 8.0, card_h + 8.0)
	hover_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hover_rim.visible = false
	hover_rim.z_index = 1
	wrap.add_child(hover_rim)

	var card: Control = _spawn_item_card(it, true)
	card.name = "ItemCard"
	## Pivot at centre BEFORE scale — changing pivot while scaled is what slid Boot out of cell.
	card.custom_minimum_size = show_sz
	card.size = show_sz
	card.pivot_offset = show_sz * 0.5
	card.position = card_pos
	card.scale = rest
	card.z_index = 2
	## Tiny centre bump only (≤1.03); item_card honors pack_hover_bump and skips pivot reset.
	if card.has_method("set_hover_lift"):
		card.set_hover_lift(true)
	if card.has_method("set_rest_scale"):
		card.set_rest_scale(rest)
	card.set_meta("pack_hover_bump", POOL_HOVER_BUMP)
	## Kill stylebox glow halo so hover brightness stays inside the cell.
	if card.has_method("set_rim_glow"):
		card.set_rim_glow(false)
	## Keep = dim + gold keep rim. Leave = full brightness, no tiny tag / empty checkbox.
	if chosen:
		card.modulate = Color(0.58, 0.58, 0.58, 0.95)
	wrap.add_child(card)

	if chosen:
		var keep_rim := Panel.new()
		keep_rim.name = "ChosenMark"
		var keep_sb := StyleBoxFlat.new()
		keep_sb.bg_color = Color(0, 0, 0, 0)
		keep_sb.border_color = Color("e8c36a")
		keep_sb.set_border_width_all(3)
		keep_sb.set_corner_radius_all(8)
		keep_rim.add_theme_stylebox_override("panel", keep_sb)
		keep_rim.position = visual_pos - Vector2(3.0, 3.0)
		keep_rim.size = Vector2(card_w + 6.0, card_h + 6.0)
		keep_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		keep_rim.z_index = 3
		wrap.add_child(keep_rim)
		## Packed: a faint hourglass outline says "this will be its last trip".
		if not PURSE.is_lantern(it) and not PURSE.is_curse(it):
			var hg: Control = HOURGLASS.new()
			hg.name = "KeepPip"
			hg.set_outline_only(true)
			hg.size = Vector2(20, 24)
			hg.position = visual_pos + Vector2(card_w - 26.0, card_h - 30.0)
			hg.z_index = 6
			wrap.add_child(hg)
	## Pip cost in the corner (Lantern and curses are free, so no pips).
	var cost: int = PURSE.cost(it)
	if cost > 0:
		var cost_row: Control = PIP_ROW.new()
		cost_row.name = "CostPips"
		cost_row.pip_d = 10.0
		cost_row.gap = 2.0
		cost_row.set_pips(0, cost, 0)
		cost_row.size = cost_row.needed_size()
		cost_row.position = visual_pos + Vector2(6.0, 4.0)
		cost_row.z_index = 6
		wrap.add_child(cost_row)
	## One click path only: ItemCard.picked (release). Do not also bind wrap.gui_input.
	if card.has_signal("picked"):
		card.picked.connect(_on_card_picked.bind(uid))
	if card.has_signal("hovered"):
		card.hovered.connect(_on_card_hovered.bind(it, card, wrap, uid))
	if card.has_signal("unhovered"):
		card.unhovered.connect(_on_card_unhovered.bind(wrap, uid))
	return wrap


func _make_bag_card(it: Dictionary) -> Control:
	var card: Control = _spawn_item_card(it, false)
	card.name = "BagCard"
	## Idle plate, scaled to sit fully inside the slot (title + number clear of the frame).
	if card.has_method("set_showcase"):
		card.set_showcase(false)
	if card.has_method("set_hover_lift"):
		card.set_hover_lift(false)
	if card.has_method("set_rim_glow"):
		card.set_rim_glow(false)
	## set_live defaults playable=true; breathe would yank scale back to ~1.0 every frame.
	if card.has_method("set_playable"):
		card.set_playable(false)
	card.custom_minimum_size = Vector2(ITEM_CARD.CARD_W, ITEM_CARD.CARD_H)
	card.size = Vector2(ITEM_CARD.CARD_W, ITEM_CARD.CARD_H)
	_refit_bag_card(card)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	## Hide new-star on bag copies — pool already shows collection state; bag is the destination.
	if card.has_method("set_new_star"):
		card.set_new_star(false)
	return card


## Scale + centre the idle plate so the whole card (incl. number) clears the slot frame.
func _refit_bag_card(card: Control) -> void:
	if card == null or not is_instance_valid(card):
		return
	var pad: float = SLOT_CARD_PAD
	var w: float = maxf(card.size.x, ITEM_CARD.CARD_W)
	var h: float = maxf(card.size.y, ITEM_CARD.CARD_H)
	var fit_x: float = (SLOT_W - pad * 2.0) / w
	var fit_y: float = (SLOT_H - pad * 2.0) / h
	var sc: float = minf(BAG_CARD_SCALE, minf(fit_x, fit_y))
	card.pivot_offset = Vector2(w, h) * 0.5
	card.scale = Vector2(sc, sc)
	if card.has_method("set_rest_scale"):
		card.set_rest_scale(Vector2(sc, sc))
	card.position = Vector2((SLOT_W - w) * 0.5, (SLOT_H - h) * 0.5)
	card.set_meta("bag_fit_scale", sc)


func _spawn_item_card(it: Dictionary, showcase: bool) -> Control:
	var card: Control = null
	if main != null and main.has_method("_spawn_item_card"):
		card = main._spawn_item_card(it, false)
	else:
		card = _spawn_item_card_fallback(it)
	if card == null:
		card = _spawn_item_card_fallback(it)
	if showcase:
		if main != null and main.has_method("_dress_showcase_card"):
			main._dress_showcase_card(card, it, false)
		else:
			_dress_showcase_fallback(card, it)
		if card.has_method("set_pass_swipe"):
			card.set_pass_swipe(false)
	else:
		_apply_new_star(card, it)
		if card.has_method("set_ability_bb"):
			var ab: String = str(it.get("ability", "")).strip_edges()
			if ab != "" and main != null and main.has_method("_paint_explainer"):
				card.set_ability_bb(main._paint_explainer(ab))
			elif ab != "":
				card.set_ability_bb(ab)
	## Collection star uses the same cabinet-claimed rule as the hotbar.
	_apply_new_star(card, it)
	return card


func _spawn_item_card_fallback(it: Dictionary) -> Control:
	var card = ITEM_CARD.new()
	var cid := str(it.get("card_id", ""))
	var title := str(it.get("name", cid if cid != "" else "?"))
	var number := str(it.get("number", it.get("atk", it.get("value", ""))))
	var fill: Color = Color("5c2626")
	var rim: Color = _rim_for_tier(int(it.get("pack_tier", it.get("tier", 1))))
	var icon: Texture2D = _item_tex(it)
	card.setup(int(it.get("uid", 0)), cid, number, icon, fill, rim, title)
	if card.has_method("set_palette"):
		card.set_palette(fill, rim, int(it.get("pack_tier", it.get("tier", 1))))
	if card.has_method("set_live"):
		card.set_live(number)
	return card


func _dress_showcase_fallback(card: Control, it: Dictionary) -> void:
	if card.has_method("set_showcase"):
		card.set_showcase(true)
	if card.has_method("set_ability_bb"):
		var ab: String = str(it.get("ability", "")).strip_edges()
		card.set_ability_bb(ab)
	if card.has_method("set_title"):
		card.set_title(str(it.get("name", "?")))
	var tier: int = int(it.get("pack_tier", it.get("tier", 1)))
	if card.has_method("set_palette"):
		card.set_palette(Color("5c2626"), _rim_for_tier(tier), tier)


func _rim_for_tier(tier: int) -> Color:
	if tier >= 3:
		return Color("e8c36a")
	if tier == 2:
		return Color("c5cdd8")
	return Color("c08050")


func _apply_new_star(card: Control, it: Dictionary) -> void:
	if card == null:
		return
	if main != null and main.has_method("_apply_collection_item_badge"):
		main._apply_collection_item_badge(card, it)
		return
	var cid: String = str(it.get("card_id", ""))
	var token: bool = cid == ""
	if not token and cabin != null and cabin.get("items_by_id") != null:
		token = BUCKET.is_token(cabin.items_by_id.get(cid, {}))
	elif not token and typeof(it.get("pool", null)) != TYPE_NIL:
		token = BUCKET.is_token(it)
	var on_cabinet: bool = false
	if not token and cabin != null:
		if cabin.has_method("is_cabinet_claimed"):
			on_cabinet = cabin.is_cabinet_claimed(cid)
		elif cabin.has_method("is_swiped"):
			on_cabinet = cabin.is_swiped(cid)
	var fresh: bool = not token and not on_cabinet
	if card.has_method("set_cabinet_badge"):
		card.set_cabinet_badge(false, "", "")
	if card.has_method("set_new_star"):
		card.set_new_star(fresh)


func _item_tex(it: Dictionary) -> Texture2D:
	var sid := str(it.get("card_id", ""))
	if art != null and art.has_method("item_tex"):
		var pix: Texture2D = art.item_tex(sid)
		if pix != null:
			return pix
	if main != null and main.has_method("_item_icon_tex"):
		return main._item_icon_tex(it)
	return null


func purse() -> int:
	return int(_info.get("purse", PURSE.ALLOWANCE))


func pips_spent() -> int:
	return PURSE.spent(_items, _selection)


func affordable() -> bool:
	return PURSE.can_afford(purse(), _items, _selection)


## Pip row: saved (blue) + this room's new pips (warm); spent ones go dim from
## the end; hollow ghost pips preview what leaving the unpacked items pays.
## Hollow red ones would fizzle over the savings cap.
func _refresh_pip_row() -> void:
	if _pip_row == null or not is_instance_valid(_pip_row):
		return
	var total: int = purse()
	var saved: int = clampi(total - int(_info.get("allowance", PURSE.ALLOWANCE)), 0, total)
	var spent: int = pips_spent()
	var leftover: int = PURSE.leftover(total, _items, _selection)
	var ghost: int = maxi(0, leftover - maxi(0, total - spent))
	var fizzle: int = maxi(0, leftover - PURSE.SAVE_CAP)
	var drawn: int = maxi(total, spent) + ghost
	## Shrink pips for big purses so every row stays inside the bag.
	var d: float = 18.0 if drawn <= 32 else (14.0 if drawn <= 48 else 10.0)
	_pip_row.pip_d = d
	_pip_row.gap = 6.0 if d >= 18.0 else 4.0
	_pip_row.set_pips(saved, total - saved, spent, ghost, mini(fizzle, ghost))
	_pip_row.size = _pip_row.needed_size()


func _refresh_keeping_and_delve() -> void:
	var n: int = _selection.size()
	var left: int = purse() - pips_spent()
	var saved_next: int = PURSE.saved_after(purse(), _items, _selection)
	_keeping.set_copy("carry3.overlay.keeping", {"n": n, "left": maxi(0, left), "saved": saved_next})
	_refresh_pip_row()
	var locked: bool = RULES.delve_locked(affordable())
	_delve_btn.disabled = locked
	if locked:
		_delve_btn.texture_normal = KIT.ui_tex("carry3/delve_locked_badged")
		_delve_btn.texture_hover = KIT.ui_tex("carry3/delve_locked_badged")
		_delve_caption.font_color = Color("e07a7a")
		_delve_caption.set_copy("carry3.overlay.locked", {"n": n, "short": -left})
	else:
		_delve_btn.texture_normal = KIT.ui_tex("carry3/delve_normal")
		_delve_btn.texture_hover = KIT.ui_tex("carry3/delve_hover")
		_delve_caption.font_color = Color("ffd84a")
		_delve_caption.set_copy("carry3.overlay.ready", {"n": n, "saved": saved_next})
	_delve_caption.set_outline(Color("100e0c"), 5)
	## Re-assert min size after copy fit (caption must stay readable at 1680×1040).
	_delve_caption.min_font_size = READY_MIN_FONT
	_delve_caption.max_font_size = maxi(READY_MIN_FONT, 34)
	_delve_caption.fit()


func _push_selection_to_main() -> void:
	if main and main.has_method("set_carry_bag_selection"):
		main.set_carry_bag_selection(_selection)
	if main and main.rope_exit and main.rope_exit.has_method("set_carry_bag_badge"):
		main.rope_exit.set_carry_bag_badge(maxi(0, purse() - pips_spent()))


## Compact packed row: icon, name, cost pips; hourglass when it will be the last trip.
func _make_bag_row(it: Dictionary) -> Control:
	var row := Control.new()
	row.size = Vector2(BAG_ZONE.size.x - 24.0, BAG_ROW_H)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.set_meta("uid", int(it.get("uid", -1)))
	var pad := TextureRect.new()
	pad.name = "Pad"
	pad.texture = KIT.ui_tex("carry3/slot_filled_64")
	pad.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pad.stretch_mode = TextureRect.STRETCH_SCALE
	pad.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pad.modulate = Color(1, 1, 1, 0.35)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pad)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = _item_tex(it)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(2, 1)
	icon.size = Vector2(BAG_ROW_H - 2.0, BAG_ROW_H - 2.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var lab := Label.new()
	lab.name = "Name"
	lab.text = str(it.get("name", "?"))
	lab.clip_text = true
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.add_theme_font_size_override("font_size", 16)
	lab.add_theme_color_override("font_color", KIT.CREAM)
	lab.add_theme_color_override("font_outline_color", Color("100e0c"))
	lab.add_theme_constant_override("outline_size", 3)
	lab.position = Vector2(BAG_ROW_H + 4.0, 0)
	lab.size = Vector2(row.size.x - BAG_ROW_H - 96.0, BAG_ROW_H)
	lab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lab)
	var cost: int = PURSE.cost(it)
	if cost > 0:
		var pips: Control = PIP_ROW.new()
		pips.name = "CostPips"
		pips.pip_d = 9.0
		pips.gap = 2.0
		pips.set_pips(0, cost, 0)
		pips.size = pips.needed_size()
		pips.position = Vector2(row.size.x - pips.size.x - 26.0, (BAG_ROW_H - pips.size.y) * 0.5)
		row.add_child(pips)
	if not PURSE.is_lantern(it) and not PURSE.is_curse(it):
		var hg: Control = HOURGLASS.new()
		hg.name = "LastTripHint"
		hg.set_outline_only(true)
		hg.size = Vector2(16, 20)
		hg.position = Vector2(row.size.x - 20.0, (BAG_ROW_H - 20.0) * 0.5)
		row.add_child(hg)
	return row


func _toggle(uid: int) -> void:
	if uid < 0 or _toggle_guard:
		return
	_toggle_guard = true
	var found := _capture_card_flight(uid)
	var from_rect := found.get("rect", Rect2()) as Rect2
	var icon_tex: Texture2D = found.get("tex", null) as Texture2D
	_selection = RULES.toggle_uid(_selection, uid)
	_rebuild_lists()
	KIT.cue(cabin.sfx if cabin else null, &"cabin.click")
	if icon_tex != null and from_rect.size != Vector2.ZERO:
		_fly_card_ghost(uid, from_rect, icon_tex)
	## Release on next idle frame so a lingering mouse release cannot double-toggle.
	call_deferred("_clear_toggle_guard")


func _capture_card_flight(uid: int) -> Dictionary:
	## Find the toggled card's global rect + icon before rebuild.
	for c in _pool_host.get_children() if _pool_host else []:
		if _card_uid(c) == uid:
			return _flight_from_node(c)
	for slot in _slots:
		if slot != null and int(slot.get_meta("uid", -1)) == uid:
			var host: Node = slot.get_node_or_null("CardHost")
			if host and host.get_child_count() > 0:
				return _flight_from_node(host.get_child(0))
			return _flight_from_node(slot)
	return {}


func _card_uid(n: Node) -> int:
	if n == null:
		return -1
	if n.has_meta("uid"):
		return int(n.get_meta("uid"))
	if "uid" in n:
		return int(n.get("uid"))
	for ch in n.get_children():
		var u := _card_uid(ch)
		if u >= 0:
			return u
	return -1


func _flight_from_node(n: Node) -> Dictionary:
	if n == null or not (n is Control):
		return {}
	var ctl := n as Control
	var tex: Texture2D = null
	var icon := n.find_child("Icon", true, false)
	if icon is TextureRect:
		tex = (icon as TextureRect).texture
	elif n is TextureRect:
		tex = (n as TextureRect).texture
	return {"rect": ctl.get_global_rect(), "tex": tex}


func _fly_card_ghost(uid: int, from_rect: Rect2, tex: Texture2D) -> void:
	if JuiceUi.reduce_motion_enabled(self) or (cabin != null and cabin.get("reduce_motion") == true):
		return
	var dest_node: Control = null
	for c in _pool_host.get_children() if _pool_host else []:
		if _card_uid(c) == uid and c is Control:
			dest_node = c as Control
			break
	if dest_node == null:
		for slot in _slots:
			if slot != null and int(slot.get_meta("uid", -1)) == uid:
				dest_node = slot
				break
	if dest_node == null:
		return
	dest_node.modulate.a = 0.0
	var ghost := TextureRect.new()
	ghost.name = "CarryGhost"
	ghost.texture = tex
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.size = from_rect.size
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.z_index = 80
	add_child(ghost)
	ghost.global_position = from_rect.position
	var to_rect := dest_node.get_global_rect()
	var tw := JuiceHome.fly_ghost(self, ghost, from_rect.position, to_rect.position, -40.0, 0.22)
	if tw == null:
		dest_node.modulate.a = 1.0
		ghost.queue_free()
		return
	## Capture ids, not nodes: a fast second click rebuilds the lists and frees dest_node
	## before this flight lands ("Lambda capture at index 0 was freed").
	var ghost_id: int = ghost.get_instance_id()
	var dest_id: int = dest_node.get_instance_id()
	tw.finished.connect(func() -> void:
		JuiceCombat.queue_free_id(ghost_id)
		var dest := instance_from_id(dest_id) as Control
		if dest == null or dest.is_queued_for_deletion() or not dest.is_inside_tree():
			return
		dest.modulate.a = 1.0
		dest.pivot_offset = dest.size * 0.5
		var tws := JuiceUi.process_tween(self)
		if tws != null:
			tws.bind_node(dest)
			tws.tween_property(dest, "scale", Vector2(1.12, 0.9), 0.06)
			tws.tween_property(dest, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	, CONNECT_ONE_SHOT)
	## Safety: the ghost never outlives its flight, even if the tween is killed.
	if get_tree() != null:
		get_tree().create_timer(0.5, true, false, true).timeout.connect(func() -> void:
			JuiceCombat.queue_free_id(ghost_id)
		)


func _clear_toggle_guard() -> void:
	_toggle_guard = false


func _on_card_picked(uid: int) -> void:
	_request_toggle(uid)


## Clicks land inside the clicked card's own input handler. Toggling rebuilds the lists and
## frees that card, so run the toggle a moment later, once input handling is done.
## Extra clicks before it runs (double click, mashing) are dropped.
func _request_toggle(uid: int) -> void:
	if uid < 0 or _toggle_pending or _toggle_guard or not _overlay_open:
		return
	_toggle_pending = true
	call_deferred("_run_pending_toggle", uid)


func _run_pending_toggle(uid: int) -> void:
	_toggle_pending = false
	if not _overlay_open:
		return
	_toggle(uid)


func _on_card_hovered(it: Dictionary, card: Control, wrap: Control, uid: int) -> void:
	_hover_uid = uid
	if wrap != null and is_instance_valid(wrap):
		wrap.z_index = 8
		var rim: CanvasItem = wrap.get_node_or_null("HoverRim") as CanvasItem
		if rim:
			rim.visible = true
	if main == null:
		return
	## Same inspect / hover plate path as the hotbar, allowed while this overlay is open.
	if main.has_method("_present_item_plate"):
		main._present_item_plate(it, card)
	elif main.has_method("_on_item_hovered"):
		main._on_item_hovered(it, card)


func _on_card_unhovered(wrap: Control, uid: int) -> void:
	if _hover_uid == uid:
		_hover_uid = -1
	if wrap != null and is_instance_valid(wrap):
		wrap.z_index = 0
		var rim: CanvasItem = wrap.get_node_or_null("HoverRim") as CanvasItem
		if rim:
			rim.visible = false
	if main != null and main.has_method("_on_item_unhovered"):
		main._on_item_unhovered()


func _on_slot_input(ev: InputEvent, uid: int) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_request_toggle(uid)


func _on_scrim_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		close_overlay()


func _on_delve_pressed() -> void:
	## Closing fades for a moment: a second press in that window must not delve twice.
	if not _overlay_open or RULES.delve_locked(affordable()):
		return
	_push_selection_to_main()
	close_overlay(false)
	delve_requested.emit()


func _on_reminder_okay() -> void:
	if not _reminder_open:
		return
	hide_reminder()
	var items: Array = _items
	var sel: Array = _selection
	if main != null:
		items = main._purse_hand() if main.has_method("_purse_hand") else main.hotbar.duplicate(true)
		if main.has_method("get_carry_bag_selection"):
			sel = main.get_carry_bag_selection()
	open_overlay(items, sel)


func _on_reminder_continue() -> void:
	if not _reminder_open:
		return
	hide_reminder()
	continue_without_packing.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not _overlay_open and not _reminder_open:
		return
	if event.is_action_pressed("ui_cancel"):
		if _overlay_open:
			close_overlay()
			get_viewport().set_input_as_handled()
		elif _reminder_open:
			hide_reminder()
			get_viewport().set_input_as_handled()


## Nib line over the pack screen (first open teaches pips). Non-blocking for callers.
func say_lesson(keys: Array) -> void:
	if keys.is_empty():
		return
	if _dialog == null or not is_instance_valid(_dialog):
		_dialog = CABIN_DIALOG.new()
		_dialog.setup(cabin)
		_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
		_dialog.z_index = 90
		add_child(_dialog)
	_dialog.say(keys)
	## dismiss() (pack screen closed mid-line) emits closed but not finished.
	await _dialog.closed


func _dismiss_lesson() -> void:
	if _dialog != null and is_instance_valid(_dialog) and _dialog.has_method("is_open") and _dialog.is_open():
		_dialog.dismiss()
